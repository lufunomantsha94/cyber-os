# Cyber-OS Windows Build Automation Script
# Run this in PowerShell as Administrator

param(
    [string]$ProjectPath = "C:\Users\$env:USERNAME\Documents\kimi\workspace\cyber-os",
    [string]$OutputPath = "$env:USERPROFILE\Desktop\cyber-os-iso"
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

function Write-Warning($msg) {
    Write-Host "[WARN] $msg" -ForegroundColor Yellow
}

function Write-Error($msg) {
    Write-Host "[ERROR] $msg" -ForegroundColor Red
}

# --- CHECK ADMIN ---
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error "This script must be run as Administrator. Right-click PowerShell → Run as Administrator."
    exit 1
}

# --- CHECK PROJECT EXISTS ---
if (-not (Test-Path $ProjectPath)) {
    Write-Error "Cyber-OS project not found at: $ProjectPath"
    Write-Info "Make sure the project was created at the correct path."
    exit 1
}

Write-Header "Cyber-OS ISO Build Automation"
Write-Info "Project: $ProjectPath"
Write-Info "Output:  $OutputPath"

# --- STEP 1: CHECK WSL2 ---
Write-Header "Step 1: Checking WSL2"

$wslList = wsl --list --verbose 2>$null
$hasDebian = $wslList | Select-String -Pattern "Debian"

if ($hasDebian) {
    Write-Success "Debian WSL2 distro found."
} else {
    Write-Warning "Debian WSL2 not found. Installing now..."
    Write-Info "This will take a few minutes. Debian will be installed in WSL2."
    
    # Install WSL2 if not present
    $wslInstalled = Get-Command wsl -ErrorAction SilentlyContinue
    if (-not $wslInstalled) {
        Write-Info "Installing WSL2..."
        wsl --install --no-distribution
        Write-Error "WSL2 was just installed. You MUST RESTART YOUR PC now. Then run this script again."
        exit 1
    }
    
    # Install Debian
    Write-Info "Installing Debian in WSL2..."
    wsl --install -d Debian
    Write-Error "Debian WSL2 was installed. Please set up your username/password when prompted, then run this script again."
    exit 1
}

# --- STEP 2: SETUP DEBIAN ENVIRONMENT ---
Write-Header "Step 2: Setting up Debian build environment"

Write-Info "Updating Debian packages and installing live-build..."

$setupScript = @"
set -e
echo "[*] Updating package lists..."
apt-get update

echo "[*] Installing build dependencies..."
apt-get install -y live-build git curl wget

echo "[*] Build environment ready!"
"@

$setupScript | wsl -d Debian -e bash -c "bash -s"

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to setup Debian environment. Check WSL2 Debian is running properly."
    exit 1
}

Write-Success "Debian build environment ready."

# --- STEP 3: COPY PROJECT TO WSL2 ---
Write-Header "Step 3: Copying Cyber-OS to Debian WSL2"

$wslHome = wsl -d Debian -e bash -c "echo ~"
$wslDest = "$wslHome/cyber-os-build"

Write-Info "Copying project to WSL2: $wslDest"

wsl -d Debian -e bash -c "rm -rf $wslDest && mkdir -p $wslDest"

# Use robocopy for reliable transfer
$wslDestWin = "\\wsl$\Debian$wslDest".Replace("/", "\")
if (-not (Test-Path $wslDestWin)) {
    # Fallback: copy via WSL mount
    wsl -d Debian -e bash -c "cp -r /mnt/c/Users/$env:USERNAME/Documents/kimi/workspace/cyber-os $wslDest"
} else {
    robocopy "$ProjectPath" "$wslDestWin" /E /MT:8 /R:3 /W:5
}

Write-Success "Project copied to WSL2."

# --- STEP 4: MAKE SCRIPTS EXECUTABLE ---
Write-Header "Step 4: Preparing build"

wsl -d Debian -e bash -c "cd $wslDest && chmod +x scripts/build.sh scripts/install.sh ai-layer/autorecon/autorecon.py ai-layer/assistant/terminal_assistant.py build/config/hooks/normal/0010-cyber-os-config.hook.chroot"

Write-Success "Build scripts ready."

# --- STEP 5: BUILD ISO ---
Write-Header "Step 5: Building Cyber-OS ISO"
Write-Info "This will take 30-90 minutes depending on your internet and CPU."
Write-Info "Do NOT close this window."
Write-Info ""

$buildStart = Get-Date

wsl -d Debian -e bash -c "cd $wslDest && sudo ./scripts/build.sh"

$buildExit = $LASTEXITCODE
$buildEnd = Get-Date
$buildDuration = $buildEnd - $buildStart

if ($buildExit -ne 0) {
    Write-Error "ISO build failed after $($buildDuration.ToString('hh\:mm\:ss')). Check error messages above."
    Write-Info "Try running manually in WSL2: cd $wslDest && sudo ./scripts/build.sh"
    exit 1
}

Write-Success "ISO build completed in $($buildDuration.ToString('hh\:mm\:ss'))!"

# --- STEP 6: COPY ISO BACK TO WINDOWS ---
Write-Header "Step 6: Copying ISO to Windows"

New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null

$isoFiles = wsl -d Debian -e bash -c "ls $wslDest/out/*.iso 2>/dev/null"
if ($isoFiles) {
    $isoFile = $isoFiles.Trim().Split("`n")[0]
    $isoName = Split-Path $isoFile -Leaf
    Write-Info "Found ISO: $isoName"
    
    # Copy from WSL2 to Windows
    $isoSource = "\\wsl$\Debian$isoFile".Replace("/", "\")
    if (Test-Path $isoSource) {
        Copy-Item $isoSource "$OutputPath\$isoName" -Force
        Write-Success "ISO copied to: $OutputPath\$isoName"
    } else {
        # Fallback via WSL mount
        wsl -d Debian -e bash -c "cp $isoFile /mnt/c/Users/$env:USERNAME/Desktop/cyber-os-iso/$isoName"
        Write-Success "ISO copied to: $OutputPath\$isoName"
    }
    
    $isoSize = (Get-Item "$OutputPath\$isoName").Length / 1GB
    Write-Info "ISO Size: $([math]::Round($isoSize, 2)) GB"
} else {
    Write-Warning "No ISO found in build output. Check $wslDest/out/"
}

# --- DONE ---
Write-Header "Build Complete!"
Write-Info "Your Cyber-OS ISO is at: $OutputPath"
Write-Info ""
Write-Info "Next steps:"
Write-Info "  1. Flash to USB with Rufus (rufus.ie)"
Write-Info "  2. Or test in VirtualBox/VMware"
Write-Info "  3. Boot and test the live environment"
Write-Info ""
Write-Info "To clean up WSL2 build files:"
Write-Info "  wsl -d Debian -e rm -rf $wslDest"
Write-Info ""
Pause
