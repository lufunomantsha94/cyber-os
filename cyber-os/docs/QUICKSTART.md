# Cyber-OS Quick Start Guide

## What You Have

This starter pack contains everything you need to build Cyber-OS Phase 1.

---

## File Map

```
cyber-os/
├── README.md                          # Project overview
├── docs/
│   └── ARCHITECTURE.md                # Full technical architecture
├── build/
│   └── config/
│       ├── package-lists/
│       │   └── pentest.list.chroot    # Tool packages for ISO
│       └── hooks/normal/
│           └── 0010-cyber-os-config.hook.chroot  # ISO build hooks (branding, user setup)
├── tools/
│   └── manifest.json                  # Curated tool database (48 tools, 8 dropped)
├── ai-layer/
│   ├── autorecon/
│   │   └── autorecon.py               # MVP: Chains nmap→httpx→nuclei→report
│   └── assistant/
│       └── terminal_assistant.py      # Ollama-powered terminal AI
└── scripts/
    ├── build.sh                       # ISO build script (live-build)
    └── install.sh                     # Install on existing Debian system
```

---

## Two Ways to Use Cyber-OS

### Option A: Build a Live ISO (Recommended for Distribution)

**Requirements:** Debian 12 host (or VM), 20GB disk, 4GB RAM

```bash
cd cyber-os
sudo ./scripts/build.sh
```

Output: `out/cyber-os-v1.0.0-YYYYMMDD-amd64.iso`

Flash to USB or boot in VM.

### Option B: Install on Existing Debian/Ubuntu (Developer Mode)

```bash
cd cyber-os
sudo ./scripts/install.sh
```

This installs the curated toolset + AI layer on your current system.

---

## Using the AI Features

### 1. AutoRecon (Automated Reconnaissance)

```bash
# Run full recon chain on a target
autorecon example.com

# Output:
# - Markdown report: /opt/cyber-os/reports/recon_example.com_*.md
# - Raw JSON: /opt/cyber-os/reports/raw_example.com_*.json
```

### 2. Terminal AI Assistant

```bash
# Ask a question
cyber-ai "How do I find hidden directories on a website?"

# Get tool suggestion
cyber-ai --suggest "scan for SQL injection"

# Interactive chat
cyber-ai --chat
```

**Note:** Requires Ollama running (`ollama serve`).

---

## Customizing the Toolset

Edit `tools/manifest.json` to:
- Add/remove tools
- Change tool priorities
- Update replacement rationale

Then update `build/config/package-lists/pentest.list.chroot` to add/remove Debian packages.

---

## Next Steps (Development Roadmap)

1. **Test the ISO build** in a VM — fix any missing packages
2. **Enhance AutoRecon** — add more tool chains (web, AD, wireless)
3. **Build the Tauri Dashboard** — workflow UI for the tool chains
4. **Set up Custom APT Repo** — for self-hosted package updates

---

## Support

- Read `docs/ARCHITECTURE.md` for the full tech spec
- Check `tools/manifest.json` for the complete tool curation
- Issues: github.com/cyber-os/cyber-os
