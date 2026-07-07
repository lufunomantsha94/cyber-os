# Cyber-OS Technical Architecture v1.0

## Project Vision
A modern, AI-native, Debian-based penetration testing distribution that replaces legacy bloat with curated essential tools, intelligent automation, and a workflow-first user experience.

---

## Core Principles

1. **Essentialism**: Only the best, actively maintained tools per category
2. **AI-Native**: Built-in LLM orchestration, not bolted-on
3. **Workflow-First**: Tools organized by pentest phase, not alphabetically
4. **Cloud-Ready**: Native container support, cloud deployable
5. **Accessible**: Easy for beginners, powerful for experts

---

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                       User Interface Layer                       │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐  │
│  │  COSMIC DE  │  │  Terminal   │  │  Tauri Dashboard        │  │
│  │  (Primary)  │  │  (Kitty)    │  │  (Workflow Orchestrator)│  │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│                        AI Automation Layer                       │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐  │
│  │   Ollama    │  │  AutoRecon  │  │   AI Report Engine      │  │
│  │  (Local LLM)│  │  (Orchestrator)│  │  (Markdown Generator)   │  │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│                      Tool Execution Layer                        │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐  │
│  │  Custom APT │  │  Container  │  │  Python Toolchains      │  │
│  │  Repository │  │  Runtime    │  │  (Go/Python/Rust)       │  │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│                        Base OS Layer                             │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │           Debian 12 (Bookworm) - Stable Base            │    │
│  │    (Linux 6.x, systemd, firmware, driver support)       │    │
│  └─────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────┘
```

---

## Technology Stack

| Layer | Technology | Rationale |
|-------|-----------|-----------|
| **Base OS** | Debian 12 (Bookworm) | Proven, stable, massive hardware support, Kali/Parrot foundation |
| **Build System** | `live-build` | Official Debian ISO builder, used by Kali |
| **Desktop Environment** | COSMIC (by System76) | Rust-built, modern, GPU-accelerated, not KDE bloat |
| **Terminal** | Kitty | GPU-accelerated, modern, supports images and ligatures |
| **Shell** | Zsh + Powerlevel10k | Modern shell with completion, syntax highlighting |
| **AI Runtime** | Ollama | Easy local LLM management, runs Mistral/Codellama |
| **AI Orchestrator** | Python FastAPI + `rich` CLI | Chains tools, interprets output, suggests next steps |
| **Dashboard** | Tauri (Rust + WebView) | Lightweight, native feel, secure, small binary |
| **Package Repo** | Custom APT + `reprepro` | Host on GitHub Pages or S3 |
| **Container** | Podman (rootless) | Docker-compatible, more secure, daemonless |

---

## Directory Structure

```
cyber-os/
├── docs/                    # Architecture, specs, roadmaps
├── build/
│   ├── config/              # live-build configuration
│   │   ├── hooks/           # Custom build hooks
│   │   ├── package-lists/   # Tool manifests by category
│   │   ├── includes.chroot/ # Files to overlay in ISO
│   │   └── archives/        # Custom APT keys/sources
├── tools/
│   ├── manifest.json        # Master tool database
│   ├── categories/          # Per-category tool definitions
│   └── scripts/             # Install/update scripts
├── ai-layer/
│   ├── autorecon/           # Automated reconnaissance engine
│   ├── report-engine/       # Report generation
│   ├── assistant/           # Terminal AI assistant
│   └── models/              # System prompts for LLMs
├── dashboard/               # Tauri dashboard source
├── scripts/                 # Build, test, release scripts
└── README.md
```

---

## Build Pipeline

```
Developer Push
      │
      ▼
┌─────────────┐
│ GitHub Actions │
│  (CI/CD)     │
└─────────────┘
      │
      ├──────────────┬──────────────┐
      ▼              ▼              ▼
┌──────────┐  ┌──────────┐  ┌──────────┐
│  Lint &  │  │  Build   │  │  Security│
│  Test    │  │  ISO     │  │  Scan    │
└──────────┘  └──────────┘  └──────────┘
      │              │              │
      └──────────────┴──────────────┘
                     │
                     ▼
              ┌──────────┐
              │  Release │
              │  (ISO +  │
              │  Containers)
              └──────────┘
```

---

## Roadmap

### Phase 1: Foundation (Weeks 1-4)
- [ ] Debian Live ISO with custom branding
- [ ] Curated toolset (20 essential tools)
- [ ] Basic theming (COSMIC or XFCE)
- [ ] Automated build script

### Phase 2: AI Integration (Weeks 5-8)
- [ ] Ollama integration
- [ ] Terminal AI assistant
- [ ] AutoRecon MVP (chain nmap → nuclei → report)
- [ ] AI report generation

### Phase 3: Dashboard & UX (Weeks 9-12)
- [ ] Tauri workflow dashboard
- [ ] One-click runbooks
- [ ] Tool search and discovery
- [ ] Result visualization

### Phase 4: Distribution (Weeks 13-16)
- [ ] Custom APT repository
- [ ] Container images per category
- [ ] Cloud deployment templates (AWS/Azure)
- [ ] Community onboarding docs

---

## Security Considerations

- **Rootless containers**: Podman default, no Docker daemon
- **Encrypted persistence**: LUKS for live USB persistence
- **Minimal attack surface**: Only essential services enabled
- **Signed packages**: GPG-signed APT repository
- **Sandboxed AI**: Ollama runs as unprivileged user

---

## Tool Inclusion Criteria

1. **Actively maintained**: GitHub commit within last 6 months
2. **Superiority**: Clearly better than alternatives in category
3. **Debian packaging**: Prefer `.deb` or easily buildable from source
4. **Documentation**: Must have usable docs or `--help`
5. **No duplicates**: One tool per primary function

---

## License

MIT / GPL-3.0 where applicable. Individual tools retain their own licenses.
