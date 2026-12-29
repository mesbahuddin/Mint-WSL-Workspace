# Run the installed copy via Settings or the Start menu.
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'Backplane.Common.ps1')
    if ($PSScriptRoot -ne $root) { throw 'Use Uninstall Backplane in the Start menu.' }
    Assert-PlainPath $root
    Assert-PlainPath $marker
    $registration = Get-ItemProperty -LiteralPath $reg
    if ([IO.File]::ReadAllText($marker) -ne $packageId -or $registration.PackageId -ne $packageId -or
        $registration.InstallLocation -ne $root) { throw 'Unexpected installation or uninstall entry.' }

    Write-Host "Remove Windows Backplane, its builds and its shortcuts from this account?"
    Write-Host "App folder: $root"
    Write-Host 'Keep Git, CAD downloads, browser data, projects outside the app builds and roaming hub data.'
    Write-Host 'Finish active tasks and quit the desktop from the tray first.'
    if ((Read-Host 'Type YES to uninstall') -ne 'YES') { return }
    Set-Location -LiteralPath $env:USERPROFILE
    if (Get-BackplaneProcess | Where-Object ProcessName -eq 'backplane-gpui') {
        throw 'Quit Backplane from its tray menu first.'
    }
    if (Get-BackplaneProcess | Where-Object { $_.ProcessName -in 'backplane','backplane-hub' }) {
        Assert-PlainPath $guard
        & $guard hub stop --home $hub
        for ($i = 0; $i -lt 60 -and (Get-BackplaneProcess); $i++) { Start-Sleep -Milliseconds 500 }
    }
    if (Get-BackplaneProcess) { throw 'Windows Backplane is still running. Close it and retry.' }

    # Only remove known program directories. Never follow junctions into user data.
    $directories = foreach ($name in 'builds','app-update','.pins') {
        $path = Join-Path $root $name
        if (!(Test-Path -LiteralPath $path)) { continue }
        Assert-PlainPath $path
        $item = Get-Item -LiteralPath $path -Force
        if (!$item.PSIsContainer -or $item.Parent.FullName -ne $root) { throw "Unexpected directory: $path" }
        if (Get-ChildItem -LiteralPath $path -Recurse -Force -Attributes ReparsePoint | Select-Object -First 1) {
            throw "Linked files found in $path. Review before removal."
        }
        $path
    }
    foreach ($path in $directories) {
        Assert-PlainPath $path
        Remove-Item -LiteralPath $path -Recurse -Force
    }
    foreach ($name in 'CURRENT','PREVIOUS','backplane.exe.old','backplane.exe','clients.lock','.guard.lock','Start-Backplane.ps1') {
        $path = Join-Path $root $name
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            Assert-PlainPath $path
            Remove-Item -LiteralPath $path -Force
        }
    }
    foreach ($link in $links) {
        if ((Test-Path -LiteralPath $link.File -PathType Leaf) -and (Test-ManagedLink $link -AllowDirect)) {
            Remove-Item -LiteralPath $link.File -Force
        }
    }
    Remove-Item -LiteralPath $reg -Force
    Remove-Item -LiteralPath (Join-Path $root 'Backplane.Common.ps1') -Force
    Remove-Item -LiteralPath $PSCommandPath -Force
    # Retain the ownership marker when CAD or other data remains, allowing reinstall.
    if (!(Get-ChildItem -LiteralPath $root -Force | Where-Object FullName -ne $marker)) {
        Remove-Item -LiteralPath $marker -Force
        [IO.Directory]::Delete($root, $false)
    }
    Write-Host 'Windows Backplane removed. Git and user data were preserved.'
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    [void](Read-Host 'Press Enter to close')
    exit 1
}
