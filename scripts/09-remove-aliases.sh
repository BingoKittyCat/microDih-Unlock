#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
require_root
load_config
ALIASES=(192.168.154.11 10.179.1.202 10.179.1.203 12.230.209.5 12.230.209.133 12.230.208.133 12.230.208.48)
for ip in "${ALIASES[@]}"; do
  ifconfig "$IFACE" | grep -q "inet $ip " && ifconfig "$IFACE" -alias "$ip"
done
echo "Removed microDih Unlock aliases from $IFACE"
