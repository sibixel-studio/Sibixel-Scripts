@echo off
setlocal EnableExtensions DisableDelayedExpansion

set "DOWNLOAD_DIR=%USERPROFILE%\Downloads"
set "TMP_WORK=%TEMP%\sibixel_essential_dl_%RANDOM%_%RANDOM%"
set "UA=Sibixel-Scripts-Downloader/1.0.3"

set "TOTAL=6"
set "SUCCESS_COUNT=0"
set "FAILED_COUNT=0"

set "STATUS_1=SKIPPED"
set "STATUS_2=SKIPPED"
set "STATUS_3=SKIPPED"
set "STATUS_4=SKIPPED"
set "STATUS_5=SKIPPED"
set "STATUS_6=SKIPPED"

echo =========================================================
echo           SIBIXEL SCRIPTS - ESSENTIAL SOFTWARES
echo =========================================================
echo.
echo Download Location:
echo %DOWNLOAD_DIR%
echo.

:: Pre-flight: verify curl.exe is available
where curl.exe >nul 2>&1
if errorlevel 1 (
    echo [ERROR] curl.exe was not found on this system.
    echo Windows 10/11 includes curl.exe by default. Please ensure it is available in PATH.
    exit /b 1
)

:: Ensure Downloads directory exists
if not exist "%DOWNLOAD_DIR%" (
    mkdir "%DOWNLOAD_DIR%" >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] Unable to create Downloads folder: %DOWNLOAD_DIR%
        exit /b 1
    )
)

mkdir "%TMP_WORK%" >nul 2>&1

:: =========================================================
:: [1/6] Google Chrome
:: =========================================================
echo [1/6] Google Chrome
echo Downloading latest official Google Chrome installer...
call :download_chrome
if errorlevel 1 (
    echo [FAILED] Google Chrome
    set "STATUS_1=FAILED"
    set /a FAILED_COUNT+=1
) else (
    echo [SUCCESS] %CHROME_FINAL_NAME%
    set "STATUS_1=SUCCESS"
    set /a SUCCESS_COUNT+=1
)
echo.

:: =========================================================
:: [2/6] 7-Zip (x64)
:: =========================================================
echo [2/6] 7-Zip
echo Fetching latest release...
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA="
call :fetch_github_asset "https://api.github.com/repos/ip7z/7zip/releases/latest" "^7z.*-x64\.exe$" "7zip.json"
if errorlevel 1 (
    echo [FAILED] Unable to locate latest 7-Zip x64 installer.
    set "STATUS_2=FAILED"
    set /a FAILED_COUNT+=1
) else (
    echo Downloading 7-Zip x64 installer ^(%ASSET_NAME%^)...
    call :download_file "%ASSET_URL%" "7-Zip Installer x64.exe" "%ASSET_SHA%"
    if errorlevel 1 (
        echo [FAILED] 7-Zip Installer x64.exe
        set "STATUS_2=FAILED"
        set /a FAILED_COUNT+=1
    ) else (
        echo [SUCCESS] 7-Zip Installer x64.exe
        set "STATUS_2=SUCCESS"
        set /a SUCCESS_COUNT+=1
    )
)
echo.

:: =========================================================
:: [3/6] VLC Media Player (win64)
:: =========================================================
echo [3/6] VLC Media Player
echo Fetching latest installer...
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA=NONE"
call :fetch_vlc_asset
if errorlevel 1 (
    echo [FAILED] Unable to locate latest VLC win64 installer.
    set "STATUS_3=FAILED"
    set /a FAILED_COUNT+=1
) else (
    echo Downloading %ASSET_NAME%...
    call :download_file "%ASSET_URL%" "%ASSET_NAME%" "NONE"
    if errorlevel 1 (
        echo [FAILED] %ASSET_NAME%
        set "STATUS_3=FAILED"
        set /a FAILED_COUNT+=1
    ) else (
        echo [SUCCESS] %ASSET_NAME%
        set "STATUS_3=SUCCESS"
        set /a SUCCESS_COUNT+=1
    )
)
echo.

