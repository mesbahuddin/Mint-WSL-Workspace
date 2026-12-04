[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z][A-Za-z0-9_-]{0,40}$')]
    [string]$DistroName = 'LinuxMint',
    [ValidatePattern('^[a-z_][a-z0-9_-]{0,30}$')]
    [string]$LinuxUser = 'mint',
    [string]$InstallRoot = (Join-Path $env:LOCALAPPDATA 'LinuxMint-WSL'),
    [string]$HelperDistro = 'Ubuntu-24.04',
    [ValidateRange(1024,65535)]
    [int]$Port = 3390,
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
function Invoke-WslChecked {
    param([string[]]$WslArgs)
    & wsl.exe @WslArgs
    if ($LASTEXITCODE -ne 0) { throw "WSL command failed (exit $LASTEXITCODE): $($WslArgs[0])" }
}
function Convert-WslPath {
    param([string]$WindowsPath)
    $result = & wsl.exe --distribution $HelperDistro --user root --exec wslpath -a -u $WindowsPath
    if ($LASTEXITCODE -ne 0) { throw "Cannot convert path: $WindowsPath" }
    return (($result -join "`n").Trim())
}
function Write-Utf8File {
    param([string]$Path,[string]$Text)
    [IO.File]::WriteAllText($Path,$Text,(New-Object Text.UTF8Encoding($false)))
}
if ($LinuxUser -in @('root','daemon','nobody')) { throw 'Choose a regular Linux user name, such as mint.' }
if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'This installer targets Windows x64 on Intel/AMD, not Windows on ARM.' }
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { throw 'Install WSL and Ubuntu-24.04 first. See README.md.' }
$existingRaw = & wsl.exe --list --quiet
if ($LASTEXITCODE -ne 0) { throw 'WSL is not ready. Follow the prerequisites in README.md, reboot if requested, then try again.' }
$existing = @($existingRaw | ForEach-Object { ($_ -replace "`0",'').Trim() } | Where-Object { $_ })
if ($existing -contains $DistroName) { throw "A distribution named $DistroName already exists. It was not changed. Choose another name or use its existing launcher." }
if ($existing -notcontains $HelperDistro) { throw "Helper distribution $HelperDistro is missing. Run: wsl --install -d Ubuntu-24.04, finish its first-time setup, then rerun this installer." }
$InstallRoot = [IO.Path]::GetFullPath($InstallRoot)
if ($InstallRoot.StartsWith('\\') -or $InstallRoot -notmatch '^[A-Za-z]:\\') { throw 'Choose a local drive path for InstallRoot.' }
$disk = Join-Path $InstallRoot 'distro'
if (Test-Path -LiteralPath $disk) { throw "The target disk folder already exists: $disk. Choose a different InstallRoot; no files were changed." }
foreach ($name in @('build-mint-rootfs.sh','configure-mint.sh','extract-iso.py','Start-LinuxMint.ps1','Start-LinuxMint.cmd')) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "support\$name"))) { throw "Missing support file: $name. Extract the complete ZIP before running this script." }
}
Write-Host "Mint 22.3 Cinnamon -> $DistroName; user $LinuxUser; desktop localhost:$Port"
Write-Host "Storage: $InstallRoot"
Write-Host "Build helper: $HelperDistro. Allow about 35-40 GB free during setup."
if ($CheckOnly) { Write-Host 'Read-only prerequisite checks passed. Nothing installed.'; return }
New-Item -ItemType Directory -Force -Path $InstallRoot | Out-Null
$cache = Join-Path $InstallRoot 'cache'
New-Item -ItemType Directory -Force -Path $cache | Out-Null
$build = Convert-WslPath (Join-Path $PSScriptRoot 'support\build-mint-rootfs.sh')
$configure = Convert-WslPath (Join-Path $PSScriptRoot 'support\configure-mint.sh')
$cacheLinux = Convert-WslPath $cache
Invoke-WslChecked -WslArgs @('--distribution',$HelperDistro,'--user','root','--exec','bash',$build,$LinuxUser,$cacheLinux)
$archive = Join-Path $cache 'linuxmint-rootfs.tar.gz'
if (-not (Test-Path -LiteralPath $archive)) { throw 'The helper did not create a root filesystem archive.' }
Invoke-WslChecked -WslArgs @('--import',$DistroName,$disk,$archive,'--version','2')
try {
    Invoke-WslChecked -WslArgs @('--distribution',$DistroName,'--user','root','--exec','bash',$configure,$LinuxUser,"$Port")
} catch {
    Write-Warning "Mint was imported, but desktop configuration failed. It has been preserved. Retry the configure-mint.sh step using the instructions in README.md."
    throw
}
$settings = @{ DistroName=$DistroName; LinuxUser=$LinuxUser; Port=$Port } | ConvertTo-Json
Write-Utf8File -Path (Join-Path $InstallRoot 'mint-launch.json') -Text $settings
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'support\Start-LinuxMint.ps1') -Destination $InstallRoot -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'support\Start-LinuxMint.cmd') -Destination $InstallRoot -Force
Write-Host "`nChoose the password for $LinuxUser. Password typing is hidden."
Invoke-WslChecked -WslArgs @('--distribution',$DistroName,'--user','root','--exec','passwd',$LinuxUser)
Write-Host "`nInstalled. Open: $(Join-Path $InstallRoot 'Start-LinuxMint.cmd')"
Write-Host "Remote Desktop login: Xorg / $LinuxUser / the password you just chose."
Write-Host 'The cache contains the verified ISO and import archive; it can be removed after a successful desktop login.'
