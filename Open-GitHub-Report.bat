@echo off
setlocal
set "ps=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "ps=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
set "mode="
if /i "%~1"=="--preview" set "mode=-Preview"
echo Preparing a GitHub draft. Nothing will be posted automatically.
"%ps%" -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0tools\Open-GitHubReport.ps1" %mode%
if errorlevel 1 (
    echo Extract the entire project first. If scripts are blocked, use the manual form in README.md.
    pause
    exit /b 1
)
exit /b 0