:: =========================================================
:: [4/6] Sibixel Scripts
:: =========================================================
echo [4/6] Sibixel Scripts
echo Fetching latest release...
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA="
call :fetch_github_asset "https://api.github.com/repos/sibixel-studio/Sibixel-Scripts/releases/latest" "^Sibixel[._ ]Scripts.*\.exe$" "sibixel.json"
if errorlevel 1 (
    echo [FAILED] Unable to locate latest Sibixel Scripts installer.
    set "STATUS_4=FAILED"
    set /a FAILED_COUNT+=1
) else (
    echo Downloading %ASSET_NAME%...
    call :download_file "%ASSET_URL%" "%ASSET_NAME%" "%ASSET_SHA%"
    if errorlevel 1 (
        echo [FAILED] %ASSET_NAME%
        set "STATUS_4=FAILED"
        set /a FAILED_COUNT+=1
    ) else (
        echo [SUCCESS] %ASSET_NAME%
        set "STATUS_4=SUCCESS"
        set /a SUCCESS_COUNT+=1
    )
)
echo.

:: =========================================================
:: [5/6] Mem Reduct
:: =========================================================
echo [5/6] Mem Reduct
echo Fetching latest release...
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA="
call :fetch_github_asset "https://api.github.com/repos/henrypp/memreduct/releases/latest" "^memreduct-.*-setup\.exe$" "memreduct.json"
if errorlevel 1 (
    echo [FAILED] Unable to locate latest Mem Reduct setup installer.
    set "STATUS_5=FAILED"
    set /a FAILED_COUNT+=1
) else (
    echo Downloading %ASSET_NAME%...
    call :download_file "%ASSET_URL%" "%ASSET_NAME%" "%ASSET_SHA%"
    if errorlevel 1 (
        echo [FAILED] %ASSET_NAME%
        set "STATUS_5=FAILED"
        set /a FAILED_COUNT+=1
    ) else (
        echo [SUCCESS] %ASSET_NAME%
        set "STATUS_5=SUCCESS"
        set /a SUCCESS_COUNT+=1
    )
)
echo.

:: =========================================================
:: [6/6] Optimizer
:: =========================================================
echo [6/6] Optimizer
echo Fetching latest release...
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA="
call :fetch_github_asset "https://api.github.com/repos/hellzerg/optimizer/releases/latest" "^(Optimizer\.exe|Optimizer-.*\.exe)$" "optimizer.json"
if errorlevel 1 (
    echo [FAILED] Unable to locate latest Optimizer installer.
    set "STATUS_6=FAILED"
    set /a FAILED_COUNT+=1
) else (
    echo Downloading %ASSET_NAME%...
    call :download_file "%ASSET_URL%" "%ASSET_NAME%" "%ASSET_SHA%"
    if errorlevel 1 (
        echo [FAILED] %ASSET_NAME%
        set "STATUS_6=FAILED"
        set /a FAILED_COUNT+=1
    ) else (
        echo [SUCCESS] %ASSET_NAME%
        set "STATUS_6=SUCCESS"
        set /a SUCCESS_COUNT+=1
    )
)
echo.

:: Clean up temporary metadata files
if exist "%TMP_WORK%" rmdir /s /q "%TMP_WORK%" >nul 2>&1

:: =========================================================
:: DOWNLOAD SUMMARY
:: =========================================================
echo =========================================================
echo                   DOWNLOAD SUMMARY
echo =========================================================
echo.
echo Google Chrome       %STATUS_1%
echo 7-Zip               %STATUS_2%
echo VLC Media Player    %STATUS_3%
echo Sibixel Scripts     %STATUS_4%
echo Mem Reduct          %STATUS_5%
echo Optimizer           %STATUS_6%
echo.
echo Total: %TOTAL%
echo Successful: %SUCCESS_COUNT%
echo Failed: %FAILED_COUNT%
echo.
echo Files saved to:
echo %DOWNLOAD_DIR%
echo.
echo =========================================================

