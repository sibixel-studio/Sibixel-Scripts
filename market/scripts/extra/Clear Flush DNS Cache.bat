@echo off
:: Version: 1.0.1
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo          SIBIXEL SCRIPTS - CLEAR FLUSH DNS CACHE
echo =========================================================
echo(
echo [INFO] Flushing Windows DNS resolver cache...
echo(

ipconfig /flushdns
set "FLUSH_EXIT=%ERRORLEVEL%"

if %FLUSH_EXIT% neq 0 (
    echo(
    echo [FAILED] Unable to flush the DNS resolver cache ^(exit code: %FLUSH_EXIT%^).
    echo If your system policy restricts DNS cache management, run Sibixel Scripts as Administrator and try again.
    exit /b %FLUSH_EXIT%
)

echo(
echo [SUCCESS] Windows DNS resolver cache was successfully flushed.
exit /b 0
