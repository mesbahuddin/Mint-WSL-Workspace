# Backplane for Windows

Install the native desktop app for the current user on **Windows 10 or 11 x64**. This package works independently of Mint, WSL and Docker. Upstream marks the [Windows build](https://github.com/BackplaneWorks/Backplane#readme) experimental. The installer follows the [latest stable release](https://github.com/BackplaneWorks/Backplane/releases/latest) and requires its Windows x64 native ZIP and SHA-256 digest.

## Install on a new PC

1. Sign in as the Windows user who will run Backplane. Use a normal, non-elevated 64-bit PowerShell window and an internet connection. Git for Windows is required. If missing, setup uses [WinGet](https://learn.microsoft.com/windows/package-manager/winget/install) to install `Git.Git` silently with its package and source agreements accepted. Windows may ask for administrator approval for Git. If you prefer to review those terms first or WinGet is unavailable, [install Git for Windows](https://gitforwindows.org/) yourself.
2. Download **Windows-Backplane-Setup.zip** from the repository root. After verifying its source, open the ZIP's **Properties**, select **Unblock** if shown and apply it. Choose **Extract All**. Keep the extracted files together. Alternatively, use the `Windows-Backplane-Setup` directory of a clone.
3. Open PowerShell in the folder containing `Install-Backplane.ps1` and run this single command.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Install-Backplane.ps1
```

The policy applies only to that PowerShell process. Follow your organization's script policy. Setup downloads the release from GitHub, verifies the ZIP against GitHub's SHA-256 digest before extraction and checks the expected executables. It installs under `%LOCALAPPDATA%\Backplane`, adds the desktop and Start menu launchers, registers removal under **Installed apps** and opens Backplane. It checks for both the desktop process and a running Windows hub for up to 90 seconds. Add `-NoLaunch` to install without starting or checking the app.

Complete Backplane's first-run prompts for the tools and accounts you want. Setup does not copy projects, credentials or settings from another PC. Keep projects outside the installation folder.

## Verify folder access

Use **Backplane** on the desktop or Start menu. The launcher puts Git's `bin` first on PATH for Backplane and its children. This lets the hub use `cygpath` even when STM32 or another toolchain ships a different `sh.exe`. The launcher leaves the Windows PATH settings alone.

Use **Add project** to browse to an existing folder, for example `G:\AI_Workspace\Backplane_Workspace\EL.001.02-00 (Example Board)`. Substitute the actual drive and folder. You can cancel the picker after verifying access. Adding a folder may create a local Git repository and `.gitignore`.

## Repair or update

- **Startup check timed out** — Finish any first-run prompts. Check the Windows hub using the status command below.
- **Cannot resolve Windows folder** — Confirm the path exists in Explorer. Check that Git for Windows is installed. Stop the old hub, then relaunch via the desktop shortcut. Running `backplane.exe` directly bypasses the shell fix.
- **Missing or replaced shortcut** — Stop the app and hub, then rerun setup. For installations created by this package, it refreshes the helpers, shortcuts and uninstall entry while keeping the installed version. Use Backplane's own updater for subsequent builds. Setup refuses other installations and unrelated shortcuts. Resolve any naming conflict manually without deleting your data.
- **Release or checksum error** — Check connectivity and the [release assets](https://github.com/BackplaneWorks/Backplane/releases/latest). Retry later if the archive or digest is unavailable. A fresh installation stops before deploying an unverified build.

```powershell
& "$env:LOCALAPPDATA\Backplane\backplane.exe" hub status --home "$env:APPDATA\Backplane\hub"
```

To stop the Windows hub for repair, save your work, wait for tasks to finish and quit Backplane from the tray. Run this command and wait for the hub to stop before reopening the app.

```powershell
& "$env:LOCALAPPDATA\Backplane\backplane.exe" hub stop --home "$env:APPDATA\Backplane\hub"
```

## Uninstall

Save work and quit Windows Backplane from the tray. Open **Settings → Apps → Installed apps → Backplane → Uninstall** or **Start → Uninstall Backplane**. Type `YES` to confirm. The installed helper removes the Windows app builds, update files, owned shortcuts and registration. It retains Git, projects stored outside the app directory, downloaded CAD tools, browser data and `%APPDATA%\Backplane\hub`. A small ownership marker remains if data is retained in the app directory. Back up important data separately. Mint is unaffected.

## Package contents

| File | Purpose |
| --- | --- |
| `Install-Backplane.ps1` | Check prerequisites, install the verified release or repair a managed installation |
| `Backplane.Common.ps1` | Locate Git and Windows folders and identify managed shortcuts |
| `Start-Backplane.ps1` | Start the installed app using Git's shell |
| `Uninstall-Backplane.ps1` | Remove the installed app with confirmation |
| `SHA256SUMS.txt` | SHA-256 checksums of the scripts and this guide |

The ZIP contains the setup files only. The app itself downloads during a fresh installation.
