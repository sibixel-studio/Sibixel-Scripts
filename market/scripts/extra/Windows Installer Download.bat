@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo        SIBIXEL SCRIPTS - WINDOWS INSTALLER DOWNLOAD
echo =========================================================
echo.
echo Starting Winget detection...
echo.
echo [INFO] Initializing system checks...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_winget_%RANDOM%_%RANDOM%.ps1"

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
    echo [INFO] Winget script exited with code %PS_EXIT%.
)
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'

$os = [System.Environment]::OSVersion.Version
$build = $os.Build
$osName = if ($build -ge 22000) { 'Windows 11' } elseif ($os.Major -eq 10) { 'Windows 10' } else { 'Windows ' + $os.Major }
$archRaw = $env:PROCESSOR_ARCHITECTURE
$arch = switch ($archRaw) {
    'AMD64' { 'x64' }
    'ARM64' { 'ARM64' }
    'x86'   { 'x86' }
    default { $archRaw }
}

$downloadDir = Join-Path $env:USERPROFILE 'Downloads'

Write-Host '[INFO] Checking Windows Package Manager...'
Write-Host "[INFO] Operating System: $osName"
Write-Host "[INFO] Build: $build"
Write-Host "[INFO] Architecture: $arch"
Write-Host ''

if ($os.Major -lt 10 -or ($os.Major -eq 10 -and $build -lt 17763)) {
    Write-Host '[FAILED] Unsupported Windows version. Windows 10 1809 (Build 17763) or later is required.'
    Write-Host ''
    Write-Host '========================================================='
    Write-Host 'WINGET DOWNLOAD SUMMARY'
    Write-Host '========================================================='
    Write-Host "Winget Status       : UNSUPPORTED OS"
    Write-Host "Download Status     : SKIPPED"
    Write-Host '========================================================='
    exit 1
}

function Get-AppInstallerPkg {
    return (Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -ErrorAction SilentlyContinue | Select-Object -First 1)
}

function Get-WingetExe {
    $cmd = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -and (Test-Path -LiteralPath $cmd.Source)) {
        return $cmd.Source
    }
    $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
    if (Test-Path -LiteralPath $alias) {
        return $alias
    }
    $pkg = Get-AppInstallerPkg
    if ($pkg -and $pkg.InstallLocation) {
        $candidate = Join-Path $pkg.InstallLocation 'winget.exe'
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }
    return $null
}

function Get-WingetVersion($exe) {
    if (-not $exe) { return $null }
    try {
        $out = & $exe --version 2>$null
        if ($LASTEXITCODE -eq 0 -and $out) {
            $v = ($out | Select-Object -First 1).ToString().Trim().TrimStart('v', 'V')
            if ($v -match '^[0-9]+(\.[0-9]+)+') {
                return $Matches[0]
            }
        }
    } catch {
        return $null
    }
    return $null
}

function Compare-SemVer($a, $b) {
    try {
        $va = [version](($a -replace '[^0-9\.]', '').Trim('.'))
        $vb = [version](($b -replace '[^0-9\.]', '').Trim('.'))
        return $va.CompareTo($vb)
    } catch {
        return 0
    }
}

function Get-LatestStableWingetRelease {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $api = 'https://api.github.com/repos/microsoft/winget-cli/releases/latest'
        $r = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'Sibixel-Scripts-Winget/1.0.1' } -TimeoutSec 20
        if (-not $r -or $r.prerelease -or -not $r.tag_name) {
            return @{ Ok = $false; Version = $null; Asset = $null; Error = 'Unexpected release metadata format.' }
        }
        $t = $r.tag_name.ToString().Trim().TrimStart('v', 'V')
        if ($t -notmatch '^[0-9]+(\.[0-9]+)+') {
            return @{ Ok = $false; Version = $null; Asset = $null; Error = 'Could not parse release version tag.' }
        }
        $ver = $Matches[0]
        $asset = $r.assets | Where-Object {
            $_.name -match '\.msixbundle$' -and $_.browser_download_url
        } | Select-Object -First 1
        if (-not $asset) {
            return @{ Ok = $false; Version = $ver; Asset = $null; Error = 'No official .msixbundle asset found in latest stable release.' }
        }
        return @{ Ok = $true; Version = $ver; Asset = $asset; Error = $null }
    } catch {
        return @{ Ok = $false; Version = $null; Asset = $null; Error = $_.Exception.Message }
    }
}