if %FAILED_COUNT% gtr 0 (
    exit /b 1
)
exit /b 0

:: =========================================================
:: SUBROUTINE: fetch_github_asset
:: Args: %1=API URL, %2=Regex pattern, %3=temp JSON filename
:: Sets: ASSET_URL, ASSET_NAME, ASSET_SHA
:: =========================================================
:fetch_github_asset
set "GH_API=%~1"
set "GH_PATTERN=%~2"
set "GH_JSON=%TMP_WORK%\%~3"
set "GH_OUT=%TMP_WORK%\asset_info.txt"
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA=NONE"

curl.exe -fLsS -A "%UA%" "%GH_API%" -o "%GH_JSON%"
if errorlevel 1 exit /b 1

if exist "%GH_OUT%" del /f /q "%GH_OUT%" >nul 2>&1
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $r = Get-Content -Raw -LiteralPath '%GH_JSON%' | ConvertFrom-Json; $a = $r.assets | Where-Object { $_.name -match '%GH_PATTERN%' } | Select-Object -First 1; if (-not $a -or -not $a.browser_download_url) { exit 1 }; $sha = 'NONE'; if ($a.digest -and ($a.digest -match '^sha256:([0-9a-fA-F]{64})$')) { $sha = $Matches[1].ToLower() }; [System.IO.File]::WriteAllText('%GH_OUT%', ($a.browser_download_url + '|' + $a.name + '|' + $sha), (New-Object System.Text.UTF8Encoding($false))); exit 0 } catch { exit 1 }"
if errorlevel 1 exit /b 1
if not exist "%GH_OUT%" exit /b 1

for /f "usebackq tokens=1,2,3 delims=|" %%A in ("%GH_OUT%") do (
    set "ASSET_URL=%%A"
    set "ASSET_NAME=%%B"
    set "ASSET_SHA=%%C"
)
if not defined ASSET_URL exit /b 1
if not defined ASSET_NAME exit /b 1
exit /b 0

:: =========================================================
:: SUBROUTINE: fetch_vlc_asset
:: Sets: ASSET_URL, ASSET_NAME, ASSET_SHA
:: =========================================================
:fetch_vlc_asset
set "VLC_BASE=https://get.videolan.org/vlc/last/win64/"
set "VLC_HTML=%TMP_WORK%\vlc_index.html"
set "VLC_OUT=%TMP_WORK%\vlc_info.txt"
set "ASSET_URL="
set "ASSET_NAME="
set "ASSET_SHA=NONE"

curl.exe -fLsS -A "%UA%" "%VLC_BASE%" -o "%VLC_HTML%"
if errorlevel 1 exit /b 1

if exist "%VLC_OUT%" del /f /q "%VLC_OUT%" >nul 2>&1
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $h = Get-Content -Raw -LiteralPath '%VLC_HTML%'; $m = [regex]::Match($h, 'href=\"(vlc-[0-9][0-9.]*-win64\.exe)\"', 'IgnoreCase'); if (-not $m.Success) { exit 1 }; $fn = $m.Groups[1].Value; [System.IO.File]::WriteAllText('%VLC_OUT%', ('%VLC_BASE%' + $fn + '|' + $fn + '|NONE'), (New-Object System.Text.UTF8Encoding($false))); exit 0 } catch { exit 1 }"
if errorlevel 1 exit /b 1
if not exist "%VLC_OUT%" exit /b 1

for /f "usebackq tokens=1,2,3 delims=|" %%A in ("%VLC_OUT%") do (
    set "ASSET_URL=%%A"
    set "ASSET_NAME=%%B"
    set "ASSET_SHA=%%C"
)
if not defined ASSET_URL exit /b 1
if not defined ASSET_NAME exit /b 1
exit /b 0

