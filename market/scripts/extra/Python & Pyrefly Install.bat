@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo       SIBIXEL SCRIPTS - PYTHON ^& PYREFLY INSTALL
echo =========================================================
echo.
echo [INFO] Checking Python and Pyrefly status...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_py_pyrefly_%RANDOM%_%RANDOM%.ps1"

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
    echo [INFO] Python ^& Pyrefly Install exited with code %PS_EXIT%.
)
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ua = 'Sibixel-Scripts-PyPyrefly/1.0.1'
$archRaw = $env:PROCESSOR_ARCHITECTURE
$pyArchSuffix = switch ($archRaw) {
    'AMD64' { '-amd64.exe' }
    'ARM64' { '-arm64.exe' }
    'x86'   { '.exe' }
    default { '-amd64.exe' }
}

function Find-PythonExe {
    $cmd = Get-Command python.exe -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -and ($cmd.Source -notmatch 'WindowsApps\\python\.exe$')) { return $cmd.Source }
    $localPy = Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python3*') -Filter 'python.exe' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
    if ($localPy) { return $localPy.FullName }
    return $null
}

function Get-PyVersion($exe) {
    if (-not $exe) { return $null }
    try {
        $out = & $exe --version 2>$null
        if ($LASTEXITCODE -eq 0 -and $out -match 'Python\s+([0-9]+\.[0-9]+\.[0-9]+)') { return $Matches[1] }
    } catch {}
    return $null
}

function Get-LatestPythonVersion {
    $ftp = (Invoke-WebRequest -Uri 'https://www.python.org/ftp/python/' -UseBasicParsing -UserAgent $ua -TimeoutSec 25).Content
    $vers = [regex]::Matches($ftp, 'href="(3\.[0-9]+\.[0-9]+)/"') | ForEach-Object { [version]$_.Groups[1].Value } | Sort-Object -Descending
    foreach ($v in $vers) {
        $vs = $v.ToString()
        $url = "https://www.python.org/ftp/python/$vs/python-$vs$pyArchSuffix"
        try {
            $req = [System.Net.HttpWebRequest]::Create($url)
            $req.Method = 'HEAD'
            $req.UserAgent = $ua
            $req.Timeout = 10000
            $resp = $req.GetResponse()
            $resp.Dispose()
            return @{ Version = $vs; Url = $url }
        } catch {}
    }
    return $null
}

$pyPrev = 'Not installed'
$pyLatest = 'Unknown'
$pyResult = 'Failed'
$pyInstalled = 'None'

$pfPrev = 'Not installed'
$pfLatest = 'Unknown'
$pfResult = 'Failed'
$pfInstalled = 'None'

