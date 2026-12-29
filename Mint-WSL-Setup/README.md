# Linux Mint Cinnamon on WSL 2

This folder contains a clean installer for Linux Mint 22.3 Cinnamon as a separate WSL 2 distribution, with xrdp for a full desktop in Windows Remote Desktop. The Mint image includes its normal desktop applications. The installer adds only the packages needed to run Mint through xrdp. It does not install Backplane, CAD applications, or an AI agent CLI. Docker Desktop is not used.

After Mint is installed, Backplane and its CAD tools are installed separately. See [Backplane on Mint WSL](BACKPLANE.md), including the workaround for Backplane's FreeCAD release detection error.

## Requirements

- Windows 11 x64 (Intel or AMD) with hardware virtualization enabled.
- WSL 2 and an Ubuntu helper distro. The default helper is `Ubuntu-24.04`.
- Internet access and about 35–40 GB of free disk space during installation.
- The complete folder, including `support/`, extracted to a local Windows drive.

Mint is imported from the official Linux Mint Cinnamon ISO. The installer verifies Mint's signed checksum and the pinned ISO SHA-256 before building the WSL filesystem. It refuses to replace an existing distro or install disk folder.

## Install Mint on a new PC

### 1. Prepare Windows

Extract [the setup ZIP](https://github.com/mesbahuddin/Mint-WSL-Workspace/blob/main/Mint-WSL-Setup.zip) to a folder such as `C:\Mint-WSL-Setup`. If you cloned the repository, use its `Mint-WSL-Setup` folder directly. The ZIP opens with `Install-MintWSL.ps1` at its root. Keep `support` beside it.

Open PowerShell as Administrator and check `wsl.exe --list --verbose`. If you need WSL or the Ubuntu helper, run the install command below. Restart Windows when requested, open Ubuntu and finish its first-run account setup. The helper gets build packages during setup. Its account is separate from the Mint account.

```powershell
wsl.exe --install -d Ubuntu-24.04
```

After the restart, update WSL and confirm the helper appears as version 2. If its registered name is `Ubuntu`, use that exact name in the next step.

```powershell
wsl.exe --update
wsl.exe --list --verbose
```

### 2. Choose the Mint account and location

Run the following from PowerShell in the extracted setup folder under the Windows account that will use Mint. The example matches the original Mint account, install directory and port. Change the drive and username if needed. Choose an unused distro name and a local directory without a `distro` subfolder. The original PC already has `LinuxMint` and should use its existing launcher.

```powershell
Set-Location 'C:\Mint-WSL-Setup'
$mintOptions = @(
    '-DistroName', 'LinuxMint',
    '-LinuxUser', 'mesbah',
    '-InstallRoot', 'F:\Mint-WSL-Workspace\LinuxMint-WSL-Fresh',
    '-HelperDistro', 'Ubuntu-24.04',
    '-Port', '3390'
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Install-MintWSL.ps1 @mintOptions -CheckOnly
```

The precheck looks for the helper, existing distro and disk conflicts, and required files. Check free space and port availability separately. Once the precheck passes, run this in the same PowerShell window.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Install-MintWSL.ps1 @mintOptions
```

Omit `@mintOptions` from both commands for the defaults of `LinuxMint`, user `mint`, `%LOCALAPPDATA%\LinuxMint-WSL`, helper `Ubuntu-24.04` and port `3390`. Choose a new Mint password at the prompt. Typing is hidden. If the prompt was missed, the generated launcher can prompt again, or run `wsl.exe -d LinuxMint -u root -- passwd mesbah` using your own distro and username.

### 3. Recover an interrupted desktop configuration

If the installer specifically reports that **Mint was imported but desktop configuration failed**, fix the reported cause first. The imported distro already exists. From the setup folder, use the same name, user, target and port chosen above. This recovery reapplies the base software rendering settings, so apply any GPU changes afterward.

```powershell
$target = 'F:\Mint-WSL-Workspace\LinuxMint-WSL-Fresh'
$settings = @{ DistroName = 'LinuxMint'; LinuxUser = 'mesbah'; Port = 3390 }
$configure = wsl.exe -d $settings.DistroName -u root -- wslpath -a -u (Resolve-Path .\support\configure-mint.sh).Path
if ($LASTEXITCODE -ne 0) { throw 'Could not locate the setup script in Mint.' }
wsl.exe -d $settings.DistroName -u root -- bash $configure $settings.LinuxUser $settings.Port
if ($LASTEXITCODE -ne 0) { throw 'Desktop configuration still needs attention.' }
$settings | ConvertTo-Json | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $target 'mint-launch.json')
Copy-Item -LiteralPath .\support\Start-LinuxMint.cmd, .\support\Start-LinuxMint.ps1 -Destination $target
```

## Open the desktop

Double-click the generated `Start-LinuxMint.cmd` in the install directory. In Remote Desktop, choose **Xorg**, then sign in with the Linux username and password. The address is `localhost:3390` by default. Keep the launcher open while using Mint; it keeps WSL running. Closing the RDP window disconnects the desktop. Save work before terminating the distro.

Use `wsl --terminate LinuxMint` to stop only Mint. Avoid `wsl --shutdown` during normal use because it stops every WSL 2 distro.

## Keep Linux GUI apps inside Remote Desktop

To match this PC, edit `%USERPROFILE%\.wslconfig` in Windows. Merge the following setting into the existing `[wsl2]` section, preserving other settings. Create the file or section if needed.

```ini
[wsl2]
guiApplications=false
```

This disables WSLg's standalone Linux GUI windows for **all** WSL 2 distributions; Windows does not provide a per-distro setting for this option. Mint's desktop remains available through xrdp. To apply a change to `.wslconfig`, run `wsl --shutdown`, then launch Mint again. Any other running WSL 2 distributions will stop as well.

Launch Linux applications from the Mint panel/menu or a terminal inside the RDP desktop. This keeps them on the Cinnamon desktop. The Welcome window appears on first login; clear **Show this dialog at startup** to prevent it from opening again.

## NVIDIA GPU acceleration (optional)

GPU acceleration depends on the Windows GPU driver, WSL, and Mesa. First install/update the Windows GPU driver with WSL support and run `wsl --update`. Do not install a Linux NVIDIA kernel/display driver inside WSL.

The installer initially forces software rendering in `/etc/xrdp/startwm.sh`. On an NVIDIA system, copy `support/enable-mint-gpu.py` into Mint and run it as root. It backs up the files it changes, removes the software-rendering override, and selects Mesa's D3D12 driver. It is specifically configured for NVIDIA; review before using it with another GPU vendor. Log out of Cinnamon and reconnect through Remote Desktop after applying it.

For the example extraction path, run this in a Mint terminal inside Remote Desktop. Adjust the `/mnt/c/` path to match the setup folder. Install `mesa-utils` if `glxinfo` is missing.

```bash
sudo apt-get install -y mesa-utils
sudo python3 /mnt/c/Mint-WSL-Setup/support/enable-mint-gpu.py
```

Log out of Cinnamon, launch Mint again and run the following inside the new RDP session.

```bash
glxinfo -B
```

Hardware acceleration is active when the renderer names the GPU (for example, `D3D12 (NVIDIA GeForce RTX 4070 Ti SUPER)`) and reports `Accelerated: yes`. `llvmpipe` indicates software rendering. The optional `support/check-graphics.py` also invokes `nvidia-smi` and `solidcraft-cli`. It can report a missing program on a base installation. Use `glxinfo -B` for the desktop check.

## Finish the setup

Confirm that Cinnamon opens in Remote Desktop, the desktop is clean, and apps launched from Mint stay inside it. The installer hides Nemo's system and mounted-volume icons, including the xrdp drive mount. Reopen the generated launcher once to confirm you can reconnect. For Backplane and the design tools, continue to [BACKPLANE.md](BACKPLANE.md) from inside Mint.

## Storage and cleanup

Keep the `distro` directory, `mint-launch.json`, and both `Start-LinuxMint` launcher files in the install directory. They are the live WSL disk and desktop launcher settings. The installer `cache` contains the ISO, generated root filesystem archive, and logs. After Mint has booted successfully and the login works, the cache can be deleted to reclaim several gigabytes. Those files can be downloaded again during a future installation to a new distro name and install directory.

Back up Windows project folders separately. Do not copy another Mint installation's `ext4.vhdx`, home directory, or authentication files into a fresh installation. To permanently remove a Mint distro, first confirm the exact distro name, then run `wsl --unregister LinuxMint`; this permanently deletes that distro's Linux files, applications, settings, and sign-in data.

## Files

- `Install-MintWSL.ps1` builds and imports the Mint distro.
- `support/` contains the Mint rootfs builder, desktop configuration, launcher templates, and optional GPU helpers.
- `SHA256SUMS.txt` lists checksums for the installer bundle files.

References: [Linux Mint ISO verification](https://linuxmint.com/verify.php), [Microsoft custom WSL distro import](https://learn.microsoft.com/en-us/windows/wsl/use-custom-distro), [Microsoft WSL configuration](https://learn.microsoft.com/en-us/windows/wsl/wsl-config), [Microsoft WSL GUI apps](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps).