:: =========================================================
:: SUBROUTINE: download_file
:: Args: %1=URL, %2=Final filename, %3=Expected SHA-256 or NONE
:: =========================================================
:download_file
set "DL_URL=%~1"
set "DL_NAME=%~2"
set "DL_SHA=%~3"
set "DL_FINAL=%DOWNLOAD_DIR%\%DL_NAME%"
set "DL_PART=%DL_FINAL%.part"

if exist "%DL_PART%" del /f /q "%DL_PART%" >nul 2>&1

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $req=[System.Net.HttpWebRequest]::Create('%DL_URL%'); $req.UserAgent='%UA%'; $req.AllowAutoRedirect=$true; $req.Timeout=30000; $resp=$req.GetResponse(); $tot=$resp.ContentLength; $in=$resp.GetResponseStream(); $out=[System.IO.File]::Create('%DL_PART%'); $buf=New-Object byte[] 262144; $dl=[long]0; $last=-1; $sw=[System.Diagnostics.Stopwatch]::StartNew(); $tick=[long]0; $pctCh=[char]37; try { while (($r=$in.Read($buf,0,$buf.Length)) -gt 0) { $out.Write($buf,0,$r); $dl+=$r; if ($tot -gt 0) { $p=[int][Math]::Floor(($dl*100.0)/$tot); if ($p -gt 100){$p=100}; if (($p -ge $last+20) -or ($p -eq 100 -and $last -lt 100)) { $last=$p; $f=[int][Math]::Round(($p/100.0)*24); $b=('━'*$f)+('─'*(24-$f)); Write-Host ('[PROGRESS] '+$b+'  '+$p+$pctCh+'  ('+[Math]::Round($dl/1MB,1)+' MB / '+[Math]::Round($tot/1MB,1)+' MB)') } } elseif ($sw.ElapsedMilliseconds - $tick -ge 2000) { $tick=$sw.ElapsedMilliseconds; Write-Host ('[PROGRESS] Downloading... '+[Math]::Round($dl/1MB,1)+' MB') } } } finally { $out.Dispose(); $in.Dispose(); $resp.Dispose() }"
if errorlevel 1 (
    if exist "%DL_PART%" del /f /q "%DL_PART%" >nul 2>&1
    exit /b 1
)

:: Validate non-empty file, Windows MZ executable header, and optional SHA-256 digest
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $p = '%DL_PART%'; $fi = Get-Item -LiteralPath $p; if ($fi.Length -le 0) { Write-Host '[ERROR] Downloaded file is empty.'; exit 1 }; $fs = [System.IO.File]::OpenRead($p); try { $b1 = $fs.ReadByte(); $b2 = $fs.ReadByte() } finally { $fs.Dispose() }; if ($b1 -ne 0x4D -or $b2 -ne 0x5A) { Write-Host '[ERROR] Downloaded file is not a valid Windows executable.'; exit 1 }; $exp = '%DL_SHA%'; if ($exp -and $exp -ne 'NONE') { $act = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower(); if ($act -ne $exp.ToLower()) { Write-Host '[ERROR] SHA-256 checksum mismatch.'; exit 1 }; Write-Host ('[VERIFIED] SHA-256: ' + $act) }; exit 0 } catch { exit 1 }"
if errorlevel 1 (
    if exist "%DL_PART%" del /f /q "%DL_PART%" >nul 2>&1
    exit /b 1
)

move /y "%DL_PART%" "%DL_FINAL%" >nul
if errorlevel 1 (
    echo [ERROR] Could not finalize downloaded file: %DL_FINAL%
    if exist "%DL_PART%" del /f /q "%DL_PART%" >nul 2>&1
    exit /b 1
)

