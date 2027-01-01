#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
load_config
umask 077
[[ -f "$LAB/dph154_root" ]] || ssh-keygen -t rsa -b 2048 -f "$LAB/dph154_root" -N '' -C dph154-lab-root
mkdir -p "$LAB/www"
cp -p "$LAB/dph154_root.pub" "$LAB/www/root.pub"
cp -p "$SCRIPTS_DIR/femto-install-key.sh" "$LAB/www/install.sh"
chmod 644 "$LAB/www/root.pub" "$LAB/www/install.sh"
echo "Paste this into the root shell in Terminal 2:"
echo "wget -qO /tmp/install.sh http://192.168.154.11:8080/install.sh && sh /tmp/install.sh"
cd "$LAB/www"
exec "$LAB/venv/bin/python" -m http.server 8080 --bind 192.168.154.11

