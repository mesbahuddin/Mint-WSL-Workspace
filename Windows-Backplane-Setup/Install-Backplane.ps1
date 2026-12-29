# Run in 64-bit Windows PowerShell 5.1 as the desktop user.
[CmdletBinding()]
param([switch]$NoLaunch)

$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT' -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
    throw 'Use 64-bit Windows PowerShell on an x64 Windows PC.'
}
. (Join-Path $PSScriptRoot 'Backplane.Common.ps1')
if ($env:BACKPLANE_HOME -and $env:BACKPLANE_HOME -ne $hub) { throw 'Setup requires the standard per-user hub. Check BACKPLANE_HOME.' }
if ($PSScriptRoot -eq $root) { throw 'Extract setup outside the application directory.' }
$helpers = 'Backplane.Common.ps1','Start-Backplane.ps1','Uninstall-Backplane.ps1'
foreach ($file in $helpers) { Assert-PlainPath (Join-Path $PSScriptRoot $file) }

# Never adopt a standalone install or silently replace somebody else's shortcuts.
$managed = $false
if (Test-Path -LiteralPath $root) {
    Assert-PlainPath $root
    if (Test-Path -LiteralPath $marker -PathType Leaf) {
        Assert-PlainPath $marker
        $managed = ([IO.File]::ReadAllText($marker) -eq $packageId)
    }
    if (!$managed -and (Get-ChildItem -LiteralPath $root -Force)) {
        throw "Existing installation or files at $root. Setup only manages installations it created."
    }
}
if (Test-Path -LiteralPath $reg) {
    $existing = Get-ItemProperty -LiteralPath $reg
    if (!$managed -or $existing.InstallLocation -ne $root -or $existing.PackageId -ne $packageId) {
        throw 'Another Backplane uninstall entry exists. No changes made.'
    }
}
foreach ($link in $links) {
    if (Test-Path -LiteralPath $link.File) {
        Assert-PlainPath $link.File
        if (!$managed -or !(Test-ManagedLink $link -AllowDirect)) { throw "Shortcut already in use: $($link.File)" }
    }
}
if (Get-BackplaneProcess) { throw 'Close Windows Backplane and stop its hub before running setup.' }
foreach ($name in @($helpers) + @('builds','backplane.exe','CURRENT')) {
    $path = Join-Path $root $name
    if (Test-Path -LiteralPath $path) { Assert-PlainPath $path }
}

function Install-NativeRelease {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    $release = Invoke-RestMethod -Uri 'https://api.github.com/repos/BackplaneWorks/Backplane/releases/latest' -UseBasicParsing
    $tag = [string]$release.tag_name
    if ($release.draft -or $release.prerelease -or $tag -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') {
        throw "Unexpected stable release tag: $tag"
    }
    $file = "backplane-$tag-windows-x64-native.zip"
    $asset = @($release.assets | Where-Object { $_.name -ceq $file })
    if ($asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:[0-9a-f]{64}$') {
        throw "Missing Windows x64 archive or SHA-256 digest for $tag."
    }
    $url = "https://github.com/BackplaneWorks/Backplane/releases/download/$tag/$file"
    $parent = Split-Path -Parent $root
    $stage = Join-Path $parent ('Backplane-setup-' + [guid]::NewGuid().ToString('N'))
    [void](New-Item -Path $stage -ItemType Directory)
    try {
        Write-Host "Downloading $file from GitHub..."
        $zip = Join-Path $stage $file
        Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
        $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        if ("sha256:$hash" -ne $asset[0].digest) { throw 'Backplane download failed SHA-256 verification.' }
        Write-Host "Verified SHA-256 $hash"
        $build = Join-Path $stage $tag
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $build)
        foreach ($binary in 'backplane.exe','backplane-gpui.exe','backplane-hub.exe','bp-sh.exe') {
            Assert-PlainPath (Join-Path $build $binary)
        }
        [void][IO.Directory]::CreateDirectory($root)
        Assert-PlainPath $root
        [IO.File]::WriteAllText($marker, $packageId)
        $builds = Join-Path $root 'builds'
        [void][IO.Directory]::CreateDirectory($builds)
        Assert-PlainPath $builds
        $target = Join-Path $builds $tag
        if (Test-Path -LiteralPath $target) { throw "Build already exists: $target" }
        $stagedCurrent = Join-Path $stage 'CURRENT'
        [IO.File]::WriteAllText($stagedCurrent, $tag + [char]10)
        [IO.Directory]::Move($build, $target)
        $copied = $false
        try {
            [IO.File]::Copy((Join-Path $target 'backplane.exe'), $guard)
            $copied = $true
            [IO.File]::Move($stagedCurrent, (Join-Path $root 'CURRENT'))
        } catch {
            if ($copied) { [IO.File]::Delete($guard) }
            [IO.Directory]::Move($target, $build)
            throw
        }
        return $tag
    } finally {
        if ((Split-Path -Parent $stage) -ne $parent -or (Split-Path -Leaf $stage) -notmatch '^Backplane-setup-[a-f0-9]{32}$') {
            throw 'Unexpected setup directory.'
        }
        Assert-PlainPath $stage
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}

