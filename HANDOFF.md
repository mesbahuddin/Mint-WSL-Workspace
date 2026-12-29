# Mint WSL workspace handoff

Inventory reviewed on 2026-12-29. For a clean installation, start with the [new-PC guide](Mint-WSL-Setup/README.md), then use [Backplane and CAD setup](Mint-WSL-Setup/BACKPLANE.md). Both guides are also inside [Mint-WSL-Setup.zip](Mint-WSL-Setup.zip).

## What belongs here

Use `F:\Mint-WSL-Workspace` for new work. The [GitHub repository](https://github.com/mesbahuddin/Mint-WSL-Workspace) tracks the installer, portable ZIP, documentation and example launcher settings on `main`. Leave the older `F:\Docker_Workspace` in place. Docker Desktop is independent of this setup.

The previous Mint installation was replaced with a clean WSL 2 import of Linux Mint 22.3 Cinnamon (Zena, x86_64, Ubuntu 24.04 base). The installer uses an Ubuntu WSL helper to verify the official ISO signature and checksum and build the root filesystem. This PC has a helper named `Ubuntu`. The portable installer defaults to `Ubuntu-24.04`.

| Item | This PC |
| --- | --- |
| Distro and Linux account | `LinuxMint` on WSL 2, user `mesbah`, hostname `linuxmint`, systemd enabled |
| Live disk | `F:\Mint-WSL-Workspace\LinuxMint-WSL-Fresh\distro\ext4.vhdx` |
| Windows launcher | [Start-LinuxMint.cmd](LinuxMint-WSL-Fresh/Start-LinuxMint.cmd), with `Start-LinuxMint.ps1` and `mint-launch.json` beside it |
| Desktop | xrdp bound to `127.0.0.1:3390`, Xorg and Cinnamon over X11 |
| Graphics | Mesa D3D12 with the NVIDIA adapter selected in `/etc/xrdp/startwm.sh` |
| Mint Backplane | `v0.17.3` in `~/.local/share/backplane/CURRENT`, hub data in `~/.backplane/hub` |

On 2026-12-29 Mint opened through the Windows launcher. Backplane ran inside Cinnamon on X display `:10.0` with its local hub on port `3800`. Both values can change between sessions. This PC also has a separate [Windows Backplane installation](#backplane-on-windows).

## Start, reconnect and stop

1. Double-click the Windows launcher. It starts Mint and xrdp, checks the local port and opens Remote Desktop. Keep the launcher open. Select **Xorg** and sign in as `mesbah`. A fresh install prompts for a new Linux password.
2. Open apps from the Cinnamon menu or a terminal inside that desktop. The Windows file `%USERPROFILE%\.wslconfig` contains `guiApplications=false` under `[wsl2]`. This keeps WSLg windows such as Mint Welcome from appearing separately on Windows and affects all WSL 2 distros.
3. Nemo hides volumes, Computer, Home, Trash and Network icons. This also hides the xrdp `thinclient_drives` mount from the desktop. Windows drive access through `/mnt` remains available.
4. Closing Remote Desktop disconnects the session. Use the launcher to reconnect. To stop Mint, save work, log out and run `wsl.exe --terminate LinuxMint` in Windows. Check state with `wsl.exe --list --verbose`.

The base installer forces software rendering. The optional NVIDIA helper was applied on this PC. It backs up prior settings under `/var/backups/mint-gpu/` and configures xrdp, `/etc/environment` and `/etc/profile.d/mint-wsl-gpu.sh`. The Cinnamon session selected D3D12 and NVIDIA. Use `glxinfo -B` inside Remote Desktop to confirm the active renderer.

## Backplane and CAD

On 2026-12-29 the official Linux x64 installer upgraded Backplane from `v0.16.5` to [v0.17.3](https://github.com/BackplaneWorks/Backplane/releases/tag/v0.17.3). The installer and release archive passed SHA-256 verification. Both `backplane-gpui` and `backplane-hub` ran from `~/.local/share/backplane/builds/v0.17.3/`. The older Backplane build remained on disk.

Launch **Backplane** from Mint or run `~/.local/bin/backplane-app` inside Cinnamon. The wrapper reads `CURRENT`. Use `~/.local/bin/backplane hub status` to check the running hub. See [installation and upgrade steps](Mint-WSL-Setup/BACKPLANE.md#install-or-upgrade-to-backplane-v0173) for the pinned installer and version checks.

| Component | Installed location and last known result |
| --- | --- |
| KiCad | Running `~/.backplane/hub/kicad/10.99.0-bp.17.3/bin/kicad-cli version` returned `10.99.0-bp.17.3`. The older `10.99.0-bp.13.5` directory remains and its CLI reports `10.99.0`. Use the full path to select the intended build. |
| FreeCAD | `~/.backplane/hub/freecad/26.3/usr/bin/freecadcmd` reported `26.3.0 Revision: 20261203` on 2026-12-09. Its absolute path is saved in `~/.backplane/hub/freecad/command`. |
| SolidCraft | Both `solidcraft` and `solidcraft-cli` are present under `~/.backplane/hub/solidcraft/0.67.0/bin/`. The older `0.50.0` build also remains. |
| Other tools | Git 2.43.0, `libxcb-cursor0` and `mesa-utils` are installed. The inventory also found Backplane's `~/.local/share/backplane/tools/bin/codex`, `~/.local/bin/claude` pointing to 2.1.340, and `~/.local/bin/agy`. |

The standalone KiCad 10.0.8 and FreeCAD 26.3 AppImages, menu entries and links were removed. Keep Backplane's copies. The 0.16.5 installer failed to match the Linux x86_64 FreeCAD filename. The official AppImage was verified, extracted under the hub and registered manually. The error in `~/.backplane/hub/installs/freecad.log` predates that fix. The upgrade preserved registration. FreeCAD recognition in the UI still needs confirmation under **Settings → Setup → Agents and tools**. If prompted, use the full path from the command file.

Agent binaries alone do not establish sign-in or message delivery. If a chat stays at **Working…**, check the chosen agent's login in Mint, the model selection and the hub status. No successful agent round trip was established in this review. Agent installation and accounts are separate from the portable Mint setup.

**Legacy export tools** need attention only if manufacturing exports are required. `~/.local/bin/kibot10` expects the removed standalone KiCad AppImage. `~/kibot-venv/bin/python3.11` points to an old temporary mount, and `generate_interactive_bom.py` uses that interpreter. Treat those helpers as unverified until rebuilt against a compatible KiCad Python environment.

## Backplane on Windows

### Install on another Windows PC

Download [Windows-Backplane-Setup.zip](Windows-Backplane-Setup.zip) or use [Windows-Backplane-Setup](Windows-Backplane-Setup/README.md) in a clone. This package is separate from the Mint ZIP. Follow the [new-PC instructions](Windows-Backplane-Setup/README.md#install-on-a-new-pc), then run the following in the extracted folder as the intended Windows user.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Install-Backplane.ps1
```

- Fresh x64 installs use the latest stable Backplane release with the native Windows ZIP. The Windows build is experimental. Setup verifies GitHub's SHA-256 digest, locates Git for Windows or installs it via WinGet, and sets up the launcher, shortcuts and uninstall entry. Use `-NoLaunch` to skip launching and checking the desktop and hub.
- The package uses `Backplane.Common.ps1` to locate Git, including per-user installs. Its launcher applies the same shell fix as this PC. On a package-managed PC, stop the app and hub before rerunning setup to repair the shortcuts. Use Backplane's own updater for later versions.
- **This PC predates the package.** Its original launcher and uninstall helper remain in place. Setup refuses to take ownership of this existing installation. Use the manual recovery steps below for this PC.
- Testing on 2026-12-29 used the verified v0.17.3 archive, temporary install and shortcut folders, a separate registry key and a test hub. Checks covered the folder fix, damaged download rejection, shortcut repair, conflicts, cancellation and removal with retained data. A full first run on a clean PC with Git missing and a new GUI session remains unverified.

### Original Windows installation

The native Windows installation of Backplane **v0.17.3** runs independently of Mint. The portable Mint installer does not install the Windows app or its local shortcuts. The two hubs keep separate project lists and settings. Edits made from either app affect the same files when both point to the same folder.

| Task | Windows instructions |
| --- | --- |
| Start | Use **Backplane** on the desktop or in the Start menu. Both shortcuts run `%LOCALAPPDATA%\Backplane\Start-Backplane.ps1`. Opening `backplane.exe` directly bypasses the shell fix below. |
| Check status | In PowerShell run `& "$env:LOCALAPPDATA\Backplane\backplane.exe" hub status`. The Windows hub used port `3801` during verification. Check the current port before troubleshooting. |
| Find data | Binaries and the custom launcher live under `%LOCALAPPDATA%\Backplane`. The hub stores its data in `%APPDATA%\Backplane\hub`. Keep this data private. |
| Uninstall | Use **Settings → Apps → Installed apps → Backplane** or **Uninstall Backplane** in Start. The local uninstall script removes the app, launcher and shortcuts while preserving hub data, project folders and Mint. |

### Add an existing folder or start a new project

Use **Add project** and select the project folder under `G:\AI_Workspace\Backplane_Workspace`. For a new design, use a separate subfolder. The Windows hub accepted a path with spaces, hyphens, periods and parentheses. The example below uses a sample design name. In Mint, replace `G:\` with `/mnt/g/` and use forward slashes.

```text
G:\AI_Workspace\Backplane_Workspace\EL.001.002.03-00 (Example Board)\EL.001.002.03-00 (ALTIUM PRJ)
```

When the Windows hub registered the existing Altium folder on this PC, Backplane initialized a local Git repository and added `.gitignore`. All 128 original files remained in place. No Git remote was configured. This project is separate from the Mint workspace repository.

The registered design contains one Altium `.PcbDoc` and eight `.SchDoc` files. Adding the folder did not convert them. For native KiCad editing, import into a separate sibling folder such as `EL.001.002.03-00 (KICAD PRJ)` and keep the Altium originals.

### Recover from “cannot resolve Windows folder” on the original PC

On this PC, Backplane found `C:\ST\STM32CubeCLT_1.22.0\Make\bin\sh.exe` first. That shell lacked `cygpath`, which Backplane uses to translate Windows drive paths. The launcher puts Git for Windows first on PATH for Backplane and its child processes only. The system PATH and STM32 installation are unchanged.

1. Check the workspace with `Test-Path -LiteralPath 'G:\AI_Workspace\Backplane_Workspace'`. Repeat with the full project path. Run `Get-Command sh.exe -All` to see the shell order. Verify Git for Windows with `& "$env:ProgramFiles\Git\bin\sh.exe" -c 'command -v cygpath'`. This returned `/usr/bin/cygpath` here.
2. If an update replaces the original shortcuts, recreate the launcher below in `%LOCALAPPDATA%\Backplane\Start-Backplane.ps1` after installing Git for Windows and Backplane. Adjust the paths for a custom installation.
3. Point both Windows shortcuts at `powershell.exe` with arguments `-NoLogo -NoProfile -WindowStyle Hidden -File "<full path to Start-Backplane.ps1>"`. Use the actual absolute path inside the quotes.
4. Save work, wait for active turns to finish and close the Windows app. Run `& "$env:LOCALAPPDATA\Backplane\backplane.exe" hub stop` in PowerShell. Wait until `hub status` reports that the guard has stopped. Reopen through the shortcut so the new hub inherits the corrected PATH. Browse to the folder again to verify access.

```powershell
$ErrorActionPreference = 'Stop'
$gitBin = Join-Path $env:ProgramFiles 'Git\bin'
if (Test-Path -LiteralPath (Join-Path $gitBin 'sh.exe')) {
    $env:Path = $gitBin + ';' + $env:Path
}
Start-Process -FilePath (Join-Path $PSScriptRoot 'backplane.exe') -WorkingDirectory $PSScriptRoot -WindowStyle Minimized
```

## Open the existing Proto-stack design

In Backplane add the project folder. Press **Ctrl+L** in the Mint file picker and paste `/mnt/g/AI_Workspace/KiCad_Workspace/Prj1_Proto-stack`. This accesses `G:\AI_Workspace\KiCad_Workspace\Prj1_Proto-stack` directly. Edits affect the Windows files.

The root `.backplane.json` selects `2_MCU_Memory/MCU_Memory.kicad_pro`. The tree also contains Power USB, Storage, FPGA, AFE and a manufacturing fit-test project. Read that project's own `HANDOFF.md` for design work. Its files and Git history live separately. On another PC, restore the project separately and adapt the drive path.

## Maintenance and recovery

- Keep the live disk and setup cache out of Git. A clone rebuilds the environment from source. It cannot restore accounts, projects, hub history or the live Linux filesystem.
- For a snapshot, save work and stop Mint first. Export to a private location outside this repository with `wsl.exe --export LinuxMint "D:\Backups\LinuxMint.tar"` after creating the destination folder. The export can contain credentials. Back up Windows projects separately.
- Preserve existing distros and disk folders. Use a fresh name, install root and free port for a second instance. Unregistering a distro deletes its data.
- After editing either setup folder, refresh `SHA256SUMS.txt` and the ZIP together. Keep Linux scripts in LF format. Never commit passwords, tokens, Linux home directories or exported disks.
