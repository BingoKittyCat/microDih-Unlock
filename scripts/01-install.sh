#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
load_config
mkdir -p "$LAB"
command -v brew >/dev/null 2>&1 || die "Install Homebrew from https://brew.sh first."
note "Installing dependencies"
brew install dnsmasq nmap python openssl@3
if [[ ! -d "$REPO_DIR/.git" ]]; then
  git clone https://github.com/nickvsnetworking/DPH153-AT.git "$REPO_DIR"
else
  note "Using existing repository at $REPO_DIR"
fi
python3 -m venv "$LAB/venv"
"$LAB/venv/bin/python" -m pip install --upgrade pip
[[ ! -f "$REPO_DIR/requirements.txt" ]] || "$LAB/venv/bin/python" -m pip install -r "$REPO_DIR/requirements.txt"
"$SCRIPTS_DIR/patch-acs.sh"
"$SCRIPTS_DIR/create-lab-certs.sh"
echo "Ready. Read $KIT_DIR/README.md and run ./root.sh."

