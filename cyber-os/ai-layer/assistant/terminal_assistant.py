#!/usr/bin/env python3
"""
Cyber-OS Terminal AI Assistant
Integrates with local Ollama instance for pentest-aware AI assistance.
Usage: cyber-ai <prompt> or cyber-ai --chat
"""

import argparse
import json
import os
import subprocess
import sys
from typing import Optional

OLLAMA_HOST = os.environ.get("OLLAMA_HOST", "http://localhost:11434")
DEFAULT_MODEL = os.environ.get("CYBER_AI_MODEL", "codellama:7b")

SYSTEM_PROMPT = """You are Cyber-OS AI, an expert penetration testing assistant. 
You help with security tools, command suggestions, vulnerability analysis, and report writing.
Be concise, technical, and actionable. Always prioritize safety and legal compliance.

When suggesting commands, use the exact tool names available in Cyber-OS:
- Recon: nmap, amass, theHarvester, sherlock, httpx
- Web: burpsuite, nuclei, ffuf, sqlmap, gau
- Network: wireshark, tcpdump, mitmproxy
- Wireless: aircrack-ng, wifite
- Exploit: metasploit, sliver, searchsploit
- Post-exploit: bloodhound, linpeas
- Crypto: hashcat, john
- Forensics: volatility3, autopsy
- Reverse: ghidra, radare2

Suggest modern, efficient approaches. Prefer nuclei over nikto, ffuf over dirb, sliver over cobalt strike.
"""

def check_ollama() -> bool:
    """Check if Ollama is running."""
    try:
        import urllib.request
        req = urllib.request.Request(f"{OLLAMA_HOST}/api/tags", method="GET")
        with urllib.request.urlopen(req, timeout=2) as resp:
            return resp.status == 200
    except Exception:
        return False

def start_ollama():
    """Try to start Ollama service."""
    print("[*] Ollama not running. Attempting to start...")
    try:
        subprocess.Popen(["ollama", "serve"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        import time
        time.sleep(2)
    except FileNotFoundError:
        print("[!] Ollama not installed. Install with: sudo apt install ollama")
        sys.exit(1)

def query_ollama(prompt: str, model: str = DEFAULT_MODEL) -> str:
    """Send a prompt to Ollama and return the response."""
    import urllib.request
    
    data = json.dumps({
        "model": model,
        "prompt": prompt,
        "system": SYSTEM_PROMPT,
        "stream": False
    }).encode("utf-8")
    
    req = urllib.request.Request(
        f"{OLLAMA_HOST}/api/generate",
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST"
    )
    
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            response = json.loads(resp.read().decode("utf-8"))
            return response.get("response", "No response")
    except Exception as e:
        return f"Error: {e}"

def chat_mode(model: str = DEFAULT_MODEL):
    """Interactive chat mode."""
    print("=" * 50)
    print("  Cyber-OS AI Assistant")
    print("  Model:", model)
    print("  Type 'exit' or 'quit' to leave")
    print("=" * 50)
    
    while True:
        try:
            user_input = input("\n[You] ").strip()
            if user_input.lower() in ("exit", "quit", "q"):
                print("[*] Goodbye!")
                break
            if not user_input:
                continue
            
            print("[AI] Thinking...", end="\r")
            response = query_ollama(user_input, model)
            print("[AI] ", response)
        except KeyboardInterrupt:
            print("\n[*] Interrupted. Goodbye!")
            break

def suggest_tool(task: str) -> str:
    """AI-powered tool suggestion for a specific task."""
    prompt = f"""The user wants to: {task}

Suggest the best Cyber-OS tool(s) for this task, with a brief example command.
Keep it under 5 lines."""
    return query_ollama(prompt)

def main():
    parser = argparse.ArgumentParser(
        description="Cyber-OS Terminal AI Assistant",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  cyber-ai "How do I scan for subdomains?"
  cyber-ai --chat
  cyber-ai --suggest "exploit SQL injection"
  cyber-ai --model mistral "explain XSS prevention"
        """
    )
    parser.add_argument("prompt", nargs="?", help="Question or prompt for the AI")
    parser.add_argument("--chat", "-c", action="store_true", help="Interactive chat mode")
    parser.add_argument("--suggest", "-s", metavar="TASK", help="Get tool suggestion for a task")
    parser.add_argument("--model", "-m", default=DEFAULT_MODEL, help=f"Ollama model (default: {DEFAULT_MODEL})")
    parser.add_argument("--list-models", action="store_true", help="List available Ollama models")
    
    args = parser.parse_args()
    
    # Check Ollama
    if not check_ollama():
        start_ollama()
        if not check_ollama():
            print("[!] Failed to connect to Ollama. Start it manually: ollama serve")
            sys.exit(1)
    
    if args.list_models:
        try:
            import urllib.request
            req = urllib.request.Request(f"{OLLAMA_HOST}/api/tags", method="GET")
            with urllib.request.urlopen(req) as resp:
                data = json.loads(resp.read().decode())
                print("Available models:")
                for model in data.get("models", []):
                    print(f"  - {model['name']}")
        except Exception as e:
            print(f"[!] Error listing models: {e}")
        return
    
    if args.chat:
        chat_mode(args.model)
    elif args.suggest:
        print(suggest_tool(args.suggest))
    elif args.prompt:
        print(query_ollama(args.prompt, args.model))
    else:
        parser.print_help()

if __name__ == "__main__":
    main()
