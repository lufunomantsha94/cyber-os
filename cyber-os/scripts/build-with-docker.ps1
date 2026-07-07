# Cyber-OS Docker Build Script
# Builds ISO using Debian container (no WSL2 Debian needed, no admin)

param(
    [string]$ProjectPath = "C:\Users\$env:USERNAME\Documents\kimi\workspace\cyber-os",
    [string]$BuildDrive = "D:"
)

$ErrorActionPreference = "Stop"

function Write-Header($msg) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  $msg" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
}

function Write-Info($msg) {
    Write-Host "[INFO] $msg" -ForegroundColor Cyan
}

function Write-Success($msg) {
    Write-Host "[OK] $msg" -ForegroundColor Green
}

function Write-Error($msg) {
    Write-Host "[ERROR] $msg" -ForegroundColor Red
}

Write-Header "Cyber-OS Docker Build"

# Check Docker
$dockerVersion = docker --version 2>$null
if (-not $dockerVersion) {
    Write-Error "Docker not found. Is Docker Desktop running?"
    exit 1
}
Write-Success "Docker found: $dockerVersion"

# Check project
if (-not (Test-Path $ProjectPath)) {
    Write-Error "Project not found at: $ProjectPath"
    exit 1
}

# Check D: drive space
$diskD = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$BuildDrive'"
$freeGB = [math]::Round($diskD.FreeSpace / 1GB, 2)
Write-Info "D: Drive: $freeGB GB free"
if ($freeGB -lt 25) {
    Write-Error "Need at least 25 GB free on D:"
    exit 1
}

# Create build directories on D:
$buildRoot = "$BuildDrive\CyberOS-Build"
$cacheDir = "$buildRoot\cache"
$outDir = "$buildRoot\out"

New-Item -ItemType Directory -Force -Path $buildRoot | Out-Null
New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

Write-Info "Build directories created on D:"

# Copy project to D: (Docker will mount from here)
$projectDest = "$buildRoot\cyber-os"
if (Test-Path $projectDest) {
    Remove-Item -Recurse -Force $projectDest
}
Write-Info "Copying project to D:..."
robocopy "$ProjectPath" "$projectDest" /E /MT:8 /R:3 /W:5 /XD .git | Out-Null
Write-Success "Project copied."

# Write Dockerfile for building
$dockerfile = @"
FROM debian:bookworm

# Install live-build and dependencies
RUN apt-get update && apt-get install -y \\
    live-build \\
    git \\
    curl \\
    wget \\
    cpio \\
    xorriso \\
    isolinux \\
    syslinux-efi \\
    grub-pc-bin \\
    grub-efi-amd64-bin \\
    mtools \\
    dosfstools \\
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /build

# Entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
"@

$dockerfile | Set-Content -Path "$buildRoot\Dockerfile" -Encoding ASCII

# Write entrypoint script
$entrypoint = @"
#!/bin/bash
set -e

echo "[*] Cyber-OS Docker Build Starting..."

# Copy project to workspace
cp -r /project /workspace/cyber-os
cd /workspace/cyber-os

# Make scripts executable
chmod +x scripts/build.sh
chmod +x build/config/hooks/normal/*.hook.chroot
chmod +x ai-layer/autorecon/autorecon.py
chmod +x ai-layer/assistant/terminal_assistant.py

# Set cache dir to use mounted volume
export LB_CACHE_DIR=/cache

# Build the ISO
echo "[*] Running live-build..."
./scripts/build.sh

# Copy output to mounted out directory
if ls out/*.iso >/dev/null 2>&1; then
    echo "[*] ISO built successfully!"
    cp out/*.iso /out/
    ls -lh /out/*.iso
else
    echo "[!] No ISO found in output directory"
    ls -la out/ 2>/dev/null || echo "Output directory is empty"
    exit 1
fi
"@

$entrypoint | Set-Content -Path "$buildRoot\entrypoint.sh" -Encoding ASCII -NoNewline

Write-Header "Building Docker image"

docker build -t cyber-os-builder "$buildRoot"

if ($LASTEXITCODE -ne 0) {
    Write-Error "Docker build failed"
    exit 1
}

Write-Success "Docker image built."

Write-Header "Building Cyber-OS ISO (this takes 30-90 minutes)"
Write-Info "Do NOT close this window."

$buildStart = Get-Date

# Run the container with mounts:
# - project source: read-only
# - cache: for build artifacts (speeds up rebuilds)
# - out: for final ISO output
docker run --rm `
    -v "$($projectDest):/project:ro" `
    -v "$($cacheDir):/cache" `
    -v "$($outDir):/out" `
    --privileged `
    cyber-os-builder

$buildExit = $LASTEXITCODE
$buildEnd = Get-Date
$buildDuration = $buildEnd - $buildStart

if ($buildExit -ne 0) {
    Write-Error "Build failed after $($buildDuration.ToString('hh\:mm\:ss'))"
    Write-Info "Check logs above for errors."
    exit 1
}

Write-Success "Build completed in $($buildDuration.ToString('hh\:mm\:ss'))!"

# Check for ISO
$isoFiles = Get-ChildItem "$outDir\*.iso" -ErrorAction SilentlyContinue
if ($isoFiles) {
    $latestIso = $isoFiles | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $isoDest = "$BuildDrive\$($latestIso.Name)"
    Copy-Item $latestIso.FullName $isoDest -Force
    $isoSizeGB = [math]::Round((Get-Item $isoDest).Length / 1GB, 2)
    Write-Success "ISO saved to: $isoDest ($isoSizeGB GB)"
} else {
    Write-Error "No ISO found in output directory"
    exit 1
}

Write-Header "Done!"
Write-Info "Your ISO is at: $BuildDrive\cyber-os-*.iso"
Write-Info ""
Write-Info "To clean up build files:"
Write-Info "  Remove-Item -Recurse -Force '$buildRoot'"
Write-Info "  docker rmi cyber-os-builder"
