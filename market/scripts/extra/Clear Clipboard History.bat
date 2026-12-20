@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo         SIBIXEL SCRIPTS - CLEAR CLIPBOARD HISTORY
echo =========================================================
echo.
echo [INFO] Clearing Windows clipboard...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_clipboard_%RANDOM%_%RANDOM%.ps1"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$lines = Get-Content -LiteralPath $env:SELF_BAT -Encoding UTF8; $idx = [Array]::IndexOf($lines, ':: === PS_SCRIPT_START ==='); if ($idx -lt 0) { Write-Host '[FAILED] Embedded script marker not found.'; exit 1 }; $body = $lines[($idx + 1)..($lines.Length - 1)]; [System.IO.File]::WriteAllLines($env:TMP_PS1, $body, (New-Object System.Text.UTF8Encoding($false)))"
if errorlevel 1 (
    echo [FAILED] Could not initialize embedded PowerShell script. Exit code: %errorlevel%
    exit /b 1
)

powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%TMP_PS1%"
set "PS_EXIT=%ERRORLEVEL%"

if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
exit /b %PS_EXIT%

:: === PS_SCRIPT_START ===
$ErrorActionPreference = 'Stop'

$currentCleared = $false
$historyCleared = $false

try {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.Clipboard]::Clear()
    $currentCleared = $true
    Write-Host '[SUCCESS] Current clipboard content cleared.'
} catch {
    Write-Host "[FAILED] Could not clear current clipboard: $($_.Exception.Message)"
    exit 1
}

try {
    $null = [Windows.ApplicationModel.DataTransfer.Clipboard, Windows, ContentType=WindowsRuntime]
    $res = [Windows.ApplicationModel.DataTransfer.Clipboard]::ClearHistory()
    if ($res) {
        $historyCleared = $true
        Write-Host '[SUCCESS] Windows clipboard history (Win + V) cleared.'
    } else {
        Write-Host '[INFO] Windows clipboard history API returned false (history may be disabled or empty).'
    }
} catch {
    Write-Host '[INFO] Windows clipboard history (Win + V) could not be cleared automatically on this system.'
    Write-Host '[MANUAL] To clear Win + V history manually, open Windows Settings -> System -> Clipboard (ms-settings:clipboard) and select "Clear".'
}

Write-Host ''
Write-Host '================================================'
Write-Host 'CLIPBOARD SUMMARY'
Write-Host '================================================'
Write-Host "Current Clipboard : $(if ($currentCleared) { 'CLEARED' } else { 'FAILED' })"
Write-Host "Clipboard History : $(if ($historyCleared) { 'CLEARED' } else { 'MANUAL ACTION MAY BE REQUIRED' })"
Write-Host '================================================'
exit 0
