@echo off
setlocal DisableDelayedExpansion
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if "%~1"=="" (
  "%PS%" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Patch.ps1" -Mode Restore
) else (
  "%PS%" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Patch.ps1" -Mode Restore -GamePath "%~1"
)
set "rc=%errorlevel%"
pause
exit /b %rc%
