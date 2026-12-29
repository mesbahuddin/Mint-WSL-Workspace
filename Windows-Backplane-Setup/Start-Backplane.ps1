# Launch Backplane with Git for Windows ahead of any embedded toolchain shells.
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'Backplane.Common.ps1')
    if ($PSScriptRoot -ne $root) { throw 'Run Install-Backplane.ps1 first, then use the Backplane shortcut.' }
    Enable-BackplaneShell
    Start-Process -FilePath $guard -WorkingDirectory $root -WindowStyle Minimized
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Backplane startup failed')
    exit 1
}
