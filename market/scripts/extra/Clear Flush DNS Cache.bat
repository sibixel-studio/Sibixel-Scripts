@echo off
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo          SIBIXEL SCRIPTS - CLEAR FLUSH DNS CACHE
echo =========================================================
echo.
echo [INFO] Flushing Windows DNS resolver cache...
echo.

ipconfig /flushdns
if %errorlevel% neq 0 (
    echo.
    echo [FAILED] Unable to flush the DNS resolver cache (exit code: %errorlevel%).
    echo If your system policy restricts DNS cache management, run Sibixel Scripts as Administrator and try again.
    exit /b %errorlevel%
)

echo.
echo [SUCCESS] Windows DNS resolver cache was successfully flushed.
exit /b 0