function Download-AndValidateMsixBundle($asset, $version) {
    if (-not (Test-Path -LiteralPath $downloadDir)) {
        New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null
    }
    $finalName = "Microsoft.DesktopAppInstaller_$version.msixbundle"
    $finalPath = Join-Path $downloadDir $finalName
    $partPath = "$finalPath.part"

    if (Test-Path -LiteralPath $partPath) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
    }

    Write-Host "[DOWNLOAD] Downloading Microsoft App Installer ($($asset.name))"
    Write-Host "[DOWNLOAD] Destination: $downloadDir"
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $req = [System.Net.HttpWebRequest]::Create($asset.browser_download_url)
    $req.UserAgent = 'Sibixel-Scripts-Winget/1.0.1'
    $req.AllowAutoRedirect = $true
    $req.Timeout = 30000
    $resp = $req.GetResponse()
    $totalBytes = $resp.ContentLength
    $inStream = $resp.GetResponseStream()
    $outStream = [System.IO.File]::Create($partPath)
    $buffer = New-Object byte[] 262144
    $downloaded = [long]0
    $lastPct = -1
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $lastTick = [long]0

    try {
        while (($read = $inStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            $outStream.Write($buffer, 0, $read)
            $downloaded += $read
            if ($totalBytes -gt 0) {
                $pct = [int][Math]::Floor(($downloaded * 100.0) / $totalBytes)
                if ($pct -gt 100) { $pct = 100 }
                if (($pct -ge $lastPct + 10) -or ($pct -eq 100 -and $lastPct -lt 100)) {
                    $lastPct = $pct
                    $filled = [int][Math]::Round(($pct / 100.0) * 24)
                    $bar = ('━' * $filled) + ('─' * (24 - $filled))
                    $dlMb = [Math]::Round($downloaded / 1MB, 1)
                    $totMb = [Math]::Round($totalBytes / 1MB, 1)
                    Write-Host ("[PROGRESS] $bar  $pct%  ($dlMb MB / $totMb MB)")
                }
            } elseif ($sw.ElapsedMilliseconds - $lastTick -ge 2000) {
                $lastTick = $sw.ElapsedMilliseconds
                $dlMb = [Math]::Round($downloaded / 1MB, 1)
                Write-Host ("[PROGRESS] Downloading... $dlMb MB")
            }
        }
    } finally {
        $outStream.Dispose()
        $inStream.Dispose()
        $resp.Dispose()
    }

    Write-Host '[DOWNLOAD] Validating downloaded package...'
    if (-not (Test-Path -LiteralPath $partPath)) {
        throw 'Downloaded file is missing.'
    }
    $fi = Get-Item -LiteralPath $partPath
    if ($fi.Length -le 0) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
        throw 'Downloaded file is empty.'
    }

    # Verify ZIP/MSIX header (PK\x03\x04) so HTML error pages or corrupt files are rejected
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
        throw 'Downloaded file is not a valid MSIX bundle (invalid package header).'
    }

    # Verify SHA-256 digest if provided by GitHub release asset metadata
    if ($asset.digest -and ($asset.digest -match '^sha256:([0-9a-fA-F]{64})$')) {
        $expectedSha = $Matches[1].ToLower()
        $actualSha = (Get-FileHash -LiteralPath $partPath -Algorithm SHA256).Hash.ToLower()
        if ($actualSha -ne $expectedSha) {
            Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
            throw 'SHA-256 checksum mismatch. Invalid download removed.'
        }
        Write-Host "[VERIFIED] SHA-256: $actualSha"
    }

    # Check Authenticode signature (reject corrupted/invalid signatures)
    try {
        $sig = Get-AuthenticodeSignature -LiteralPath $partPath -ErrorAction SilentlyContinue
        if ($sig -and $sig.Status -eq 'HashMismatch') {
            Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
            throw 'Package digital signature verification failed (HashMismatch). Invalid download removed.'
        }
        if ($sig -and $sig.Status -eq 'Valid') {
            Write-Host "[VERIFIED] Digital signature: Valid ($($sig.SignerCertificate.Subject))"
        }
    } catch {
        if ($_.Exception.Message -like '*HashMismatch*') { throw }
    }

    Move-Item -LiteralPath $partPath -Destination $finalPath -Force
    if (-not (Test-Path -LiteralPath $finalPath) -or (Get-Item -LiteralPath $finalPath).Length -le 0) {
        throw 'Could not finalize downloaded installer package.'
    }
    return $finalPath
}

