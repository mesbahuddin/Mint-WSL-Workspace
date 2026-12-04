#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo 'Run this helper as root in the build distribution.' >&2; exit 1; }
linux_user=${1:?Linux user name required}
cache=${2:?Cache directory required}
[[ $linux_user =~ ^[a-z_][a-z0-9_-]{0,30}$ && $linux_user != root ]] || exit 1
[[ $(uname -m) == x86_64 ]] || { echo 'This Mint ISO requires x86_64.' >&2; exit 1; }
support=$(cd -- "$(dirname -- "$0")" && pwd)
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends curl ca-certificates gnupg python3 squashfs-tools gzip
mkdir -p -- "$cache"
cache=$(realpath -- "$cache")
build=$(mktemp -d /var/tmp/mint-wsl-bootstrap.XXXXXXXX)
cleanup() {
    # Remove only the fresh temporary directory this process created.
    if [[ -d $build && $(realpath -- "$build") == /var/tmp/mint-wsl-bootstrap.* ]]; then
        rm -rf -- "$build"
    fi
}
trap cleanup EXIT
cd -- "$cache"
base=https://mirrors.edge.kernel.org/linuxmint/stable/22.3
iso=linuxmint-22.3-cinnamon-64bit.iso
expected=a081ab202cfda17f6924128dbd2de8b63518ac0531bcfe3f1a1b88097c459bd4
curl -fL --retry 3 -o sha256sum.txt "$base/sha256sum.txt"
curl -fL --retry 3 -o sha256sum.txt.gpg "$base/sha256sum.txt.gpg"
mkdir -m 700 "$build/gnupg"
gpg --homedir "$build/gnupg" --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys 27DEB15644C6B3CF3BD7D291300F846BA25BAE09
gpg --homedir "$build/gnupg" --batch --verify sha256sum.txt.gpg sha256sum.txt
grep -F "$expected" sha256sum.txt | grep -F "$iso" >/dev/null
if ! printf '%s  %s\n' "$expected" "$iso" | sha256sum --check --status 2>/dev/null; then
    if [[ -e $iso ]]; then mv -- "$iso" "$iso.invalid.$(date +%s)"; fi
    curl -fL --retry 3 -C - -o "$iso.part" "$base/$iso"
    printf '%s  %s\n' "$expected" "$iso.part" | sha256sum --check
    mv -- "$iso.part" "$iso"
fi
echo 'Official Mint signature and ISO checksum verified.'
offset=$(python3 "$support/extract-iso.py" "$iso")
root=$build/rootfs
unsquashfs -processors 4 -offset "$offset" -d "$root" "$iso" > "$cache/extraction.log" 2>&1
python3 - "$root" "$linux_user" <<'PY'
from pathlib import Path
import sys
r, user = Path(sys.argv[1]), sys.argv[2]
(r / 'etc/wsl.conf').write_text(f'[boot]\nsystemd=true\n\n[user]\ndefault={user}\n\n[network]\nhostname=linuxmint\n')
(r / 'etc/fstab').write_text('# WSL manages filesystems.\n')
(r / 'etc/machine-id').write_text('')
for name in ('lightdm.service','display-manager.service','NetworkManager.service','casper.service','casper-md5check.service'):
    p = r / 'etc/systemd/system' / name
    if p.is_symlink(): p.unlink()
    if not p.exists(): p.symlink_to('/dev/null')
p = r / 'etc/systemd/system/default.target'
if p.is_symlink(): p.unlink()
if p.exists(): raise SystemExit('Unexpected regular default.target; refusing to overwrite it')
p.symlink_to('/lib/systemd/system/multi-user.target')
PY
chroot "$root" useradd --create-home --shell /bin/bash --groups sudo,adm,audio,video "$linux_user"
chroot "$root" passwd --lock root
tar --numeric-owner -I 'gzip -1' -C "$root" -cpf "$cache/linuxmint-rootfs.tar.gz.part" .
mv -- "$cache/linuxmint-rootfs.tar.gz.part" "$cache/linuxmint-rootfs.tar.gz"
echo 'Verified Mint filesystem ready for WSL import.'
