@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo         SIBIXEL SCRIPTS - INTERNET CONNECTION TEST
echo =========================================================
echo.
echo [INFO] Running network diagnostics (read-only)...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_nettest_%RANDOM%_%RANDOM%.ps1"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$lines = Get-Content -LiteralPath $env:SELF_BAT -Encoding UTF8; $idx = [Array]::IndexOf($lines, ':: === PS_SCRIPT_START ==='); if ($idx -lt 0) { Write-Host '[FAILED] Embedded script marker not found.'; exit 1 }; $body = $lines[($idx + 1)..($lines.Length - 1)]; [System.IO.File]::WriteAllLines($env:TMP_PS1, $body, (New-Object System.Text.UTF8Encoding($false)))"
if errorlevel 1 (
    echo [FAILED] Could not initialize embedded PowerShell script. Exit code: %errorlevel%
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TMP_PS1%"
set "PS_EXIT=%ERRORLEVEL%"

if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Continue'

Write-Host '[1/4] Checking active network adapters...'
$adapters = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }
$adapterStatus = if ($adapters) { ($adapters | Select-Object -ExpandProperty Name) -join ', ' } else { 'None connected' }
Write-Host "      Active Adapters: $adapterStatus"

Write-Host '[2/4] Checking local IPv4 & default gateway...'
$ipCfg = Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway -ne $null } | Select-Object -First 1
$localIp = if ($ipCfg -and $ipCfg.IPv4Address) { $ipCfg.IPv4Address.IPAddress } else { 'Unavailable' }
$gateway = if ($ipCfg -and $ipCfg.IPv4DefaultGateway) { $ipCfg.IPv4DefaultGateway.NextHop } else { 'Unavailable' }
Write-Host "      Local IPv4     : $localIp"
Write-Host "      Default Gateway: $gateway"

Write-Host '[3/4] Testing internet connectivity (TCP 443)...'
$inetOk = $false
foreach ($ep in @('1.1.1.1', '8.8.8.8')) {
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $iar = $tcp.BeginConnect($ep, 443, $null, $null)
        if ($iar.AsyncWaitHandle.WaitOne(3000, $false) -and $tcp.Connected) {
            $inetOk = $true
            $tcp.Close()
            Write-Host "      [OK] Reached $ep:443"
            break
        }
        $tcp.Close()
    } catch {}
}
if (-not $inetOk) { Write-Host '      [FAILED] Could not reach public endpoints (1.1.1.1 / 8.8.8.8).' }

Write-Host '[4/4] Testing DNS resolution...'
$dnsOk = $false
foreach ($dom in @('microsoft.com', 'github.com')) {
    try {
        $res = Resolve-DnsName -Name $dom -Type A -DnsOnly -ErrorAction Stop | Select-Object -First 1
        if ($res) {
            $dnsOk = $true
            Write-Host "      [OK] Resolved $dom"
            break
        }
    } catch {}
}
if (-not $dnsOk) { Write-Host '      [FAILED] DNS resolution failed.' }

$overall = if ($inetOk -and $dnsOk) { 'ONLINE' } elseif ($inetOk -and -not $dnsOk) { 'INTERNET OK / DNS ISSUE' } else { 'OFFLINE / NO INTERNET' }

Write-Host ''
Write-Host '================================================'
Write-Host 'INTERNET CONNECTION TEST SUMMARY'
Write-Host '================================================'
Write-Host "Adapter Status  : $adapterStatus"
Write-Host "Local IPv4      : $localIp"
Write-Host "Default Gateway : $gateway"
Write-Host "Internet        : $(if ($inetOk) { 'CONNECTED' } else { 'UNREACHABLE' })"
Write-Host "DNS Resolution  : $(if ($dnsOk) { 'WORKING' } else { 'FAILED' })"
Write-Host "Overall Status  : $overall"
Write-Host '================================================'

if ($inetOk -and $dnsOk) { exit 0 }
exit 1
