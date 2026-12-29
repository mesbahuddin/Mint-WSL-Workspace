# Backplane and CAD on Linux Mint WSL

Complete the [Mint desktop setup](README.md) first. Run the Linux commands below in a Bash terminal **inside Cinnamon over Remote Desktop** as your regular Mint user. The Mint installer and Docker Desktop play no role in managing Backplane's CAD tools.

## Install or upgrade to Backplane v0.17.3

Use [Backplane v0.17.3](https://github.com/BackplaneWorks/Backplane/releases/tag/v0.17.3) to match the release installed on the original PC on 2026-12-29. For an upgrade, finish active tasks and close the desktop app first. Run the same installer as the existing Mint user and keep `~/.backplane/hub` in place. The upgrade from v0.16.5 preserved the existing CAD tools.

The commands below verify the installer before running it. The installer then checks the Linux archive. For a different version, follow the [upstream installation guide](https://github.com/BackplaneWorks/Backplane#install) and use the checksum for that release.

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl git libxcb-cursor0
(
  set -eu
  installer=$(mktemp)
  trap 'rm -f -- "$installer"' EXIT
  curl -fL --retry 3 -o "$installer" \
    https://github.com/BackplaneWorks/Backplane/releases/download/v0.17.3/install.sh
  printf '%s  %s\n' \
    'acd2c5389443a6994f53ca25f95e402cceb468b6b92b543dc395e4a3aea8c362' \
    "$installer" | sha256sum -c -
  sh "$installer"
)
```

Open **Backplane** from the Mint menu or run `"$HOME/.local/bin/backplane-app"`. If asked for the hub folder, choose the default on a fresh PC or select your existing hub folder when upgrading. In a second Mint terminal, check the selected build and the running hub.

```bash
cat "$HOME/.local/share/backplane/CURRENT"
"$HOME/.local/bin/backplane" hub status
```

Immediately after this upgrade, the expected results are `v0.17.3` and `Running v0.17.3`. The original PC used port `3800`. Backplane can update automatically. Check **Settings → Network and updates** for the version and release channel.

## Choose tools during onboarding

The [v0.17.3 setup guide](https://github.com/BackplaneWorks/Backplane/blob/v0.17.3/docs/onboarding.md) describes three screens. After **Welcome**, use **Agents and tools** and **Start building**. On an existing installation, return to the relevant step through **Settings → Setup**.

1. Under **Agents and tools**, select a provider if you want AI assistance. Sign in to its CLI in Mint, select a model and ask for a short reply without edits. Set up accounts separately on each PC.
2. On the same screen, let Backplane download its KiCad fork. The original PC retained `10.99.0-bp.13.5`. Its `bin/kicad-cli version` reports `10.99.0`. Use the full path because the managed CLI may be absent from the shell PATH.
3. For mechanical work, select the tools you need. Backplane installed SolidCraft `0.50.0` on the original PC. Try the built-in FreeCAD installer first. If it succeeds, skip the workaround. Separate desktop AppImages are unnecessary for this setup.
4. In **Start building**, pick an existing folder or use the default and choose **Create project and open**. See the [Proto-stack example](#open-proto-stack) below.

## FreeCAD 26.3 recovery for Linux x86_64

Use this recovery only if the built-in installation fails with the message seen on v0.16.5 and you need FreeCAD 26.3.

> The latest FreeCAD release has no download for Linux-x86_64.

The [v0.17.3 installer](https://github.com/BackplaneWorks/Backplane/blob/v0.17.3/native/host/src/settings/tools_install.rs) still expects an extra hyphen after the architecture. The [official FreeCAD 26.3 release](https://github.com/FreeCAD/FreeCAD/releases/tag/26.3) provides `FreeCAD_26.3-Linux-x86_64.AppImage`. The workaround below uses that exact asset and its published SHA-256. It assumes the default Backplane hub location.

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

Expect an absolute path ending in `/26.3/usr/bin/freecadcmd` and a version beginning with `FreeCAD 26.3`. Reopen Backplane and check FreeCAD under **Settings → Setup → Agents and tools**. If asked to locate FreeCAD, paste the full path printed by `cat`. On the original PC it is `/home/mesbah/.backplane/hub/freecad/26.3/usr/bin/freecadcmd`.

## Open Proto-stack

Restore the separate project folder on the new PC first. With the original Windows layout, `G:\AI_Workspace\KiCad_Workspace\Prj1_Proto-stack` is available in Mint at the following path.

```text
/mnt/g/AI_Workspace/KiCad_Workspace/Prj1_Proto-stack
```

In Backplane, add the whole folder. Press **Ctrl+L** in the Mint file picker, paste the path, press **Enter** and confirm the folder. Change `/mnt/g` if the drive letter differs. The root `.backplane.json` selects `2_MCU_Memory/MCU_Memory.kicad_pro`. Check that the MCU/Memory board and schematic appear. Edits under `/mnt/g` write directly to the Windows project.
