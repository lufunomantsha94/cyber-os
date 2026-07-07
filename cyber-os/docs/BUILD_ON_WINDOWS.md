# Cyber-OS ISO Build Guide for Windows + WSL2

## Overview

You are on Windows. `live-build` (the Debian ISO builder) only runs on Debian/Ubuntu.
The fastest path: **Install Debian in WSL2 → Build inside it → Copy ISO back to Windows**.

---

## Step 1: Install Debian in WSL2

Open **PowerShell as Administrator** and run:

```powershell
wsl --install -d Debian
```

If you already have Debian, skip this. If it says WSL2 is not installed:

```powershell
wsl --install
# Then restart your PC, open PowerShell again, and run:
wsl --install -d Debian
```

Set up a username/password when prompted.

---

## Step 2: Enter Debian WSL2

```powershell
wsl -d Debian
```

Now you're inside Debian Linux.

---

## Step 3: Install Build Dependencies Inside Debian

Inside the Debian WSL2 shell, run:

```bash
sudo apt update
sudo apt install -y git live-build curl
```

---

## Step 4: Copy Cyber-OS Project to WSL2

### Option A: From Windows (PowerShell) → WSL2

Open **PowerShell** (not as admin) and run:

```powershell
cd C:\Users\lufun\Documents\kimi\workspace
wsl -d Debian -e bash -c "mkdir -p /home/$env:USERNAME/cyber-os"
Copy-Item -Path "cyber-os\*" -Destination "\\wsl$\Debian\home\$env:USERNAME\cyber-os" -Recurse -Force
```

### Option B: From Git Bash → WSL2

In your Git Bash terminal:

```bash
# Copy project to WSL2 Debian home
cp -r cyber-os /mnt/c/Users/$USER/Documents/kimi/workspace/cyber-os
# Then inside WSL2, move it:
wsl -d Debian -e bash -c "cp -r /mnt/c/Users/$USER/Documents/kimi/workspace/cyber-os /home/$USER/"
```

### Option C: Clone inside WSL2 (if you push to GitHub)

```bash
git clone https://github.com/yourusername/cyber-os.git
cd cyber-os
```

---

## Step 5: Build the ISO

Inside Debian WSL2:

```bash
cd ~/cyber-os
sudo ./scripts/build.sh
```

This will take **30–90 minutes** depending on your internet speed and CPU.

It downloads all packages from Debian repos and assembles the ISO.

---

## Step 6: Copy ISO Back to Windows

After the build completes, from PowerShell:

```powershell
# Copy ISO from WSL2 to Windows Desktop
copy "\\wsl$\Debian\home\$env:USERNAME\cyber-os\out\*.iso" "$env:USERPROFILE\Desktop\"
```

Or from inside WSL2:

```bash
cp out/*.iso /mnt/c/Users/$USER/Desktop/
```

---

## Step 7: Test the ISO

### In a VM (VirtualBox / VMware):
1. Create a new VM → Linux → Debian 64-bit
2. Attach the ISO as the boot CD
3. Boot and test

### On a USB (Live Boot):

Download [Rufus](https://rufus.ie) and flash the ISO to a USB drive (8GB+).

---

## Troubleshooting

### "live-build not found"
```bash
sudo apt install live-build
```

### "Permission denied" on build.sh
```bash
chmod +x scripts/build.sh
```

### Build fails with package errors
The `live-build` tool is sensitive. Try:
```bash
# Clean and rebuild
sudo lb clean
sudo ./scripts/build.sh
```

### WSL2 runs out of disk space
```powershell
# In PowerShell, compact WSL2 disk
wsl --shutdown
optimize-vhd -Path "$env:LOCALAPPDATA\Packages\TheDebianProject.DebianGNULinux_*\LocalState\ext4.vhdx" -Mode Full
```

---

## Alternative: Build in a Debian VM (if WSL2 fails)

1. Download Debian 12 ISO from https://www.debian.org/distrib/netinst
2. Install in VirtualBox with 40GB disk, 4GB RAM
3. Inside the VM, run Steps 3–5 above

---

## Expected Output

```
cyber-os/
└── out/
    └── cyber-os-v1.0.0-20250707-amd64.iso   (~2-4 GB)
```

---

## Ready to Build?

Run the PowerShell commands above, or I can generate a **one-click PowerShell script** that automates Steps 1–5 for you.
