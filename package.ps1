# Dealr Addon Packaging Script
# Creates a CurseForge-ready ZIP file

# Get version from TOC file
$tocContent = Get-Content "Dealr.toc"
$version = ($tocContent | Select-String "## Version: (.+)").Matches.Groups[1].Value
if (-not $version) {
    $version = "1.0.0"
}

Write-Host "Packaging Dealr v$version for CurseForge..." -ForegroundColor Cyan

# Define output directory and filename
$outputDir = "V:\Projects\games\Dealr"
$outputZip = "$outputDir\Dealr-$version.zip"

# Ensure output directory exists
if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
    Write-Host "Created output directory: $outputDir" -ForegroundColor Yellow
}

# Create temporary directory
$tempDir = ".\temp_package"
$addonDir = "$tempDir\Dealr"

# Clean up any existing temp directory
if (Test-Path $tempDir) {
    Remove-Item $tempDir -Recurse -Force
}

# Create directory structure
New-Item -ItemType Directory -Path $addonDir -Force | Out-Null

# Files to include in the package
$files = @(
    "Dealr.toc",
    "Core.lua",
    "UI.lua",
    "FloatingWhitelist.lua",
    "logo.tga",
    "README.md",
    "CHANGELOG.md"
)

# Copy files to temporary directory
Write-Host "Copying files..." -ForegroundColor Yellow
foreach ($file in $files) {
    if (Test-Path $file) {
        Copy-Item $file -Destination $addonDir
        Write-Host "  ✓ $file" -ForegroundColor Green
    } else {
        Write-Host "  ✗ $file (not found)" -ForegroundColor Red
    }
}

# Create ZIP file
Write-Host "`nCreating ZIP archive..." -ForegroundColor Yellow
if (Test-Path $outputZip) {
    Remove-Item $outputZip -Force
}

# Use .NET compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($tempDir, $outputZip)

# Clean up temporary directory
Remove-Item $tempDir -Recurse -Force

# Display results
if (Test-Path $outputZip) {
    $zipSize = (Get-Item $outputZip).Length
    $zipSizeKB = [math]::Round($zipSize / 1KB, 2)
    Write-Host "`n✓ Package created successfully!" -ForegroundColor Green
    Write-Host "  File: $outputZip" -ForegroundColor Cyan
    Write-Host "  Size: $zipSizeKB KB" -ForegroundColor Cyan
    Write-Host "`nReady to upload to CurseForge!" -ForegroundColor Green
} else {
    Write-Host "`n✗ Failed to create package!" -ForegroundColor Red
    exit 1
}