$exe = Get-WingetExe
$curVer = Get-WingetVersion $exe
$appInstaller = Get-AppInstallerPkg
$appVer = if ($appInstaller) { $appInstaller.Version.ToString() } else { 'Not Installed' }

if ($curVer) {
    Write-Host "[INFO] Installed Winget Version: v$curVer"
    Write-Host "[INFO] Installed App Installer Version: $appVer"
} else {
    Write-Host '[INFO] Winget was not detected on this system.'
}

$release = Get-LatestStableWingetRelease
if (-not $release.Ok -or -not $release.Version -or -not $release.Asset) {
    Write-Host "[SKIPPED] Update check unavailable. ($($release.Error))"
    Write-Host ''
    Write-Host '========================================================='
    Write-Host 'WINGET DOWNLOAD SUMMARY'
    Write-Host '========================================================='
    Write-Host "Winget Status       : UPDATE CHECK UNAVAILABLE"
    if ($curVer) { Write-Host "Installed Version   : v$curVer" }
    Write-Host 'Download Status     : SKIPPED'
    Write-Host '========================================================='
    exit 0
}

$latestVer = $release.Version
Write-Host "[INFO] Latest Stable Winget Version: v$latestVer"

# Case C: Already up to date
if ($curVer -and (Compare-SemVer $curVer $latestVer) -ge 0) {
    Write-Host '[SKIPPED] Already up to date. No download required.'
    Write-Host ''
    Write-Host '========================================================='
    Write-Host 'WINGET DOWNLOAD SUMMARY'
    Write-Host '========================================================='
    Write-Host 'Winget Status       : ALREADY UP TO DATE'
    Write-Host "Installed Version   : v$curVer"
    Write-Host "Available Version   : v$latestVer"
    Write-Host 'Download Status     : SKIPPED'
    Write-Host '========================================================='
    exit 0
}

# Case A (missing) or Case B (outdated) -> Download only
$statusLabel = if ($curVer) { 'UPDATE AVAILABLE' } else { 'INSTALL REQUIRED' }
if ($curVer) {
    Write-Host '[UPDATE] A newer version is available.'
} else {
    Write-Host '[INFO] Winget installation is required.'
}

try {
    $savedPath = Download-AndValidateMsixBundle $release.Asset $latestVer
    Write-Host '[SUCCESS] Installer downloaded successfully.'
    Write-Host ''
    Write-Host '========================================================='
    Write-Host 'WINGET DOWNLOAD SUMMARY'
    Write-Host '========================================================='
    Write-Host "Winget Status       : $statusLabel"
    if ($curVer) { Write-Host "Installed Version   : v$curVer" }
    Write-Host "Available Version   : v$latestVer"
    Write-Host "Download Status     : SUCCESS"
    Write-Host "Installer Filename  : $([System.IO.Path]::GetFileName($savedPath))"
    Write-Host "Download Location   : $downloadDir"
    Write-Host '========================================================='
    Write-Host ''
    Write-Host 'NEXT STEP:'
    Write-Host 'Open the downloaded Microsoft App Installer .msixbundle manually.'
    if ($curVer) {
        Write-Host 'Follow the on-screen instructions and select Update.'
    } else {
        Write-Host 'Follow the on-screen instructions to install Winget.'
    }
    Write-Host '========================================================='
    exit 0
} catch {
    $msg = $_.Exception.Message
    Write-Host "[FAILED] $msg"
    Write-Host ''
    Write-Host '========================================================='
    Write-Host 'WINGET DOWNLOAD SUMMARY'
    Write-Host '========================================================='
    Write-Host "Winget Status       : $statusLabel"
    if ($curVer) { Write-Host "Installed Version   : v$curVer" }
    Write-Host "Available Version   : v$latestVer"
    Write-Host 'Download Status     : FAILED'
    Write-Host "Reason              : $msg"
    Write-Host '========================================================='
    exit 1
}
