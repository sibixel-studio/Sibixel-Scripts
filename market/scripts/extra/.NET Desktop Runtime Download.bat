@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo       SIBIXEL SCRIPTS - .NET DESKTOP RUNTIME DOWNLOAD
echo =========================================================
echo.
echo [INFO] Checking Microsoft .NET release metadata...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_dotnet_desktop_%RANDOM%_%RANDOM%.ps1"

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
    echo [INFO] .NET Desktop Runtime Download exited with code %PS_EXIT%.
)
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ua = 'Sibixel-Scripts-DotNetDesktop/1.0.0'
$downloadDir = Join-Path $env:USERPROFILE 'Downloads'
if (-not (Test-Path -LiteralPath $downloadDir)) { New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null }

$archRaw = $env:PROCESSOR_ARCHITECTURE
$rid = switch ($archRaw) {
    'AMD64' { 'win-x64' }
    'ARM64' { 'win-arm64' }
    'x86'   { 'win-x86' }
    default { 'win-x64' }
}

$partPath = $null
try {
    $indexUrl = 'https://builds.dotnet.microsoft.com/dotnet/release-metadata/releases-index.json'
    $index = Invoke-RestMethod -Uri $indexUrl -Headers @{ 'User-Agent' = $ua } -TimeoutSec 25
    $stableChannels = $index.'releases-index' | Where-Object {
        ($_.'support-phase' -eq 'active' -or $_.'support-phase' -eq 'maintenance') -and
        ($_.'latest-release' -notmatch 'preview|rc|alpha|beta')
    } | Sort-Object { [version]($_.'channel-version') } -Descending

    $selectedFile = $null
    $selectedVer = $null
    foreach ($ch in $stableChannels) {
        $relJson = Invoke-RestMethod -Uri $ch.'releases.json' -Headers @{ 'User-Agent' = $ua } -TimeoutSec 25
        $latestTag = $ch.'latest-release'
        $relObj = $relJson.releases | Where-Object { $_.'release-version' -eq $latestTag } | Select-Object -First 1
        if (-not $relObj) { $relObj = $relJson.releases | Select-Object -First 1 }
        if ($relObj -and $relObj.windowsdesktop -and $relObj.windowsdesktop.files) {
            $f = $relObj.windowsdesktop.files | Where-Object { $_.rid -eq $rid -and $_.name -match '\.exe$' } | Select-Object -First 1
            if ($f -and $f.url) {
                $selectedFile = $f
                $selectedVer = $relObj.windowsdesktop.version
                break
            }
        }
    }

    if (-not $selectedFile) {
        throw "Could not locate a stable .NET Desktop Runtime installer for $rid."
    }

    $exeName = $selectedFile.name
    $dlUrl = $selectedFile.url
    $expectedHash = if ($selectedFile.hash) { $selectedFile.hash.ToLower() } else { $null }

    Write-Host "[INFO] Architecture: $rid"
    Write-Host "[INFO] Latest Stable Version: $selectedVer"
    Write-Host "[INFO] File: $exeName"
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
        Write-Host "[INFO] Existing file found. Saving as: $([System.IO.Path]::GetFileName($finalPath))"
    }
    $partPath = "$finalPath.part"
    if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }

    Write-Host '[DOWNLOAD] Downloading .NET Desktop Runtime...'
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
        $outStream.Dispose()
        $inStream.Dispose()
        $resp.Dispose()
    }

    Write-Host '[INFO] Validating installer...'
    if (-not (Test-Path -LiteralPath $partPath) -or (Get-Item -LiteralPath $partPath).Length -le 0) {
        throw 'Downloaded file is missing or empty.'
    }
    $fs = [System.IO.File]::OpenRead($partPath)
    try { $b0 = $fs.ReadByte(); $b1 = $fs.ReadByte() } finally { $fs.Dispose() }
    if ($b0 -ne 0x4D -or $b1 -ne 0x5A) {
        throw 'Downloaded file is not a valid Windows executable (missing MZ header).'
    }

    $hashStatus = 'Unavailable'
    if ($expectedHash -and $expectedHash.Length -eq 128) {
        $act = (Get-FileHash -LiteralPath $partPath -Algorithm SHA512).Hash.ToLower()
        if ($act -ne $expectedHash) { throw 'SHA-512 checksum mismatch.' }
        $hashStatus = 'Verified (SHA-512)'
    } elseif ($expectedHash -and $expectedHash.Length -eq 64) {
        $act = (Get-FileHash -LiteralPath $partPath -Algorithm SHA256).Hash.ToLower()
        if ($act -ne $expectedHash) { throw 'SHA-256 checksum mismatch.' }
        $hashStatus = 'Verified (SHA-256)'
    }

    $sig = Get-AuthenticodeSignature -LiteralPath $partPath -ErrorAction SilentlyContinue
    if ($sig -and $sig.Status -eq 'HashMismatch') {
        throw 'Digital signature verification failed (HashMismatch).'
    }

    Move-Item -LiteralPath $partPath -Destination $finalPath -Force
    $sizeMb = [Math]::Round((Get-Item -LiteralPath $finalPath).Length / 1MB, 1)

    Write-Host '[SUCCESS] Download completed successfully.'
    Write-Host ''
    Write-Host '================================================'
    Write-Host '.NET DESKTOP RUNTIME - DOWNLOAD SUMMARY'
    Write-Host '================================================'
    Write-Host "Version       : $selectedVer ($rid)"
    Write-Host "Filename      : $([System.IO.Path]::GetFileName($finalPath))"
    Write-Host "File Size     : $sizeMb MB"
    Write-Host "Checksum      : $hashStatus"
    Write-Host "Signature     : $(if ($sig) { $sig.Status } else { 'Checked' })"
    Write-Host 'Download      : SUCCESS'
    Write-Host "Location      : $downloadDir\"
    Write-Host '================================================'
    exit 0
} catch {
    if ($partPath -and (Test-Path -LiteralPath $partPath)) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
    }
    Write-Host "[FAILED] $($_.Exception.Message)"
    exit 1
}
