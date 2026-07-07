# Cyber-OS Windows Build Script — D: Drive Edition (Fixed)
# Uses D: drive for all build files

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

function Write-Warning($msg) {
    Write-Host "[WARN] $msg" -ForegroundColor Yellow
}

function Write-Error($msg) {
    Write-Host "[ERROR] $msg" -ForegroundColor Red
}

# --- CHECK ADMIN ---
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error "Run as Administrator. Right-click PowerShell - Run as Administrator."
    exit 1
}

# --- CHECK D: DRIVE SPACE ---
$diskD = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$BuildDrive'"
$freeGB = [math]::Round($diskD.FreeSpace / 1GB, 2)
$totalGB = [math]::Round($diskD.Size / 1GB, 2)

Write-Header "Cyber-OS ISO Build - D: Drive Edition"
Write-Info "D: Drive: $freeGB GB free of $total GB"

if ($freeGB -lt 25) {
    Write-Error "D: drive only has $freeGB GB free. Need at least 25 GB."
    exit 1
}

# --- CHECK PROJECT ---
if (-not (Test-Path $ProjectPath)) {
    Write-Error "Project not found at: $ProjectPath"
    exit 1
}
Write-Success "Project found: $ProjectPath"

# --- CHECK WSL2 ---
Write-Header "Step 1: Checking WSL2"

$wslList = wsl --list --verbose 2>$null
$hasDebian = $wslList | Select-String -Pattern "Debian"

if ($hasDebian) {
    Write-Success "Debian WSL2 found."
} else {
    Write-Warning "Debian WSL2 not found. Installing..."
    wsl --install -d Debian
    Write-Error "Debian WSL2 installed. Please RESTART your PC, set up username and password, then run this script again."
    exit 1
}

# --- CREATE BUILD DIRECTORIES ---
$buildRoot = "$BuildDrive\CyberOS-Build"
$wslBuildRoot = "/mnt/d/CyberOS-Build"

Write-Info "Creating build directories on D:..."
New-Item -ItemType Directory -Force -Path "$buildRoot\cyber-os" | Out-Null
New-Item -ItemType Directory -Force -Path "$buildRoot\scripts" | Out-Null

# --- COPY PROJECT TO D: ---
Write-Header "Step 2: Copying project to D: drive"

$destPath = "$buildRoot\cyber-os"
if (Test-Path $destPath) {
    Write-Info "Removing old build files..."
    Remove-Item -Recurse -Force $destPath
}

Write-Info "Copying project..."
robocopy "$ProjectPath" "$destPath" /E /MT:8 /R:3 /W:5 /XD .git | Out-Null
Write-Success "Project copied."

# --- MAKE SCRIPTS EXECUTABLE ---
Write-Header "Step 3: Preparing scripts"

$bashPrepare = @"
chmod +x $wslBuildRoot/cyber-os/scripts/build.sh
chmod +x $wslBuildRoot/cyber-os/scripts/install.sh
chmod +x $wslBuildRoot/cyber-os/ai-layer/autorecon/autorecon.py
chmod +x $wslBuildRoot/cyber-os/ai-layer/assistant/terminal_assistant.py
chmod +x $wslBuildRoot/cyber-os/build/config/hooks/normal/0010-cyber-os-config.hook.chroot
echo "Scripts ready"
"@

$bashPrepare | Set-Content -Path "$buildRoot\scripts\prepare.sh" -Encoding ASCII
wsl -d Debian -e bash "$buildRoot\scripts\prepare.sh"

# --- INSTALL DEPENDENCIES ---
Write-Header "Step 4: Installing build dependencies"

$bashDeps = @"
set -e
if ! command -v lb >/dev/null 2>&1; then
    echo "[*] Updating packages..."
    apt-get update
    echo "[*] Installing live-build..."
    apt-get install -y live-build git curl wget
fi
echo "[*] Dependencies ready"
"@

$bashDeps | Set-Content -Path "$buildRoot\scripts\install-deps.sh" -Encoding ASCII
wsl -d Debian -e bash "$buildRoot\scripts\install-deps.sh"

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to install dependencies."
    exit 1
}
Write-Success "Dependencies installed."

# --- BUILD ISO ---
Write-Header "Step 5: Building Cyber-OS ISO"
Write-Info "This will take 30-90 minutes. Do NOT close this window."
Write-Info "Building on D: drive..."
Write-Info ""

$buildStart = Get-Date

$bashBuild = @"
set -e
cd $wslBuildRoot/cyber-os
export LB_CACHE_DIR=$wslBuildRoot/cache
sudo ./scripts/build.sh
"@

$bashBuild | Set-Content -Path "$buildRoot\scripts\build-iso.sh" -Encoding ASCII
wsl -d Debian -e bash "$buildRoot\scripts\build-iso.sh"

$buildExit = $LASTEXITCODE
$buildEnd = Get-Date
$buildDuration = $buildEnd - $buildStart

if ($buildExit -ne 0) {
    Write-Error "Build failed after $($buildDuration.ToString('hh:mm:ss'))."
    Write-Info "Check build logs inside WSL2 at: $wslBuildRoot/cyber-os/build/config/.build/"
    exit 1
}

Write-Success "Build completed in $($buildDuration.ToString('hh:mm:ss'))!"

# --- COPY ISO ---
Write-Header "Step 6: Copying ISO"

$bashFindIso = @"
for f in $wslBuildRoot/cyber-os/out/*.iso; do
    if [ -f "`$f" ]; then
        echo "`$f"
        break
    fi
done
"@

$bashFindIso | Set-Content -Path "$buildRoot\scripts\find-iso.sh" -Encoding ASCII
$isoFile = wsl -d Debian -e bash "$buildRoot\scripts\find-iso.sh"

if ($isoFile -and $isoFile.Trim() -ne "" -and (Test-Path "$buildRoot\cyber-os\out\*.iso" -PathType Leaf)) {
    $isoFiles = Get-ChildItem "$buildRoot\cyber-os\out\*.iso" | Sort-Object LastWriteTime -Descending
    $latestIso = $isoFiles[0]
    $isoName = $latestIso.Name
    $isoDest = "$BuildDrive\$isoName"
    
    Write-Info "Found: $isoName"
    Copy-Item $latestIso.FullName $isoDest -Force
    
    $isoSizeGB = [math]::Round((Get-Item $isoDest).Length / 1GB, 2)
    Write-Success "ISO saved to: $isoDest ($isoSizeGB GB)"
} else {
    Write-Warning "No ISO found. Check $buildRoot\cyber-os\out\"
}

# --- DONE ---
Write-Header "Build Complete!"
Write-Info "Your ISO is at: $BuildDrive\cyber-os-*.iso"
Write-Info ""
Write-Info "Next steps:"
Write-Info "  1. Flash to USB with Rufus (rufus.ie)"
Write-Info "  2. Or test in VirtualBox/VMware"
Write-Info ""
Write-Info "To clean up build files:"
Write-Info "  Remove-Item -Recurse -Force '$buildRoot'"
Write-Info ""
Pause
