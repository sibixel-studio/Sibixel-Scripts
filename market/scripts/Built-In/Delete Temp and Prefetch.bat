@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - SYSTEM CLEANER
:: Delete Temp and Prefetch (v1.0.1)
:: ============================================================================

title Sibixel Scripts - Delete Temp and Prefetch

cd /d "%~dp0"
set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

:: Check for Administrator Privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    cls
    echo.
    echo ===============================================
    echo        SIBIXEL SCRIPTS
    echo     Delete Temp and Prefetch
    echo ===============================================
    echo.
    echo Administrator privileges are required. Requesting elevation...
    echo.
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs" 2>nul
    if errorlevel 1 (
        echo.
        echo Administrative elevation was cancelled or failed.
        echo Exiting...
        echo.
        echo Press any key to exit...
        pause >nul
    )
    exit /b 0
)

cls
call :RUN_PS_WORKER
echo.
echo Press any key to exit...
pause >nul
exit /b %PS_ERR%

:RUN_PS_WORKER
set "TEMP_PS1=%TEMP%\Sibixel_Worker_%RANDOM%_%RANDOM%.ps1"
if exist "%TEMP_PS1%" del /f /q "%TEMP_PS1%" >nul 2>&1

(
    for /f "tokens=1,* delims=:" %%A in ('findstr /b ":::PS::" "%~f0"') do (
        echo(%%B
    )
) > "%TEMP_PS1%"

if not exist "%TEMP_PS1%" (
    echo [FAILED] Failed to extract worker script.
    set "PS_ERR=1"
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TEMP_PS1%" -ScriptDir "%SCRIPT_DIR%"
set "PS_ERR=%errorlevel%"

if exist "%TEMP_PS1%" del /f /q "%TEMP_PS1%" >nul 2>&1
exit /b %PS_ERR%

:: ============================================================================
:: EMBEDDED POWERSHELL WORKER SCRIPT
:: ============================================================================
:::PS::param(
:::PS::    [string]$ScriptDir = ''
:::PS::)
:::PS::
:::PS::function Format-Size {
:::PS::    param([long]$Bytes)
:::PS::    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
:::PS::    elseif ($Bytes -ge 1MB) { return ('{0:N2} MB' -f ($Bytes / 1MB)) }
:::PS::    elseif ($Bytes -ge 1KB) { return ('{0:N2} KB' -f ($Bytes / 1KB)) }
:::PS::    else { return "$Bytes Bytes" }
:::PS::}
:::PS::
:::PS::function Clean-ApprovedFolder {
:::PS::    param(
:::PS::        [string]$StageTitle,
:::PS::        [string]$RawPath,
:::PS::        [string]$ExpectedSuffix
:::PS::    )
:::PS::
:::PS::    Write-Host "[$StageTitle]" -ForegroundColor Cyan
:::PS::    if ([string]::IsNullOrWhiteSpace($RawPath) -or -not (Test-Path -LiteralPath $RawPath -ErrorAction SilentlyContinue)) {
:::PS::        Write-Host "  [SKIPPED] Directory not found: $RawPath" -ForegroundColor Yellow
:::PS::        Write-Host ''
:::PS::        return @{ Status = 'SKIPPED'; Files = 0; Dirs = 0; Skipped = 0; Failed = 0; Bytes = [long]0 }
:::PS::    }
:::PS::
:::PS::    $resolved = [System.IO.Path]::GetFullPath($RawPath)
:::PS::    if (-not $resolved.TrimEnd('\').ToLower().EndsWith($ExpectedSuffix.ToLower())) {
:::PS::        Write-Host "  [FAILED] Path safety check failed: $resolved" -ForegroundColor Red
:::PS::        Write-Host ''
:::PS::        return @{ Status = 'FAILED'; Files = 0; Dirs = 0; Skipped = 0; Failed = 1; Bytes = [long]0 }
:::PS::    }
:::PS::
:::PS::    Write-Host "  [RUNNING] Cleaning contents of $resolved..." -ForegroundColor White
:::PS::    $delFiles = 0
:::PS::    $delDirs = 0
:::PS::    $skipped = 0
:::PS::    $failed = 0
:::PS::    $recovered = [long]0
:::PS::
:::PS::    $items = @(Get-ChildItem -LiteralPath $resolved -Force -ErrorAction SilentlyContinue)
:::PS::    foreach ($item in $items) {
:::PS::        if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
:::PS::            $skipped++
:::PS::            continue
:::PS::        }
:::PS::        if ($item.PSIsContainer) {
:::PS::            $dirSize = [long]0
:::PS::            $subFiles = @(Get-ChildItem -LiteralPath $item.FullName -Recurse -File -Force -ErrorAction SilentlyContinue)
:::PS::            foreach ($sf in $subFiles) { $dirSize += $sf.Length }
:::PS::            try {
:::PS::                Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
:::PS::                $delDirs++
:::PS::                $delFiles += $subFiles.Count
:::PS::                $recovered += $dirSize
:::PS::            } catch [System.UnauthorizedAccessException], [System.IO.IOException] {
:::PS::                $skipped++
:::PS::            } catch {
:::PS::                $failed++
:::PS::            }
:::PS::        } else {
:::PS::            $fSize = [long]$item.Length
:::PS::            try {
:::PS::                Remove-Item -LiteralPath $item.FullName -Force -ErrorAction Stop
:::PS::                $delFiles++
:::PS::                $recovered += $fSize
:::PS::            } catch [System.UnauthorizedAccessException], [System.IO.IOException] {
:::PS::                $skipped++
:::PS::            } catch {
:::PS::                $failed++
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    $st = if ($failed -gt 0 -and $delFiles -eq 0 -and $delDirs -eq 0) { 'FAILED' } elseif ($skipped -gt 0 -or $failed -gt 0) { 'PARTIAL' } else { 'SUCCESS' }
:::PS::    $color = if ($st -eq 'SUCCESS') { 'Green' } elseif ($st -eq 'PARTIAL') { 'Yellow' } else { 'Red' }
:::PS::    Write-Host ("  [$st] Deleted: $delFiles files, $delDirs folders | Skipped: $skipped | Failed: $failed | Recovered: " + (Format-Size $recovered)) -ForegroundColor $color
:::PS::    Write-Host ''
:::PS::    return @{ Status = $st; Files = $delFiles; Dirs = $delDirs; Skipped = $skipped; Failed = $failed; Bytes = $recovered }
:::PS::}
:::PS::
:::PS::try {
:::PS::    Write-Host '===============================================' -ForegroundColor White
:::PS::    Write-Host '   SIBIXEL SCRIPTS - DELETE TEMP & PREFETCH' -ForegroundColor White
:::PS::    Write-Host '===============================================' -ForegroundColor White
:::PS::    Write-Host ''
:::PS::
:::PS::    $r1 = Clean-ApprovedFolder -StageTitle 'STAGE 1 - WINDOWS TEMP' -RawPath (Join-Path $env:SystemRoot 'Temp') -ExpectedSuffix '\temp'
:::PS::    $r2 = Clean-ApprovedFolder -StageTitle 'STAGE 2 - USER TEMP' -RawPath (Join-Path $env:LOCALAPPDATA 'Temp') -ExpectedSuffix '\temp'
:::PS::    $r3 = Clean-ApprovedFolder -StageTitle 'STAGE 3 - WINDOWS PREFETCH' -RawPath (Join-Path $env:SystemRoot 'Prefetch') -ExpectedSuffix '\prefetch'
:::PS::
:::PS::    Write-Host '[STAGE 4 - DNS CACHE]' -ForegroundColor Cyan
:::PS::    Write-Host '  [RUNNING] Flushing Windows DNS resolver cache...' -ForegroundColor White
:::PS::    $dnsOut = & ipconfig.exe /flushdns 2>&1
:::PS::    $dnsStatus = if ($LASTEXITCODE -eq 0) { 'SUCCESS' } else { 'FAILED' }
:::PS::    if ($dnsStatus -eq 'SUCCESS') {
:::PS::        Write-Host '  [SUCCESS] DNS resolver cache flushed.' -ForegroundColor Green
:::PS::    } else {
:::PS::        Write-Host "  [FAILED] DNS flush failed (exit code: $LASTEXITCODE)." -ForegroundColor Red
:::PS::    }
:::PS::    Write-Host ''
:::PS::
:::PS::    $totFiles = $r1.Files + $r2.Files + $r3.Files
:::PS::    $totDirs = $r1.Dirs + $r2.Dirs + $r3.Dirs
:::PS::    $totSkipped = $r1.Skipped + $r2.Skipped + $r3.Skipped
:::PS::    $totFailed = $r1.Failed + $r2.Failed + $r3.Failed
:::PS::    $totBytes = $r1.Bytes + $r2.Bytes + $r3.Bytes
:::PS::
:::PS::    $overall = 'SUCCESS'
:::PS::    if ($r1.Status -eq 'FAILED' -and $r2.Status -eq 'FAILED' -and $r3.Status -eq 'FAILED') {
:::PS::        $overall = 'FAILED'
:::PS::    } elseif ($totSkipped -gt 0 -or $totFailed -gt 0 -or $dnsStatus -eq 'FAILED') {
:::PS::        $overall = 'PARTIAL SUCCESS'
:::PS::    }
:::PS::
:::PS::    Write-Host '===============================================' -ForegroundColor White
:::PS::    Write-Host '                CLEANUP SUMMARY' -ForegroundColor White
:::PS::    Write-Host '===============================================' -ForegroundColor White
:::PS::    Write-Host "  Windows Temp     : $($r1.Status)"
:::PS::    Write-Host "  User Temp        : $($r2.Status)"
:::PS::    Write-Host "  Prefetch         : $($r3.Status)"
:::PS::    Write-Host "  DNS Cache        : $dnsStatus"
:::PS::    Write-Host "  Files Deleted    : $totFiles"
:::PS::    Write-Host "  Folders Deleted  : $totDirs"
:::PS::    Write-Host "  Skipped Items    : $totSkipped"
:::PS::    Write-Host "  Failed Items     : $totFailed"
:::PS::    Write-Host ("  Space Recovered  : " + (Format-Size $totBytes)) -ForegroundColor Green
:::PS::    Write-Host "  Overall Result   : $overall" -ForegroundColor $(if ($overall -eq 'SUCCESS') { 'Green' } elseif ($overall -eq 'PARTIAL SUCCESS') { 'Yellow' } else { 'Red' })
:::PS::    Write-Host '===============================================' -ForegroundColor White
:::PS::    if ($overall -eq 'FAILED') { exit 1 }
:::PS::    exit 0
:::PS::} catch {
:::PS::    Write-Host "[FAILED] Unexpected error: $($_.Exception.Message)" -ForegroundColor Red
:::PS::    exit 1
:::PS::}
