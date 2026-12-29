# Paths shared by the per-user installer, launcher and removal helper.
$root = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Backplane'
$hub = Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'Backplane\hub'
$menu = [Environment]::GetFolderPath('Programs')
$desktop = [Environment]::GetFolderPath('DesktopDirectory')
$reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Backplane'
$psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$guard = Join-Path $root 'backplane.exe'
$marker = Join-Path $root '.windows-backplane-setup'
$packageId = 'Mint-WSL-Workspace/Windows-Backplane-Setup/v1'
$startArgs = '-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "' + (Join-Path $root 'Start-Backplane.ps1') + '"'
$removeArgs = '-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "' + (Join-Path $root 'Uninstall-Backplane.ps1') + '"'
$links = @(
    @{ File = (Join-Path $desktop 'Backplane.lnk'); Args = $startArgs }
    @{ File = (Join-Path $menu 'Backplane.lnk'); Args = $startArgs }
    @{ File = (Join-Path $menu 'Uninstall Backplane.lnk'); Args = $removeArgs }
)

function Assert-PlainPath([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.FullName -ne $Path -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Unexpected or linked path: $Path"
    }
}

function Test-ManagedLink($Definition, [switch]$AllowDirect) {
    $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($Definition.File)
    # An upstream update can point a launch shortcut back to the installed guard.
    if ($AllowDirect -and $Definition.Args -eq $startArgs -and
        $shortcut.TargetPath -eq $guard -and !$shortcut.Arguments) { return $true }
    return ($shortcut.TargetPath -eq $psExe -and $shortcut.Arguments -eq $Definition.Args)
}

function Get-GitBin {
    $locations = @()
    foreach ($key in 'HKCU:\Software\GitForWindows','HKLM:\Software\GitForWindows') {
        $locations += (Get-ItemProperty -LiteralPath $key -Name InstallPath -ErrorAction SilentlyContinue).InstallPath
    }
    $locations += (Join-Path $env:ProgramFiles 'Git'), (Join-Path $env:LOCALAPPDATA 'Programs\Git')
    foreach ($git in Get-Command git.exe -CommandType Application -All -ErrorAction SilentlyContinue) {
        $locations += (Split-Path -Parent (Split-Path -Parent $git.Source))
    }
    foreach ($dir in $locations) {
        if (!$dir) { continue }
        $bin = Join-Path $dir 'bin'
        if ((Test-Path -LiteralPath "$bin\sh.exe" -PathType Leaf) -and
            (Test-Path -LiteralPath "$bin\git.exe" -PathType Leaf) -and
            (Test-Path -LiteralPath "$dir\usr\bin\cygpath.exe" -PathType Leaf)) { return $bin }
    }
}

function Enable-BackplaneShell {
    $bin = Get-GitBin
    if (!$bin) { throw 'Git for Windows with sh.exe and cygpath is required. Install it from https://gitforwindows.org/.' }
    $env:Path = $bin + ';' + $env:Path
    $result = & "$bin\sh.exe" -c 'command -v cygpath && cygpath -am -- .'
    if ($LASTEXITCODE -ne 0 -or !$result) { throw "Cannot resolve Windows folders with $bin\sh.exe." }
}

function Get-BackplaneProcess {
    Get-Process -Name 'backplane*','bp-sh' -ErrorAction SilentlyContinue | Where-Object {
        $_.Path -and $_.Path.StartsWith(($root + '\'), [StringComparison]::OrdinalIgnoreCase)
    }
}
