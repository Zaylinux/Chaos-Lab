@echo off
REM Chaos Engineering Lab - Kubernetes Deployment Script (Windows)
REM Batch wrapper for the bash deployment script

setlocal

REM Find Git Bash
set "BASH_PATH="
if exist "C:\Program Files\Git\bin\bash.exe" (
    set "BASH_PATH=C:\Program Files\Git\bin\bash.exe"
) else if exist "C:\Program Files (x86)\Git\bin\bash.exe" (
    set "BASH_PATH=C:\Program Files (x86)\Git\bin\bash.exe"
) else if exist "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" (
    set "BASH_PATH=%LOCALAPPDATA%\Programs\Git\bin\bash.exe"
)

if not defined BASH_PATH (
    echo Error: Git Bash not found. Please install Git for Windows.
    echo Download from: https://git-scm.com/download/win
    exit /b 1
)

REM Run the bash script with all arguments
"%BASH_PATH%" "%~dp0deploy-kubernetes.sh" %*

exit /b %ERRORLEVEL%
