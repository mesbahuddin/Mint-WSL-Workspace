# Backplane and CAD on Linux Mint WSL

Complete the [Mint desktop setup](README.md) first. Run the Linux commands below in a Bash terminal **inside Cinnamon over Remote Desktop** as your regular Mint user. The Mint installer and Docker Desktop play no role in managing Backplane's CAD tools.

## Install and open Backplane

The original PC uses [Backplane v0.16.5](https://github.com/BackplaneWorks/Backplane/releases/tag/v0.16.5). The following commands use that release's installer. For a newer build, use the [official Linux installation instructions](https://github.com/BackplaneWorks/Backplane#install) instead. Updates can change the interface and the CAD versions offered.

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl git libxcb-cursor0
(
  set -eu
  installer=$(mktemp)
  trap 'rm -f -- "$installer"' EXIT
  curl -fL --retry 3 -o "$installer" \
    https://github.com/BackplaneWorks/Backplane/releases/download/v0.16.5/install.sh
  sh "$installer"
)
```

After the installer succeeds, open **Backplane** from the Mint menu or run `"$HOME/.local/bin/backplane-app"`. The menu launcher and the command use the build listed in `~/.local/share/backplane/CURRENT`. The app starts a local hub. Check it from another Mint terminal with `"$HOME/.local/bin/backplane" hub status`.

## Choose tools during onboarding

1. Under **Agents**, choose a provider if you want AI assistance. Install and sign in to the selected CLI in Mint, then select its model in Backplane. Accounts and tokens must be set up separately on each PC. To check message delivery, ask for a short reply without edits.
2. Under **Design tools**, let Backplane install its own KiCad fork. The original build was `10.99.0-bp.13.5`. Its `bin/kicad-cli version` reports `10.99.0`. Use the full executable path because it may be absent from the shell PATH.
3. For mechanical work, select the tools you need. Backplane installed SolidCraft `0.50.0` on the original PC. Try the built-in FreeCAD installer first. If it succeeds, skip the workaround. Separate desktop AppImages are unnecessary for this setup.
4. At **First project**, select an existing project folder or create an empty one. See the [Proto-stack example](#open-proto-stack) below.

## FreeCAD 26.3 recovery for Linux x86_64

Backplane 0.16.5 can display the following message.

> The latest FreeCAD release has no download for Linux-x86_64.

The [installer's filename filter](https://github.com/BackplaneWorks/Backplane/blob/v0.16.5/native/host/src/settings/tools_install.rs) expected an extra suffix after the architecture. The [official FreeCAD 26.3 release](https://github.com/FreeCAD/FreeCAD/releases/tag/26.3) provides `FreeCAD_26.3-Linux-x86_64.AppImage`. The following workaround uses that exact asset and its published SHA-256. It assumes the default Backplane hub location.

If `~/.backplane/hub/freecad/command` already names a working executable, go straight to the verification step. Otherwise run the whole block together. It only downloads when the version folder is absent, checks the binary before registration and preserves an existing command pointing elsewhere.

```bash
(
  set -euo pipefail
  [ "$(uname -m)" = x86_64 ] || { echo 'This download requires x86_64.' >&2; exit 1; }
  base="$HOME/.backplane/hub/freecad"
  target="$base/26.3"
  cmd="$target/usr/bin/freecadcmd"
  mkdir -p "$base"
  if [ -s "$base/command" ] && [ "$(cat "$base/command")" != "$cmd" ]; then
    echo 'A different FreeCAD path is registered. Review it in Backplane first.' >&2
    exit 1
  fi
  if [ ! -e "$target" ]; then
    workdir=$(mktemp -d "$base/.extract-XXXXXXXX")
    trap 'rm -rf -- "$workdir"' EXIT
    cd "$workdir"
    asset=FreeCAD_26.3-Linux-x86_64.AppImage
    curl -fL --retry 3 -o "$asset" \
      "https://github.com/FreeCAD/FreeCAD/releases/download/26.3/$asset"
    printf '%s  %s\n' \
      'e2028091b1e4168ce75f62f49e9a6694932f7865911a712efed1368ee96c39b2' \
      "$asset" | sha256sum -c -
    chmod +x "$asset"
    "./$asset" --appimage-extract >/dev/null
    test -x squashfs-root/usr/bin/freecadcmd
    mv -T squashfs-root "$target"
  fi
  [ -x "$cmd" ] || { echo "Inspect incomplete installation at $target" >&2; exit 1; }
  "$cmd" --version
  printf '%s\n' "$cmd" > "$base/command"
)
```

### Verify registration

```bash
cat "$HOME/.backplane/hub/freecad/command"
"$HOME/.backplane/hub/freecad/26.3/usr/bin/freecadcmd" --version
```

Expect an absolute path ending in `/26.3/usr/bin/freecadcmd` and a version beginning with `FreeCAD 26.3`. Reopen Backplane and check **Design tools**. If prompted, paste the full path printed by `cat` into **Locate FreeCAD** and choose **Use this path**. On the original PC it is `/home/mesbah/.backplane/hub/freecad/26.3/usr/bin/freecadcmd`. **Try again** can rerun the same failed download on 0.16.5.

## Open Proto-stack

Restore the separate project folder on the new PC first. With the original Windows layout, `G:\AI_Workspace\KiCad_Workspace\Prj1_Proto-stack` is available in Mint at the following path.

```text
/mnt/g/AI_Workspace/KiCad_Workspace/Prj1_Proto-stack
```

In Backplane, add the whole folder. Press **Ctrl+L** in the Mint file picker, paste the path, press **Enter** and confirm the folder. Change `/mnt/g` if the drive letter differs. The root `.backplane.json` selects `2_MCU_Memory/MCU_Memory.kicad_pro`. Check that the MCU/Memory board and schematic appear. Edits under `/mnt/g` write directly to the Windows project.
