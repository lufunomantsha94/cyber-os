#!/usr/bin/env bash
set -euo pipefail

# Cyber-OS ISO Build Script
# Usage: ./build.sh [output-dir]
# Requires: live-build (apt install live-build)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${1:-$SCRIPT_DIR/../out}"
BUILD_DIR="$SCRIPT_DIR/config"
DISTRIBUTION="bookworm"
ARCH="amd64"
ISO_NAME="cyber-os-v1.0.0-$(date +%Y%m%d)-$ARCH"

echo "========================================"
echo "  Cyber-OS ISO Build System"
echo "========================================"
echo ""

# Check dependencies
command -v lb config >/dev/null 2>&1 || { echo "ERROR: live-build not installed. Run: sudo apt install live-build"; exit 1; }

# Clean previous build
if [ -d "$BUILD_DIR/.build" ]; then
    echo "[*] Cleaning previous build..."
    rm -rf "$BUILD_DIR/.build"
fi

mkdir -p "$OUTPUT_DIR"

echo "[*] Configuring live-build..."
cd "$BUILD_DIR"

# Initialize live-build configuration
lb config noauto \
    --distribution "$DISTRIBUTION" \
    --architecture "$ARCH" \
    --archive-areas "main contrib non-free non-free-firmware" \
    --debian-installer live \
    --debian-installer-gui true \
    --memtest memtest86+ \
    --iso-application "Cyber-OS" \
    --iso-volume "Cyber-OS Live" \
    --iso-publisher "Cyber-OS Team" \
    --linux-packages "linux-image linux-headers" \
    --firmware-chroot true \
    --win32-loader false \
    --binary-images iso-hybrid

echo "[*] Building ISO (this may take 30-60 minutes)..."
lb build

# Move output
if [ -f "live-image-$ARCH.hybrid.iso" ]; then
    mv "live-image-$ARCH.hybrid.iso" "$OUTPUT_DIR/$ISO_NAME.iso"
    echo ""
    echo "========================================"
    echo "  BUILD SUCCESSFUL"
    echo "========================================"
    echo "  Output: $OUTPUT_DIR/$ISO_NAME.iso"
    echo "  Size:   $(du -h "$OUTPUT_DIR/$ISO_NAME.iso" | cut -f1)"
    echo "========================================"
else
    echo "ERROR: ISO build failed. Check logs in $BUILD_DIR/.build/"
    exit 1
fi
