@echo off
:: Version: 1.0.3
setlocal EnableExtensions DisableDelayedExpansion

echo =========================================================
echo          SIBIXEL SCRIPTS - CLEAR FLUSH DNS CACHE
echo =========================================================
echo(
echo [STAGE 1 - DNS RESOLVER CACHE]
echo   [RUNNING] Flushing Windows DNS resolver cache...
echo(

ipconfig /flushdns
set "FLUSH_EXIT=%ERRORLEVEL%"

if %FLUSH_EXIT% neq 0 (
    echo(
    echo   [FAILED] Unable to flush DNS resolver cache ^(exit code: %FLUSH_EXIT%^).
    echo   [INFO] If restricted by policy, run Sibixel Scripts as Administrator.
    echo(
    echo =========================================================
    echo                     CLEANUP SUMMARY
    echo =========================================================
    echo   DNS Cache        : FAILED
    echo   Space Recovered  : 0 Bytes
    echo   Overall Status   : FAILED
    echo =========================================================
    exit /b %FLUSH_EXIT%
)

echo(
echo   [SUCCESS] Windows DNS resolver cache flushed.
echo(
echo =========================================================
echo                     CLEANUP SUMMARY
echo =========================================================
echo   DNS Cache        : SUCCESS
echo   Space Recovered  : 0 Bytes
echo   Overall Status   : SUCCESS
echo =========================================================
exit /b 0
