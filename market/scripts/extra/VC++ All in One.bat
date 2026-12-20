@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo          SIBIXEL SCRIPTS - VC++ ALL IN ONE
echo =========================================================
echo.
echo [INFO] Checking TechPowerUp for the latest Visual C++ Runtimes package...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_vcpp_%RANDOM%_%RANDOM%.ps1"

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
    echo [INFO] VC++ All in One script exited with code %PS_EXIT%.
)
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$pageUrl = 'https://www.techpowerup.com/download/visual-c-redistributable-runtime-package-all-in-one/'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Sibixel-Scripts-VCPP/1.0.1'
$downloadDir = Join-Path $env:USERPROFILE 'Downloads'

if (-not (Test-Path -LiteralPath $downloadDir)) {
    New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null
}

try {
    $resp = Invoke-WebRequest -Uri $pageUrl -UseBasicParsing -UserAgent $ua -TimeoutSec 30
    $html = $resp.Content
    if (-not $html -or $html.Length -lt 1000) {
        throw 'Received empty or invalid response from TechPowerUp.'
    }

    $fileMatch = [regex]::Match($html, 'Visual-C-Runtimes-All-in-One-[^"<\s]+\.zip', 'IgnoreCase')
    if (-not $fileMatch.Success) {
        throw 'Could not locate the latest Visual C++ Runtimes ZIP filename on TechPowerUp.'
    }
    $zipName = $fileMatch.Value

    $idMatch = [regex]::Match($html, 'name="id"\s+value="([^"]+)"', 'IgnoreCase')
    if (-not $idMatch.Success) {
        throw 'Could not locate the TechPowerUp download ID.'
    }
    $dlId = $idMatch.Groups[1].Value

    # Scope SHA-256 search to the latest release block preceding its download form
    $latestBlock = $html.Substring(0, $idMatch.Index)
    $shaMatch = [regex]::Match($latestBlock, 'SHA256:</div>\s*<div class="hash-value">([0-9a-fA-F]{64})</div>', 'IgnoreCase')
    if (-not $shaMatch.Success) {
        $shaMatch = [regex]::Match($latestBlock, '\b([0-9a-fA-F]{64})\b')
    }
    $expectedSha = if ($shaMatch.Success) { $shaMatch.Groups[1].Value.ToLower() } else { $null }

    $releaseTitle = ($zipName -replace '\.zip$', '' -replace '-', ' ')
    $dateMatch = [regex]::Match($zipName, '([A-Za-z]+-\d{4})\.zip$', 'IgnoreCase')
    $releaseDate = if ($dateMatch.Success) { $dateMatch.Groups[1].Value.Replace('-', ' ') } else { 'Latest' }

    Write-Host "[INFO] Latest Release: $releaseTitle"
    Write-Host "[INFO] Release Date: $releaseDate"
    Write-Host "[INFO] File: $zipName"
    if ($expectedSha) {
        Write-Host "[INFO] Published SHA-256: $expectedSha"
    } else {
        Write-Host '[INFO] Published SHA-256: Unavailable'
    }
    Write-Host ''

    # Resolve duplicate-safe destination filename without overwriting existing user files
    $finalPath = Join-Path $downloadDir $zipName
    if (Test-Path -LiteralPath $finalPath) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($zipName)
        $ext = [System.IO.Path]::GetExtension($zipName)
        $n = 1
        while (Test-Path -LiteralPath $finalPath) {
            $finalPath = Join-Path $downloadDir ("$base ($n)$ext")
            $n++
        }
        Write-Host "[INFO] Existing file found. Saving as: $([System.IO.Path]::GetFileName($finalPath))"
    }
    $partPath = "$finalPath.part"
    if (Test-Path -LiteralPath $partPath) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
    }

    Write-Host '[DOWNLOAD] Fetching available TechPowerUp mirror...'
    $mirrorResp = Invoke-WebRequest -Uri $pageUrl -Method POST -Body "id=$dlId" -Headers @{ Referer = $pageUrl } -UseBasicParsing -UserAgent $ua -TimeoutSec 30
    $serverMatch = [regex]::Match($mirrorResp.Content, 'name="server_id"\s+value="([^"]+)"', 'IgnoreCase')
    if (-not $serverMatch.Success) {
        throw 'Could not locate an active TechPowerUp mirror server ID.'
    }
    $serverId = $serverMatch.Groups[1].Value

    Write-Host "[DOWNLOAD] Downloading Visual C++ Redistributable Runtimes All-in-One (mirror $serverId)..."

    # Request mirror/download URL via TechPowerUp download endpoint
    $postReq = [System.Net.HttpWebRequest]::Create($pageUrl)
    $postReq.Method = 'POST'
    $postReq.ContentType = 'application/x-www-form-urlencoded'
    $postReq.UserAgent = $ua
    $postReq.Referer = $pageUrl
    $postReq.AllowAutoRedirect = $true
    $postReq.Timeout = 30000
    $postBytes = [System.Text.Encoding]::ASCII.GetBytes("id=$dlId&server_id=$serverId")
    $postReq.ContentLength = $postBytes.Length
    $reqStream = $postReq.GetRequestStream()
    try {
        $reqStream.Write($postBytes, 0, $postBytes.Length)
    } finally {
        $reqStream.Dispose()
    }

    $dlResp = $postReq.GetResponse()
    $totalBytes = $dlResp.ContentLength
    $inStream = $dlResp.GetResponseStream()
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
                    $dlMb = [Math]::Round($downloaded / 1MB, 1)
                    $totMb = [Math]::Round($totalBytes / 1MB, 1)
                    Write-Host "[PROGRESS] $pct% - $dlMb MB / $totMb MB"
                    while ($nextPct -le $pct) { $nextPct += 25 }
                }
            } elseif ($sw.ElapsedMilliseconds -ge ($lastTick + 2000)) {
                $lastTick = $sw.ElapsedMilliseconds
                $dlMb = [Math]::Round($downloaded / 1MB, 1)
                Write-Host "[PROGRESS] Downloading... $dlMb MB"
            }
        }
    } finally {
        $outStream.Dispose()
        $inStream.Dispose()
        $dlResp.Dispose()
    }

    Write-Host '[INFO] Validating ZIP archive...'
    if (-not (Test-Path -LiteralPath $partPath)) {
        throw 'Downloaded file is missing.'
    }
    $fi = Get-Item -LiteralPath $partPath
    if ($fi.Length -le 0) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
        throw 'Downloaded file is empty.'
    }

    # Verify ZIP magic header (PK\x03\x04)
    $fs = [System.IO.File]::OpenRead($partPath)
    try {
        $b0 = $fs.ReadByte()
        $b1 = $fs.ReadByte()
        $b2 = $fs.ReadByte()
        $b3 = $fs.ReadByte()
    } finally {
        $fs.Dispose()
    }
    if ($b0 -ne 0x50 -or $b1 -ne 0x4B -or $b2 -ne 0x03 -or $b3 -ne 0x04) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
        throw 'Downloaded file is not a valid ZIP archive (invalid header).'
    }

    # Validate ZIP archive structure
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($partPath)
    try {
        if ($zip.Entries.Count -le 0) {
            throw 'Downloaded ZIP archive contains no entries.'
        }
    } finally {
        $zip.Dispose()
    }

    $shaStatus = 'Unavailable'
    if ($expectedSha) {
        Write-Host '[INFO] Verifying SHA-256...'
        $actualSha = (Get-FileHash -LiteralPath $partPath -Algorithm SHA256).Hash.ToLower()
        if ($actualSha -ne $expectedSha) {
            Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
            throw 'SHA-256 checksum mismatch. Invalid download removed.'
        }
        $shaStatus = 'Verified'
    }

    Move-Item -LiteralPath $partPath -Destination $finalPath -Force
    $finalSizeMb = [Math]::Round((Get-Item -LiteralPath $finalPath).Length / 1MB, 1)

    Write-Host '[SUCCESS] Download completed successfully.'
    Write-Host ''
    Write-Host '================================================'
    Write-Host 'VC++ ALL IN ONE - DOWNLOAD SUMMARY'
    Write-Host '================================================'
    Write-Host "Release       : $releaseTitle"
    Write-Host "Filename      : $([System.IO.Path]::GetFileName($finalPath))"
    Write-Host "File Size     : $finalSizeMb MB"
    Write-Host "SHA-256       : $shaStatus"
    Write-Host 'Download      : SUCCESS'
    Write-Host "Location      : $downloadDir\"
    Write-Host '================================================'
    Write-Host ''
    Write-Host 'NEXT STEP:'
    Write-Host 'Open your Downloads folder and extract the downloaded ZIP file manually.'
    Write-Host 'The included installer can be run manually when needed.'
    Write-Host '================================================'
    exit 0
} catch {
    $msg = $_.Exception.Message
    if ($partPath -and (Test-Path -LiteralPath $partPath)) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
    }
    Write-Host "[FAILED] $msg"
    exit 1
}
