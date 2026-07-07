#!/usr/bin/env bash
set -euo pipefail

# Cyber-OS Quick Installer
# Installs Cyber-OS toolset on an existing Debian/Ubuntu system

CYBER_DIR="/opt/cyber-os"
USERNAME="${SUDO_USER:-$USER}"

echo "========================================"
echo "  Cyber-OS Quick Installer"
echo "========================================"
echo ""

# Check root
if [ "$EUID" -ne 0 ]; then
    echo "[!] Please run as root or with sudo"
    exit 1
fi

# Update system
echo "[*] Updating package lists..."
apt update

# Install base tools
echo "[*] Installing base dependencies..."
apt install -y \
    curl wget git vim zsh \
    python3 python3-pip python3-venv \
    build-essential cmake pkg-config \
    libssl-dev libpcap-dev libffi-dev

# Install network tools
echo "[*] Installing network & recon tools..."
apt install -y \
    nmap wireshark tshark tcpdump \
    aircrack-ng reaver \
    sqlmap metasploit-framework searchsploit \
    hashcat john \
    radare2

# Install modern tools from GitHub (if not in Debian repos)
mkdir -p /tmp/cyber-install
cd /tmp/cyber-install

# Install Go for building tools
if ! command -v go &> /dev/null; then
    echo "[*] Installing Go..."
    wget -q https://go.dev/dl/go1.22.4.linux-amd64.tar.gz
    rm -rf /usr/local/go && tar -C /usr/local -xzf go1.22.4.linux-amd64.tar.gz
    export PATH=$PATH:/usr/local/go/bin
    echo 'export PATH=$PATH:/usr/local/go/bin' >> /etc/profile
fi

# Install ffuf
echo "[*] Installing ffuf..."
go install github.com/ffuf/ffuf/v2@latest
mv ~/go/bin/ffuf /usr/local/bin/ 2>/dev/null || true

# Install httpx
echo "[*] Installing httpx..."
go install github.com/projectdiscovery/httpx/cmd/httpx@latest
mv ~/go/bin/httpx /usr/local/bin/ 2>/dev/null || true

# Install nuclei
echo "[*] Installing nuclei..."
go install github.com/projectdiscovery/nuclei/v2/cmd/nuclei@latest
mv ~/go/bin/nuclei /usr/local/bin/ 2>/dev/null || true
nuclei -update-templates

# Install amass
echo "[*] Installing amass..."
apt install -y amass || {
    go install github.com/owasp-amass/amass/v4/...@master
    mv ~/go/bin/amass /usr/local/bin/ 2>/dev/null || true
}

# Setup Cyber-OS directories
echo "[*] Setting up Cyber-OS directories..."
mkdir -p $CYBER_DIR/{tools,reports,wordlists}
mkdir -p $CYBER_DIR/ai-layer/{autorecon,report-engine,assistant,models}

# Clone AI layer scripts
# (In real usage, clone from your repo)
echo "[*] Installing AI layer..."
# Copy local files if available, or wget from repo
# cp -r ai-layer/* $CYBER_DIR/ai-layer/

# Setup Ollama
echo "[*] Installing Ollama..."
curl -fsSL https://ollama.com/install.sh | sh || echo "[!] Ollama install failed, install manually"

# Pull default model
if command -v ollama &> /dev/null; then
    echo "[*] Pulling default LLM (codellama:7b)..."
    ollama pull codellama:7b || echo "[!] Model pull failed"
fi

# Setup user environment
if id "$USERNAME" &>/dev/null; then
    chsh -s /bin/zsh "$USERNAME"
    mkdir -p /home/$USERNAME/.local/bin
    
    # Add aliases
    cat >> /home/$USERNAME/.zshrc << 'EOF'

# Cyber-OS Aliases
alias autorecon='python3 /opt/cyber-os/ai-layer/autorecon/autorecon.py'
alias cyber-ai='python3 /opt/cyber-os/ai-layer/assistant/terminal_assistant.py'
EOF
    
    chown -R "$USERNAME:$USERNAME" /home/$USERNAME
fi

chown -R "$USERNAME:$USERNAME" $CYBER_DIR

# Cleanup
rm -rf /tmp/cyber-install

echo ""
echo "========================================"
echo "  INSTALLATION COMPLETE"
echo "========================================"
echo ""
echo "Cyber-OS is installed at: $CYBER_DIR"
echo ""
echo "Next steps:"
echo "  1. Start Ollama: ollama serve"
echo "  2. Run AutoRecon: autorecon <target>"
echo "  3. Ask AI: cyber-ai 'How do I scan a network?'"
echo "  4. List tools: ls /opt/cyber-os/tools"
echo ""
