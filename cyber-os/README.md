# Cyber-OS

> A modern, AI-native, Debian-based penetration testing distribution.
> Built for hackers who want **speed, intelligence, and essentialism**.

---

## What is Cyber-OS?

Cyber-OS is a next-generation security distribution that replaces the bloat of legacy pentest OSes with:

- **Curated Essential Tools** — Only the best, actively maintained tools per category. No duplicates, no abandonware.
- **AI-Native Automation** — Built-in local LLM orchestration, automated reconnaissance chains, and intelligent report generation.
- **Workflow-First UX** — Tools organized by pentest phase (Recon → Scan → Exploit → Report), not alphabetically.
- **Cloud-Ready** — Native container support, deployable anywhere.

---

## Why Cyber-OS over Kali/Parrot?

| Feature | Kali Linux | Parrot OS | **Cyber-OS** |
|---------|-----------|-----------|-------------|
| Tool Count | 600+ (bloat) | 400+ | **~48 (curated)** |
| AI Integration | None | None | **Built-in Ollama + AutoRecon** |
| Desktop | KDE (heavy) | MATE | **COSMIC/XFCE (light)** |
| Update Model | Quarterly | Rolling | **Rolling + Custom Repo** |
| Container-First | Docker | Docker | **Podman (rootless)** |

---

## Quick Start

### Build the ISO

```bash
# 1. Install dependencies
sudo apt install live-build git

# 2. Clone this repo
git clone https://github.com/cyber-os/cyber-os.git
cd cyber-os

# 3. Build the ISO
./scripts/build.sh

# 4. Find your ISO in ./out/
ls out/
```

### Run in a VM

```bash
# Using QEMU
qemu-system-x86_64 -m 4G -cdrom out/cyber-os-*.iso

# Or flash to USB
dd if=out/cyber-os-*.iso of=/dev/sdX bs=4M status=progress
```

---

## Included Tools (48 Essential)

### Reconnaissance
- `nmap` — Port scanning & service detection
- `amass` — Subdomain enumeration
- `theHarvester` — OSINT email/username harvesting
- `sherlock` — Social media username lookup
- `httpx` — Fast HTTP probing

### Web Application
- `burpsuite` — Web proxy & scanner (Community)
- `nuclei` — Vulnerability scanner (10k+ templates)
- `ffuf` — Web fuzzer & directory discovery
- `sqlmap` — Automated SQL injection
- `gau` — URL history fetcher

### Network
- `wireshark` / `tshark` — Packet analysis
- `tcpdump` — CLI packet capture
- `mitmproxy` — Interactive HTTPS proxy

### Wireless
- `aircrack-ng` — Wi-Fi security suite
- `wifite` — Automated Wi-Fi auditor

### Exploitation
- `metasploit-framework` — Exploit development & delivery
- `sliver` — Modern C2 framework (replaces Cobalt Strike)
- `searchsploit` — Local exploit-db search

### Post-Exploitation
- `bloodhound` — AD attack path analysis
- `linpeas` / `winpeas` — Privilege escalation enumeration

### Reverse Engineering
- `ghidra` — NSA's open-source RE suite
- `radare2` — CLI reverse engineering framework

### Forensics
- `volatility3` — Memory forensics
- `autopsy` — GUI forensics platform

### Cryptography
- `hashcat` — GPU password cracking
- `john` — CPU password cracking

---

## AI Features

### AutoRecon

Chain recon tools with one command:

```bash
autorecon example.com
```

This runs:
1. `nmap` — Full port scan + service detection
2. `httpx` — Web technology fingerprinting
3. `nuclei` — Vulnerability scanning
4. Generates a Markdown report in `/opt/cyber-os/reports/`

### Terminal AI Assistant

Ask for help directly in the terminal:

```bash
cyber-ai "How do I find subdomains for a target?"
cyber-ai --suggest "exploit SQL injection"
cyber-ai --chat  # Interactive mode
```

Requires [Ollama](https://ollama.com) running locally.

---

## Project Structure

```
cyber-os/
├── docs/              # Architecture & specs
├── build/             # live-build ISO configuration
├── tools/             # Tool manifest & curation
├── ai-layer/          # AutoRecon, AI assistant, report engine
├── dashboard/         # Tauri workflow dashboard (Phase 3)
└── scripts/           # Build & utility scripts
```

---

## Roadmap

- [x] Phase 1: Foundation (ISO build, curated toolset)
- [ ] Phase 2: AI Integration (Ollama, AutoRecon, report engine)
- [ ] Phase 3: Dashboard & UX (Tauri workflow dashboard)
- [ ] Phase 4: Distribution (Custom APT repo, cloud containers)

---

## Contributing

Cyber-OS is a community-driven project. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for technical details.

---

## License

MIT for the Cyber-OS build system. Individual tools retain their original licenses.
