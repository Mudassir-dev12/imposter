# scripts/run_phone.ps1
# Runs Impostor on the connected Android phone with required SeriousPython env vars on Windows.

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
$appDir = Join-Path $projectRoot "app"
$sitePackagesDir = Join-Path $appDir "build\site-packages"

$env:SERIOUS_PYTHON_VERSION = "3.12"
$env:SERIOUS_PYTHON_SITE_PACKAGES = $sitePackagesDir

# Ensure site packages exist; if not, run packaging script
if (-not (Test-Path $sitePackagesDir)) {
    Write-Host "Site packages directory not found. Running packaging script first..."
    & (Join-Path $scriptDir "package_python.ps1")
}

Push-Location $appDir
try {
    Write-Host "Launching Flutter app on connected device with SERIOUS_PYTHON_VERSION=3.12..."
    flutter run @args
} finally {
    Pop-Location
}