if (!(Get-GitBin)) {
    if (!(Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        throw 'Install Git for Windows from https://gitforwindows.org/ or install App Installer (WinGet), then retry.'
    }
    Write-Host 'Installing Git for Windows with WinGet...'
    & winget.exe install --id Git.Git --exact --source winget --silent --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0 -and !(Get-GitBin)) { throw "Git for Windows installation failed ($LASTEXITCODE)." }
}
Enable-BackplaneShell

$current = Join-Path $root 'CURRENT'
if ($managed -and (Test-Path -LiteralPath $current)) {
    $version = [IO.File]::ReadAllText($current).Trim()
    if ($version -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') { throw 'Unexpected CURRENT build. Check the installed app.' }
    Assert-PlainPath $guard
    foreach ($exe in 'backplane-hub.exe','backplane-gpui.exe') {
        Assert-PlainPath (Join-Path $root "builds\$version\$exe")
    }
    Write-Host "Refreshing shortcuts and helpers for $version. Use Backplane for app updates."
} else {
    $version = Install-NativeRelease
}
foreach ($file in $helpers) {
    $source = Join-Path $PSScriptRoot $file
    [IO.File]::Copy($source, (Join-Path $root $file), $true)
}

$wsh = New-Object -ComObject WScript.Shell
foreach ($link in $links) {
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $link.File))
    $shortcut = $wsh.CreateShortcut($link.File)
    $shortcut.TargetPath = $psExe
    $shortcut.Arguments = $link.Args
    $shortcut.WorkingDirectory = $root
    $shortcut.IconLocation = "$guard,0"
    $shortcut.Save()
    if (!(Test-ManagedLink $link)) { throw "Could not verify $($link.File)" }
}

$properties = @{
    DisplayName = 'Backplane'
    DisplayVersion = $version.TrimStart('v')
    DisplayIcon = "$guard,0"
    InstallLocation = $root
    UninstallString = '"' + $psExe + '" ' + $removeArgs
    PackageId = $packageId
}
if (!(Test-Path -LiteralPath $reg)) { [void](New-Item -Path $reg -Force) }
foreach ($key in $properties.Keys) {
    [void](New-ItemProperty -LiteralPath $reg -Name $key -Value $properties[$key] -PropertyType String -Force)
}
Write-Host "Installed Backplane $version in $root. Verified desktop and Start menu shortcuts."
if ($NoLaunch) { Write-Host 'Startup check skipped (-NoLaunch).'; return }

Write-Host 'Opening Backplane and checking the desktop and hub...'
Start-Process -FilePath $psExe -ArgumentList $startArgs -WorkingDirectory $root -WindowStyle Hidden
$deadline = (Get-Date).AddSeconds(90)
do {
    Start-Sleep -Seconds 2
    $running = @(Get-BackplaneProcess)
    if (($running.ProcessName -contains 'backplane-gpui') -and ($running.ProcessName -contains 'backplane-hub')) {
        $status = & $guard hub status --home $hub
        if ($LASTEXITCODE -eq 0 -and ($status -match '^Running\b')) {
            Write-Host ($status -join [Environment]::NewLine)
            Write-Host 'Backplane desktop and hub started successfully.'
            return
        }
    }
} while ((Get-Date) -lt $deadline)
throw 'Installed, but startup could not be confirmed. Check the Backplane window and the recovery steps in README.md.'
