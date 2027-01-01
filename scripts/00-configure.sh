#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
KIT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
[[ "$(uname -s)" == Darwin ]] || { echo "Run this on macOS." >&2; exit 1; }
echo "Available interfaces:"
networksetup -listallhardwareports 2>/dev/null || ifconfig -l
read -r -p "Dedicated USB Ethernet interface (example en7): " IFACE
ifconfig "$IFACE" >/dev/null 2>&1 || { echo "Interface '$IFACE' does not exist." >&2; exit 1; }
read -r -p "Femtocell MAC address: " FEMTO_MAC
[[ "$FEMTO_MAC" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || { echo "Invalid MAC address." >&2; exit 1; }
DEFAULT_REPO="$KIT_DIR/DPH153-AT"
read -r -p "Repository location [$DEFAULT_REPO]: " REPO_DIR
REPO_DIR="${REPO_DIR:-$DEFAULT_REPO}"
umask 077
printf "IFACE='%s'\nFEMTO_MAC='%s'\nREPO_DIR='%s'\n" "$IFACE" "$(printf '%s' "$FEMTO_MAC" | tr '[:upper:]' '[:lower:]')" "$REPO_DIR" > "$KIT_DIR/config.env"
echo "Saved $KIT_DIR/config.env"

