# scripts/package_python.ps1
# Bundles engine/, server/, and pure-Python dependencies (websockets)
# for embedded execution on Android via serious_python on Windows.

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
$appDir = Join-Path $projectRoot "app"
$stageDir = Join-Path $appDir "build\python_app_stage"
$sitePackagesDir = Join-Path $appDir "build\site-packages"
$assetZip = Join-Path $appDir "assets\app.zip"

Write-Host "=== Impostor Embedded Python Packaging (Windows PowerShell) ==="
Write-Host "Project root: $projectRoot"
Write-Host "App directory: $appDir"
Write-Host "Python version: 3.12"

# 1. Clean and prepare staging directory
if (Test-Path $stageDir) {
    Remove-Item -Recurse -Force $stageDir
}
New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
New-Item -ItemType Directory -Force -Path $sitePackagesDir | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $appDir "assets") | Out-Null

# 2. Copy source modules into staging directory (excluding pycache and pyc)
Write-Host "Staging engine/ and server/..."
Copy-Item -Path (Join-Path $projectRoot "engine") -Destination $stageDir -Recurse -Force -Exclude "__pycache__", "*.pyc"
Copy-Item -Path (Join-Path $projectRoot "server") -Destination $stageDir -Recurse -Force -Exclude "__pycache__", "*.pyc"

# Clean any pycache subfolders that might have been copied recursively
Get-ChildItem -Path $stageDir -Filter "__pycache__" -Recurse -Directory | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Get-ChildItem -Path $stageDir -Filter "*.pyc" -Recurse -File | Remove-Item -Force -ErrorAction SilentlyContinue

# 3. Export environment variables required by serious_python CLI and Gradle build
$env:SERIOUS_PYTHON_VERSION = "3.12"
$env:SERIOUS_PYTHON_SITE_PACKAGES = $sitePackagesDir

# 4. Run serious_python package command
Write-Host "Packaging Python app with dart run serious_python:main package..."
Push-Location $appDir
try {
    & dart run serious_python:main package $stageDir `
        -p Android `
        --python-version 3.12 `
        -a assets/app.zip `
        -r "websockets==17.3"
} finally {
    Pop-Location
}

Write-Host "=== Packaging Complete ==="
Write-Host "Asset Zip: $assetZip"
Write-Host "Site packages directory: $sitePackagesDir"

