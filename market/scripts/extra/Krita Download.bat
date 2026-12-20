@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo             SIBIXEL SCRIPTS - KRITA DOWNLOAD
echo =========================================================
echo.
echo [INFO] Checking official Krita stable releases...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_krita_%RANDOM%_%RANDOM%.ps1"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$lines = Get-Content -LiteralPath $env:SELF_BAT -Encoding UTF8; $idx = [Array]::IndexOf($lines, ':: === PS_SCRIPT_START ==='); if ($idx -lt 0) { Write-Host '[FAILED] Embedded script marker not found.'; exit 1 }; $body = $lines[($idx + 1)..($lines.Length - 1)]; [System.IO.File]::WriteAllLines($env:TMP_PS1, $body, (New-Object System.Text.UTF8Encoding($false)))"
if errorlevel 1 (
    echo [FAILED] Could not initialize embedded PowerShell script. Exit code: %errorlevel%
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TMP_PS1%"
set "PS_EXIT=%ERRORLEVEL%"

if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1

if %PS_EXIT% neq 0 (
    echo.
    echo [INFO] Krita Download exited with code %PS_EXIT%.
)
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Sibixel-Scripts-Krita/1.0.0'
$downloadDir = Join-Path $env:USERPROFILE 'Downloads'
if (-not (Test-Path -LiteralPath $downloadDir)) { New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null }

$archRaw = $env:PROCESSOR_ARCHITECTURE
if ($archRaw -ne 'AMD64') {
    Write-Host "[FAILED] Official Krita Windows x64 installer requires AMD64 (detected: $archRaw)."
    exit 1
}

$partPath = $null
try {
    $baseUrl = 'https://download.kde.org/stable/krita/'
    $idxHtml = (Invoke-WebRequest -Uri $baseUrl -UseBasicParsing -UserAgent $ua -TimeoutSec 25).Content
    $dirs = [regex]::Matches($idxHtml, 'href="([0-9]+\.[0-9]+(?:\.[0-9]+)?)/"') | ForEach-Object {
        [pscustomobject]@{ Dir = $_.Groups[1].Value; Ver = [version]$_.Groups[1].Value }
    } | Sort-Object Ver -Descending

    $exeName = $null
    $dlUrl = $null
    $verStr = $null
    foreach ($d in $dirs) {
        $verUrl = "$baseUrl$($d.Dir)/"
        $verHtml = (Invoke-WebRequest -Uri $verUrl -UseBasicParsing -UserAgent $ua -TimeoutSec 25).Content
        $m = [regex]::Matches($verHtml, 'href="(krita-x64-[^"]+-setup\.exe)"', 'IgnoreCase') | Select-Object -First 1
        if ($m) {
            $exeName = $m.Groups[1].Value
            $dlUrl = "$verUrl$exeName"
            $verStr = $d.Dir
            break
        }
    }

    if (-not $dlUrl) {
        throw 'Could not locate a stable Krita Windows x64 setup installer.'
    }

    Write-Host "[INFO] Latest Stable Version: $verStr"
    Write-Host "[INFO] Architecture: Windows x64"
    Write-Host "[INFO] Installer: $exeName"
    Write-Host ''

    $finalPath = Join-Path $downloadDir $exeName
    if (Test-Path -LiteralPath $finalPath) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($exeName)
        $ext = [System.IO.Path]::GetExtension($exeName)
        $n = 1
        while (Test-Path -LiteralPath $finalPath) {
            $finalPath = Join-Path $downloadDir ("$base ($n)$ext")
            $n++
        }
    }
    $partPath = "$finalPath.part"
    if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }

    Write-Host '[DOWNLOAD] Downloading Krita Windows Installer...'
    $req = [System.Net.HttpWebRequest]::Create($dlUrl)
    $req.UserAgent = $ua
    $req.AllowAutoRedirect = $true
    $req.Timeout = 30000
    $resp = $req.GetResponse()
    $totalBytes = $resp.ContentLength
    $inStream = $resp.GetResponseStream()
    $outStream = [System.IO.File]::Create($partPath)
    $buffer = New-Object byte[] 262144
    $downloaded = [long]0
    $nextPct = 25
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $lastTick = [long]0

    try {
        while (($read = $inStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            $outStream.Write($buffer, 0, $read)
            $downloaded += $read
            if ($totalBytes -gt 0) {
                $pct = [int][Math]::Floor(($downloaded * 100.0) / $totalBytes)
                if ($pct -ge $nextPct) {
                    if ($pct -gt 100) { $pct = 100 }
                    Write-Host "[PROGRESS] $pct% - $([Math]::Round($downloaded/1MB,1)) MB / $([Math]::Round($totalBytes/1MB,1)) MB"
                    while ($nextPct -le $pct) { $nextPct += 25 }
                }
            } elseif ($sw.ElapsedMilliseconds -ge ($lastTick + 2000)) {
                $lastTick = $sw.ElapsedMilliseconds
                Write-Host "[PROGRESS] Downloading... $([Math]::Round($downloaded/1MB,1)) MB"
            }
        }
    } finally {
        $outStream.Dispose(); $inStream.Dispose(); $resp.Dispose()
    }

    if (-not (Test-Path -LiteralPath $partPath) -or (Get-Item -LiteralPath $partPath).Length -le 0) {
        throw 'Downloaded file is missing or empty.'
    }
    $fs = [System.IO.File]::OpenRead($partPath)
    try { $b0 = $fs.ReadByte(); $b1 = $fs.ReadByte() } finally { $fs.Dispose() }
    if ($b0 -ne 0x4D -or $b1 -ne 0x5A) {
        throw 'Downloaded file is not a valid Windows executable (missing MZ header).'
    }

    $sig = Get-AuthenticodeSignature -LiteralPath $partPath -ErrorAction SilentlyContinue
    if ($sig -and $sig.Status -eq 'HashMismatch') {
        throw 'Digital signature verification failed (HashMismatch).'
    }

    Move-Item -LiteralPath $partPath -Destination $finalPath -Force
    $sizeMb = [Math]::Round((Get-Item -LiteralPath $finalPath).Length / 1MB, 1)

    Write-Host '[SUCCESS] Krita installer downloaded successfully.'
    Write-Host ''
    Write-Host '================================================'
    Write-Host 'KRITA DOWNLOAD SUMMARY'
    Write-Host '================================================'
    Write-Host "Version       : $verStr (Windows x64)"
    Write-Host "Filename      : $([System.IO.Path]::GetFileName($finalPath))"
    Write-Host "File Size     : $sizeMb MB"
    Write-Host 'Download      : SUCCESS'
    Write-Host "Location      : $downloadDir\"
    Write-Host '================================================'
    exit 0
} catch {
    if ($partPath -and (Test-Path -LiteralPath $partPath)) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }
    Write-Host "[FAILED] $($_.Exception.Message)"
    exit 1
}