$tmpInstaller = $null
try {
    $pyExe = Find-PythonExe
    $curPyVer = Get-PyVersion $pyExe
    if ($curPyVer) { $pyPrev = $curPyVer }

    $latestPyInfo = Get-LatestPythonVersion
    if (-not $latestPyInfo) { throw 'Could not determine latest stable Python release from python.org.' }
    $pyLatest = $latestPyInfo.Version

    if ($curPyVer -and ([version]$curPyVer -ge [version]$pyLatest)) {
        $pyResult = 'Already up to date'
        $pyInstalled = $curPyVer
        Write-Host "[SKIPPED] Python $curPyVer is already up to date."
    } else {
        $tmpInstaller = Join-Path $env:TEMP ("python-$pyLatest$pyArchSuffix")
        Write-Host "[DOWNLOAD] Downloading official Python $pyLatest installer to temp..."
        Invoke-WebRequest -Uri $latestPyInfo.Url -OutFile $tmpInstaller -UseBasicParsing -UserAgent $ua -TimeoutSec 120
        Write-Host "[INSTALL] Installing/updating Python $pyLatest..."
        $proc = Start-Process -FilePath $tmpInstaller -ArgumentList '/quiet InstallAllUsers=0 PrependPath=1 Include_pip=1' -Wait -PassThru
        if ($proc.ExitCode -ne 0) { throw "Python installer exited with code $($proc.ExitCode)." }

        $pyExe = Find-PythonExe
        $newPyVer = Get-PyVersion $pyExe
        if (-not $newPyVer) { throw 'Python installation completed, but python.exe could not be verified.' }
        $pyInstalled = $newPyVer
        $pyResult = if ($curPyVer) { 'Updated' } else { 'Installed' }
        Write-Host "[SUCCESS] Python $newPyVer ready."
    }

    # Ensure pip is available and upgrade pip using the selected Python interpreter
    & $pyExe -m pip --version >$null 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host '[INFO] Bootstrapping pip via ensurepip...'
        & $pyExe -m ensurepip --upgrade
        if ($LASTEXITCODE -ne 0) { throw "ensurepip failed with exit code $LASTEXITCODE." }
    }

    Write-Host "[UPDATE] Upgrading pip using $pyExe..."
    & $pyExe -m pip install --upgrade pip
    if ($LASTEXITCODE -ne 0) { throw "pip upgrade failed with exit code $LASTEXITCODE." }

    # Pyrefly workflow
    $pypi = Invoke-RestMethod -Uri 'https://pypi.org/pypi/pyrefly/json' -Headers @{ 'User-Agent' = $ua } -TimeoutSec 20
    $pfLatest = $pypi.info.version

    $curPfVer = $null
    try {
        $pipShow = & $pyExe -m pip show pyrefly 2>$null
        if ($LASTEXITCODE -eq 0 -and ($pipShow -join "`n") -match 'Version:\s*([^\r\n]+)') {
            $curPfVer = $Matches[1].Trim()
        }
    } catch {}
    if ($curPfVer) { $pfPrev = $curPfVer }

    if ($curPfVer -and ($curPfVer -eq $pfLatest)) {
        $pfResult = 'Already up to date'
        $pfInstalled = $curPfVer
        Write-Host "[SKIPPED] Pyrefly $curPfVer is already up to date."
    } else {
        if ($curPfVer) {
            Write-Host "[UPDATE] Updating Pyrefly ($curPfVer -> $pfLatest) via $pyExe..."
            & $pyExe -m pip install --upgrade pyrefly
        } else {
            Write-Host "[INSTALL] Installing Pyrefly ($pfLatest) via $pyExe..."
            & $pyExe -m pip install pyrefly
        }
        if ($LASTEXITCODE -ne 0) { throw "pip install pyrefly failed with exit code $LASTEXITCODE." }

        $pipShowAfter = & $pyExe -m pip show pyrefly 2>$null
        if ($LASTEXITCODE -eq 0 -and ($pipShowAfter -join "`n") -match 'Version:\s*([^\r\n]+)') {
            $pfInstalled = $Matches[1].Trim()
        } else {
            throw 'Pyrefly installation could not be verified via pip show.'
        }
        $pfResult = if ($curPfVer) { 'Updated' } else { 'Installed' }
        Write-Host "[SUCCESS] Pyrefly $pfInstalled ready."
    }
} catch {
    Write-Host "[FAILED] $($_.Exception.Message)"
} finally {
    if ($tmpInstaller -and (Test-Path -LiteralPath $tmpInstaller)) {
        Remove-Item -LiteralPath $tmpInstaller -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ''
Write-Host '================================================'
Write-Host 'PYTHON & PYREFLY SUMMARY'
Write-Host '================================================'
Write-Host 'Python:'
Write-Host "- Previous version: $pyPrev"
Write-Host "- Latest available version: $pyLatest"
Write-Host "- Result: $pyResult"
Write-Host "- Installed version: $pyInstalled"
Write-Host ''
Write-Host 'Pyrefly:'
Write-Host "- Previous version: $pfPrev"
Write-Host "- Latest available version: $pfLatest"
Write-Host "- Result: $pfResult"
Write-Host "- Installed version: $pfInstalled"
Write-Host '================================================'

if ($pyResult -eq 'Failed' -or $pfResult -eq 'Failed') { exit 1 }
exit 0
