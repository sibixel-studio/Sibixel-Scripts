@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo        SIBIXEL SCRIPTS - EXPORT SYSTEM INFORMATION
echo =========================================================
echo.
echo [INFO] Please select a destination folder for the report...
echo.

set "SELF_BAT=%~f0"
set "TMP_PS1=%TEMP%\sibixel_sysinfo_%RANDOM%_%RANDOM%.ps1"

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
$dlg.Description = 'Select a destination folder to save the System Information report'
$dlg.ShowNewFolderButton = $true

if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK -or [string]::IsNullOrWhiteSpace($dlg.SelectedPath)) {
    Write-Host '[CANCELLED] Export cancelled by user.'
    exit 0
}

$destDir = $dlg.SelectedPath
$baseName = "System_Info_$($env:COMPUTERNAME)_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
$outPath = Join-Path $destDir $baseName
$n = 1
while (Test-Path -LiteralPath $outPath) {
    $outPath = Join-Path $destDir ("System_Info_$($env:COMPUTERNAME)_$(Get-Date -Format 'yyyyMMdd_HHmmss') ($n).txt")
    $n++
}

Write-Host '[INFO] Collecting system information...'

$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
$cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
$cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
$board = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
$bios = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
$sysDrive = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'" -ErrorAction SilentlyContinue
$adapters = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | ForEach-Object { "$($_.Name) ($($_.InterfaceDescription))" }
$ipv4 = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -ne '127.0.0.1' } | ForEach-Object { "$($_.InterfaceAlias): $($_.IPAddress)" }

$ramGb = if ($cs -and $cs.TotalPhysicalMemory) { [Math]::Round($cs.TotalPhysicalMemory / 1GB, 2) } else { 'Unavailable' }
$freeGb = if ($sysDrive -and $sysDrive.FreeSpace) { [Math]::Round($sysDrive.FreeSpace / 1GB, 2) } else { 'Unavailable' }
$totalGb = if ($sysDrive -and $sysDrive.Size) { [Math]::Round($sysDrive.Size / 1GB, 2) } else { 'Unavailable' }

$lines = @(
    '========================================================='
    '           SIBIXEL SCRIPTS - SYSTEM INFORMATION'
    '========================================================='
    "Generated          : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    "Computer Name      : $($env:COMPUTERNAME)"
    "Windows Edition    : $(if ($os) { $os.Caption } else { 'Unavailable' })"
    "Windows Version    : $(if ($os) { $os.Version } else { 'Unavailable' })"
    "Build Number       : $(if ($os) { $os.BuildNumber } else { 'Unavailable' })"
    "Architecture       : $env:PROCESSOR_ARCHITECTURE"
    "Processor          : $(if ($cpu) { $cpu.Name.Trim() } else { 'Unavailable' })"
    "Installed RAM      : $ramGb GB"
    "System Maker/Model : $(if ($cs) { "$($cs.Manufacturer) $($cs.Model)".Trim() } else { 'Unavailable' })"
    "Motherboard        : $(if ($board) { "$($board.Manufacturer) $($board.Product)".Trim() } else { 'Unavailable' })"
    "BIOS               : $(if ($bios) { "$($bios.Manufacturer) $($bios.SMBIOSBIOSVersion)".Trim() } else { 'Unavailable' })"
    "System Drive       : $($env:SystemDrive) ($freeGb GB free of $totalGb GB)"
    "Active Adapters    : $(if ($adapters) { $adapters -join '; ' } else { 'None' })"
    "IPv4 Addresses     : $(if ($ipv4) { $ipv4 -join '; ' } else { 'None' })"
    '========================================================='
)

try {
    [System.IO.File]::WriteAllLines($outPath, $lines, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host '[SUCCESS] System information report exported.'
    Write-Host "Saved To: $outPath"
    exit 0
} catch {
    Write-Host "[FAILED] Could not write report: $($_.Exception.Message)"
    exit 1
}
