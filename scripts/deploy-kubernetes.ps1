# Chaos Engineering Lab - Kubernetes Deployment Script (Windows)
# PowerShell wrapper for the bash deployment script

param(
    [Parameter(Position=0)]
    [string]$Command = "",
    
    [Parameter(Position=1)]
    [string]$ServiceName = ""
)

# Find Git Bash
$gitBashPaths = @(
    "C:\Program Files\Git\bin\bash.exe",
    "C:\Program Files (x86)\Git\bin\bash.exe",
    "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe"
)

$bashPath = $null
foreach ($path in $gitBashPaths) {
    if (Test-Path $path) {
        $bashPath = $path
        break
    }
}

if (-not $bashPath) {
    Write-Host "Error: Git Bash not found. Please install Git for Windows." -ForegroundColor Red
    Write-Host "Download from: https://git-scm.com/download/win" -ForegroundColor Yellow
    exit 1
}

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
$bashScript = Join-Path $scriptDir "deploy-kubernetes.sh"

# Convert Windows path to Unix-style path for Git Bash
$bashScriptUnix = $bashScript -replace '\\', '/' -replace '^([A-Z]):', '/$1'

# Run the bash script
if ($ServiceName) {
    & $bashPath $bashScriptUnix $Command $ServiceName
} elseif ($Command) {
    & $bashPath $bashScriptUnix $Command
} else {
    & $bashPath $bashScriptUnix
}

exit $LASTEXITCODE
