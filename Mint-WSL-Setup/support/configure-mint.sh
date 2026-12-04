#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || exit 1
linux_user=${1:?Linux user required}
port=${2:?Desktop port required}
id "$linux_user" >/dev/null
[[ $port =~ ^[0-9]+$ ]] && ((port >= 1024 && port <= 65535))
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends xrdp xorgxrdp dbus-x11 python3
usermod -aG ssl-cert xrdp
python3 - "$port" <<'PY'
from pathlib import Path
import re, sys
p = Path('/etc/xrdp/xrdp.ini')
text, count = re.subn(r'^port=.*$', f'port=tcp://127.0.0.1:{sys.argv[1]}', p.read_text(), count=1, flags=re.M)
if count != 1: raise SystemExit('Cannot locate global xrdp port')
p.write_text(text)
PY
cat > /etc/xrdp/startwm.sh <<'SH'
#!/bin/sh
unset DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER WAYLAND_DISPLAY
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=X-Cinnamon
export XDG_SESSION_DESKTOP=cinnamon
export LIBGL_ALWAYS_SOFTWARE=1
export PULSE_SERVER=unix:/mnt/wslg/PulseServer
exec dbus-run-session -- cinnamon-session --session cinnamon
SH
chmod 755 /etc/xrdp/startwm.sh
runuser -u "$linux_user" -- dbus-run-session -- sh -c '
for key in volumes-visible computer-icon-visible home-icon-visible trash-icon-visible network-icon-visible; do
  gsettings set org.nemo.desktop "$key" false || exit 1
done'
systemctl enable xrdp
systemctl restart xrdp
echo 'Cinnamon desktop configured, with local-only RDP and a clean desktop.'