:: Final destination verification (prevent false-success reporting)
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; if (-not (Test-Path -LiteralPath '%DL_FINAL%')) { Write-Host '[ERROR] Final file missing after move.'; exit 1 }; if ((Get-Item -LiteralPath '%DL_FINAL%').Length -le 0) { Write-Host '[ERROR] Final file is empty.'; exit 1 }; exit 0"
if errorlevel 1 exit /b 1

exit /b 0

:: =========================================================
:: SUBROUTINE: download_chrome
:: =========================================================
:download_chrome
set "CHROME_URL=https://dl.google.com/chrome/install/latest/chrome_installer.exe"
set "CHROME_OUT_INFO=%TMP_WORK%\chrome_path.txt"
set "CHROME_FINAL="
set "CHROME_FINAL_NAME=chrome_installer.exe"

if exist "%CHROME_OUT_INFO%" del /f /q "%CHROME_OUT_INFO%" >nul 2>&1
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $dir='%DOWNLOAD_DIR%'; $name='chrome_installer.exe'; $p=Join-Path $dir $name; $n=1; while (Test-Path -LiteralPath $p) { $p=Join-Path $dir ('chrome_installer ('+$n+').exe'); $n++ }; [System.IO.File]::WriteAllText('%CHROME_OUT_INFO%', ($p+'|'+[System.IO.Path]::GetFileName($p)), (New-Object System.Text.UTF8Encoding($false)))"
if errorlevel 1 exit /b 1
if not exist "%CHROME_OUT_INFO%" exit /b 1

for /f "usebackq tokens=1,2 delims=|" %%A in ("%CHROME_OUT_INFO%") do (
    set "CHROME_FINAL=%%A"
    set "CHROME_FINAL_NAME=%%B"
)
if not defined CHROME_FINAL exit /b 1

set "CHROME_PART=%CHROME_FINAL%.part"
if exist "%CHROME_PART%" del /f /q "%CHROME_PART%" >nul 2>&1

curl.exe -L --fail --no-progress-meter --show-error -A "%UA%" -o "%CHROME_PART%" "%CHROME_URL%"
if errorlevel 1 (
    if exist "%CHROME_PART%" del /f /q "%CHROME_PART%" >nul 2>&1
    exit /b 1
)

powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $p='%CHROME_PART%'; $fi=Get-Item -LiteralPath $p; if ($fi.Length -le 0) { Write-Host '[ERROR] Downloaded Chrome installer is empty.'; exit 1 }; $fs=[System.IO.File]::OpenRead($p); try { $b1=$fs.ReadByte(); $b2=$fs.ReadByte() } finally { $fs.Dispose() }; if ($b1 -ne 0x4D -or $b2 -ne 0x5A) { Write-Host '[ERROR] Downloaded Chrome file is not a valid Windows executable.'; exit 1 }; $sig=Get-AuthenticodeSignature -LiteralPath $p -ErrorAction SilentlyContinue; if ($sig -and $sig.Status -eq 'HashMismatch') { Write-Host '[ERROR] Chrome signature HashMismatch.'; exit 1 }; if ($sig -and $sig.SignerCertificate) { Write-Host ('[VERIFIED] Signature: '+$sig.Status+' | '+$sig.SignerCertificate.Subject) }; exit 0 } catch { exit 1 }"
if errorlevel 1 (
    if exist "%CHROME_PART%" del /f /q "%CHROME_PART%" >nul 2>&1
    exit /b 1
)

move /y "%CHROME_PART%" "%CHROME_FINAL%" >nul
if errorlevel 1 (
    if exist "%CHROME_PART%" del /f /q "%CHROME_PART%" >nul 2>&1
    exit /b 1
)

powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $fi=Get-Item -LiteralPath '%CHROME_FINAL%'; if ($fi.Length -le 0) { exit 1 }; Write-Host ('[INFO] Saved: '+$fi.Name+' ('+[Math]::Round($fi.Length/1MB,1)+' MB)')"
if errorlevel 1 exit /b 1
exit /b 0
