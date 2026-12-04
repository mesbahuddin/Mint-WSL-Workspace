# Linux Mint Cinnamon on WSL 2

This folder contains a clean installer for Linux Mint 22.3 Cinnamon as a separate WSL 2 distribution, with xrdp for a full desktop in Windows Remote Desktop. The Mint image includes its normal desktop applications. The installer adds only the packages needed to run Mint through xrdp. It does not install Backplane, CAD applications, or an AI agent CLI. Docker Desktop is not used.

## Requirements

- Windows 11 x64 (Intel or AMD) with hardware virtualization enabled.
- WSL 2 and an Ubuntu helper distro. The default helper is `Ubuntu-24.04`.
- Internet access and about 35–40 GB of free disk space during installation.
- The complete folder, including `support/`, extracted to a local Windows drive.

Mint is imported from the official Linux Mint Cinnamon ISO. The installer verifies Mint's signed checksum and the pinned ISO SHA-256 before building the WSL filesystem. It refuses to replace an existing distro or install disk folder.

## Install Mint

Open PowerShell as Administrator. Install WSL and the helper if needed, then finish Ubuntu's first-run setup:

```powershell
wsl --install -d Ubuntu-24.04
wsl --update
wsl --list --verbose
```

Restart Windows if requested. Extract this folder, open PowerShell in it, and run a read-only check followed by the installer:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Install-MintWSL.ps1 -CheckOnly
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Install-MintWSL.ps1
```

Defaults are distro `LinuxMint`, Linux user `mint`, helper distro `Ubuntu-24.04`, RDP port `3390`, and install directory `%LOCALAPPDATA%\LinuxMint-WSL`. To use an existing helper named `Ubuntu`, a custom user, and a custom storage location:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Install-MintWSL.ps1 -DistroName LinuxMint -LinuxUser mesbah -InstallRoot 'F:\WSL\LinuxMint' -HelperDistro Ubuntu -Port 3390
```

Choose a new Linux password when prompted. If the installer has finished importing Mint but the password prompt could not run interactively, open an interactive PowerShell and run:

```powershell
wsl -d LinuxMint -u root -- passwd mint
```

Replace `mint` with the Linux username selected during installation. Password keystrokes are not shown.

## Open the desktop

Double-click the generated `Start-LinuxMint.cmd` in the install directory. In Remote Desktop, choose **Xorg**, then sign in with the Linux username and password. The address is `localhost:3390` by default. Keep the launcher open while using Mint; it keeps WSL running. Closing the RDP window disconnects the desktop. Save work before terminating the distro.

Use `wsl --terminate LinuxMint` to stop only Mint. Avoid `wsl --shutdown` during normal use because it stops every WSL 2 distro.

## Keep Linux GUI apps inside Remote Desktop

When requested, this PC uses the following Windows file, `%USERPROFILE%\.wslconfig`:

```ini
[wsl2]
guiApplications=false
```

This disables WSLg's standalone Linux GUI windows for **all** WSL 2 distributions; Windows does not provide a per-distro setting for this option. Mint's desktop remains available through xrdp. To apply a change to `.wslconfig`, run `wsl --shutdown`, then launch Mint again. Any other running WSL 2 distributions will stop as well.

Launch Linux applications from the Mint panel/menu or a terminal inside the RDP desktop. This keeps them on the Cinnamon desktop. The Welcome window appears on first login; clear **Show this dialog at startup** to prevent it from opening again.

## NVIDIA GPU acceleration (optional)

GPU acceleration depends on the Windows GPU driver, WSL, and Mesa. First install/update the Windows GPU driver with WSL support and run `wsl --update`. Do not install a Linux NVIDIA kernel/display driver inside WSL.

The installer initially forces software rendering in `/etc/xrdp/startwm.sh`. On an NVIDIA system, copy `support/enable-mint-gpu.py` into Mint and run it as root. It backs up the files it changes, removes the software-rendering override, and selects Mesa's D3D12 driver. It is specifically configured for NVIDIA; review before using it with another GPU vendor. Log out of Cinnamon and reconnect through Remote Desktop after applying it.

Inside the RDP session, run:

```bash
glxinfo -B
```

Hardware acceleration is active when the renderer names the GPU (for example, `D3D12 (NVIDIA GeForce RTX 4070 Ti SUPER)`) and reports `Accelerated: yes`. `llvmpipe` indicates software rendering. The helper `support/check-graphics.py` reports the active renderer and WSL NVIDIA status when run inside the Mint session.

## Storage and cleanup

Keep the `distro` directory, `mint-launch.json`, and both `Start-LinuxMint` launcher files in the install directory. They are the live WSL disk and desktop launcher settings. The installer `cache` contains the ISO, generated root filesystem archive, and logs. After Mint has booted successfully and the login works, the cache can be deleted to reclaim several gigabytes. Those files can be downloaded again during a future installation to a new distro name and install directory.

Back up Windows project folders separately. Do not copy another Mint installation's `ext4.vhdx`, home directory, or authentication files into a fresh installation. To permanently remove a Mint distro, first confirm the exact distro name, then run `wsl --unregister LinuxMint`; this permanently deletes that distro's Linux files, applications, settings, and sign-in data.

## Files

- `Install-MintWSL.ps1` builds and imports the Mint distro.
- `support/` contains the Mint rootfs builder, desktop configuration, launcher templates, and optional GPU helpers.
- `SHA256SUMS.txt` lists checksums for the installer bundle files.

References: [Linux Mint ISO verification](https://linuxmint.com/verify.php), [Microsoft custom WSL distro import](https://learn.microsoft.com/en-us/windows/wsl/use-custom-distro), [Microsoft WSL configuration](https://learn.microsoft.com/en-us/windows/wsl/wsl-config), [Microsoft WSL GUI apps](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps).
