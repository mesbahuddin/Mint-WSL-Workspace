$ErrorActionPreference = 'Stop'
$config = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'mint-launch.json') | ConvertFrom-Json
$distro = [string]$config.DistroName
$linuxUser = [string]$config.LinuxUser
$port = [int]$config.Port
if ($distro -notmatch '^[A-Za-z][A-Za-z0-9_-]{0,40}$') { throw 'Invalid distribution name in launcher settings.' }
if ($linuxUser -notmatch '^[a-z_][a-z0-9_-]{0,30}$') { throw 'Invalid Linux user in launcher settings.' }
if ($port -lt 1024 -or $port -gt 65535) { throw 'Invalid desktop port.' }
$status = & wsl.exe --distribution $distro --user root --exec passwd -S $linuxUser
if ($LASTEXITCODE -ne 0) { throw 'Mint could not start.' }
if (($status -split '\s+')[1] -ne 'P') {
    Write-Host "Choose the Linux password for $linuxUser. Input is hidden."
    & wsl.exe --distribution $distro --user root --exec passwd $linuxUser
    if ($LASTEXITCODE -ne 0) { throw 'Password setup did not finish.' }
}
$keepAlive = Start-Process wsl.exe -ArgumentList "--distribution $distro --exec sleep infinity" -WindowStyle Hidden -PassThru
try {
    & wsl.exe --distribution $distro --user root --exec systemctl start xrdp
    if ($LASTEXITCODE -ne 0) { throw 'The desktop service could not start.' }
    $ready = $false
    for ($attempt=0; $attempt -lt 45; $attempt++) {
        $connection = [Net.Sockets.TcpClient]::new()
        try { $connection.Connect('127.0.0.1',$port); $ready=$true; break }
        catch { Start-Sleep -Seconds 1 }
        finally { $connection.Dispose() }
    }
    if (-not $ready) { throw "Mint did not become available on localhost:$port. Check that the port is free and WSL localhost forwarding is enabled." }
    Write-Host "Login: Xorg / $linuxUser. Keep this launcher open while using Mint."
    Start-Process mstsc.exe -ArgumentList "/v:localhost:$port" -Wait
} finally {
    if (-not $keepAlive.HasExited) { Stop-Process -Id $keepAlive.Id }
}
