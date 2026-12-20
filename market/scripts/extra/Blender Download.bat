@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo            SIBIXEL SCRIPTS - BLENDER DOWNLOAD
echo =========================================================
echo.
echo [INFO] Checking official Blender release information...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_blender_%RANDOM%_%RANDOM%.ps1"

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
    echo [INFO] Blender Download exited with code %PS_EXIT%.
)
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Sibixel-Scripts-Blender/1.0.2'
$downloadDir = Join-Path $env:USERPROFILE 'Downloads'
if (-not (Test-Path -LiteralPath $downloadDir)) { New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null }

$archRaw = $env:PROCESSOR_ARCHITECTURE
$archTag = switch ($archRaw) {
    'AMD64' { 'windows-x64' }
    'ARM64' { 'windows-arm64' }
    default { $null }
}
$archLabel = switch ($archRaw) {
    'AMD64' { 'Windows x64' }
    'ARM64' { 'Windows ARM64' }
    default { $archRaw }
}

if (-not $archTag) {
    Write-Host "[FAILED] Unsupported Windows architecture ($archRaw). Blender Windows MSI requires x64 or ARM64."
    exit 1
}

$partPath = $null
try {
    $relPage = Invoke-WebRequest -Uri 'https://download.blender.org/release/' -UseBasicParsing -UserAgent $ua -TimeoutSec 30
    $dirs = [regex]::Matches($relPage.Content, 'href="(Blender([0-9]+\.[0-9]+)/)"', 'IgnoreCase') | ForEach-Object {
        [pscustomobject]@{ Dir = $_.Groups[1].Value; Ver = [version]$_.Groups[2].Value }
    } | Sort-Object Ver -Descending

    if (-not $dirs -or $dirs.Count -eq 0) {
        throw 'Could not locate any Blender release directories on download.blender.org.'
    }

    $selected = $null
    $selectedDir = $null
    foreach ($d in $dirs) {
        $dirUrl = "https://download.blender.org/release/$($d.Dir)"
        $dirPage = Invoke-WebRequest -Uri $dirUrl -UseBasicParsing -UserAgent $ua -TimeoutSec 30
        $msiPattern = "href=""(blender-([0-9]+\.[0-9]+\.[0-9]+)-$archTag\.msi)"""
        $candidates = [regex]::Matches($dirPage.Content, $msiPattern, 'IgnoreCase') | ForEach-Object {
            [pscustomobject]@{ Name = $_.Groups[1].Value; Ver = [version]$_.Groups[2].Value }
        } | Sort-Object Ver -Descending
        if ($candidates -and $candidates.Count -gt 0) {
            $selected = $candidates[0]
            $selectedDir = $d.Dir
            break
        }
    }

    if (-not $selected) {
        throw "Could not locate a stable Blender $archLabel MSI installer on download.blender.org."
    }

    $msiName = $selected.Name
    $version = $selected.Ver.ToString()
    $directUrl = "https://download.blender.org/release/$selectedDir$msiName"

    Write-Host "[INFO] Latest Stable Version: $version"
    Write-Host "[INFO] Architecture: $archLabel"
    Write-Host "[INFO] Installer: $msiName"
    Write-Host ''

    # Attempt to fetch official SHA-256 checksum from download.blender.org
    $expectedSha = $null
    try {
        $shaUrl = "https://download.blender.org/release/$($selectedDir)blender-$version.sha256"
        $shaResp = Invoke-WebRequest -Uri $shaUrl -UseBasicParsing -UserAgent $ua -TimeoutSec 15
        $shaMatch = [regex]::Match($shaResp.Content, "([0-9a-fA-F]{64})\s+\*?$([regex]::Escape($msiName))", 'IgnoreCase')
        if ($shaMatch.Success) { $expectedSha = $shaMatch.Groups[1].Value.ToLower() }
    } catch {}

    $finalPath = Join-Path $downloadDir $msiName
    if (Test-Path -LiteralPath $finalPath) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($msiName)
        $ext = [System.IO.Path]::GetExtension($msiName)
        $n = 1
        while (Test-Path -LiteralPath $finalPath) {
            $finalPath = Join-Path $downloadDir ("$base ($n)$ext")
            $n++
        }
        Write-Host "[INFO] Existing file found. Saving as: $([System.IO.Path]::GetFileName($finalPath))"
    }
    $partPath = "$finalPath.part"
    if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }

    $mirrors = @(
        'https://download.blender.org/release/',
        'https://mirror.freedif.org/blender/release/',
        'https://mirrors.dotsrc.org/blender/release/',
        'https://ftp.halifax.rwth-aachen.de/blender/release/'
    )

    $downloadedOk = $false
    $lastErr = $null
    foreach ($baseMirror in $mirrors) {
        $tryUrl = "$baseMirror$selectedDir$msiName"
        Write-Host "[DOWNLOAD] Trying source: $baseMirror"
        if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }
        try {
            $req = [System.Net.HttpWebRequest]::Create($tryUrl)
            $req.UserAgent = $ua
            $req.AllowAutoRedirect = $true
            $req.Timeout = 25000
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
                    $elapsedSec = $sw.Elapsed.TotalSeconds
                    if ($elapsedSec -ge 10 -and ($downloaded / $elapsedSec) -lt 204800) {
                        throw "Download speed below 200 KB/s threshold ($([Math]::Round(($downloaded / $elapsedSec) / 1KB, 1)) KB/s). Switching mirror..."
                    }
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
            $downloadedOk = $true
            break
        } catch {
            $lastErr = $_.Exception.Message
            Write-Host "[INFO] Mirror failed: $lastErr"
            if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue }
        }
    }

    if (-not $downloadedOk) {
        throw "All official Blender mirrors failed. Last error: $lastErr"
    }

    Write-Host '[INFO] Validating MSI installer...'
    if (-not (Test-Path -LiteralPath $partPath) -or (Get-Item -LiteralPath $partPath).Length -le 0) {
        throw 'Downloaded file is missing or empty.'
    }

    # Verify OLE Compound File header (D0 CF 11 E0 A1 B1 1A E1) for Windows MSI
    $hdr = New-Object byte[] 8
    $fs = [System.IO.File]::OpenRead($partPath)
    try { $readHdr = $fs.Read($hdr, 0, 8) } finally { $fs.Dispose() }
    if ($readHdr -lt 8 -or $hdr[0] -ne 0xD0 -or $hdr[1] -ne 0xCF -or $hdr[2] -ne 0x11 -or $hdr[3] -ne 0xE0) {
        throw 'Downloaded file is not a valid Windows MSI installer (invalid header).'
    }

    $shaStatus = 'Unavailable'
    if ($expectedSha) {
        Write-Host '[INFO] Verifying SHA-256...'
        $act = (Get-FileHash -LiteralPath $partPath -Algorithm SHA256).Hash.ToLower()
        if ($act -ne $expectedSha) {
            throw 'SHA-256 checksum mismatch. Invalid download removed.'
        }
        $shaStatus = 'Verified'
    }

    $sig = Get-AuthenticodeSignature -LiteralPath $partPath -ErrorAction SilentlyContinue
    if ($sig -and $sig.Status -eq 'HashMismatch') {
        throw 'Digital signature verification failed (HashMismatch).'
    }

    Move-Item -LiteralPath $partPath -Destination $finalPath -Force
    $sizeMb = [Math]::Round((Get-Item -LiteralPath $finalPath).Length / 1MB, 1)

    Write-Host '[SUCCESS] Blender installer downloaded successfully.'
    Write-Host ''
    Write-Host '================================================'
    Write-Host 'BLENDER DOWNLOAD SUMMARY'
    Write-Host '================================================'
    Write-Host "Version       : $version"
    Write-Host "Architecture  : $archLabel"
    Write-Host "Filename      : $([System.IO.Path]::GetFileName($finalPath))"
    Write-Host "File Size     : $sizeMb MB"
    Write-Host "SHA-256       : $shaStatus"
    Write-Host 'Download      : SUCCESS'
    Write-Host "Location      : $downloadDir\"
    Write-Host '================================================'
    Write-Host ''
    Write-Host 'NEXT STEP:'
    Write-Host 'Open your Downloads folder and manually run the Blender Windows Installer.'
    Write-Host '================================================'
    exit 0
} catch {
    if ($partPath -and (Test-Path -LiteralPath $partPath)) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
    }
    Write-Host "[FAILED] $($_.Exception.Message)"
    exit 1
}
