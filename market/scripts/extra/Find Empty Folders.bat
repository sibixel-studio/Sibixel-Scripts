@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo           SIBIXEL SCRIPTS - FIND EMPTY FOLDERS
echo =========================================================
echo.
echo [INFO] Please select a folder to scan (read-only)...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_emptyfolders_%RANDOM%_%RANDOM%.ps1"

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
$ErrorActionPreference = 'Continue'

Add-Type -AssemblyName System.Windows.Forms
$dlg = New-Object System.Windows.Forms.FolderBrowserDialog
$dlg.Description = 'Select a folder to scan for empty folders (no folders will be deleted)'
$dlg.ShowNewFolderButton = $false

if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK -or [string]::IsNullOrWhiteSpace($dlg.SelectedPath)) {
    Write-Host '[CANCELLED] Scan cancelled by user.'
    exit 0
}

$rootPath = $dlg.SelectedPath
Write-Host "[INFO] Scanning: $rootPath"
Write-Host ''

$totalScanned = 0
$emptyFolders = New-Object System.Collections.Generic.List[string]
$accessErrors = New-Object System.Collections.Generic.List[string]
$stack = New-Object System.Collections.Generic.Stack[string]
$stack.Push($rootPath)

while ($stack.Count -gt 0) {
    $cur = $stack.Pop()
    $totalScanned++
    try {
        $di = New-Object System.IO.DirectoryInfo($cur)
        if (($di.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            continue
        }
        $entries = $di.GetFileSystemInfos()
        if ($entries.Length -eq 0) {
            if ($cur -ne $rootPath) {
                $emptyFolders.Add($cur)
            }
        } else {
            foreach ($e in $entries) {
                if ($e -is [System.IO.DirectoryInfo]) {
                    if (($e.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
                        $stack.Push($e.FullName)
                    }
                }
            }
        }
    } catch {
        $accessErrors.Add("$cur ($($_.Exception.Message))")
    }
}

Write-Host '================================================'
Write-Host 'EMPTY FOLDERS SCAN SUMMARY'
Write-Host '================================================'
Write-Host "Scan Directory  : $rootPath"
Write-Host "Folders Scanned : $totalScanned"
Write-Host "Empty Folders   : $($emptyFolders.Count)"
Write-Host "Access Errors   : $($accessErrors.Count)"
Write-Host '================================================'

if ($emptyFolders.Count -eq 0) {
    Write-Host '[INFO] No empty folders were found.'
} else {
    Write-Host ''
    Write-Host 'Empty Folders Found:'
    foreach ($ef in $emptyFolders) {
        Write-Host "  $ef"
    }
}

if ($accessErrors.Count -gt 0) {
    Write-Host ''
    Write-Host 'Inaccessible Folders:'
    foreach ($ae in $accessErrors) {
        Write-Host "  $ae"
    }
}

exit 0
