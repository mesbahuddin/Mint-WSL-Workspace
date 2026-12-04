# Mint WSL Workspace

Portable Linux Mint WSL setup instructions, installer scripts, and the Windows Remote Desktop launcher.

- Fresh-install guide and scripts: [Mint-WSL-Setup](Mint-WSL-Setup/README.md)
- Active distro launcher: [LinuxMint-WSL-Fresh](LinuxMint-WSL-Fresh/Start-LinuxMint.cmd)

## Local distro data

The active distro disk at `LinuxMint-WSL-Fresh/distro/ext4.vhdx` is intentionally excluded from Git. It contains the live Linux system and installed applications, is large and machine-specific, and changes as Mint is used. A Git clone contains the setup files and launcher, not a copy of the installed distro. Back up the VHDX separately when needed.
