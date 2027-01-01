#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
require_root
load_config

echo "=== Config ==="
printf 'Interface: %s\nExpected femto MAC: %s\n' "$IFACE" "$FEMTO_MAC"

echo "=== Interface ==="
ifconfig "$IFACE" | grep -E '^[[:space:]]*(ether|inet|media:|status:)' || true
if ifconfig "$IFACE" | grep -q 'status: active'; then
  echo "PASS: Ethernet link is active."
else
  echo "FAIL: Ethernet link is not active. Check femto power, cable, USB adapter, and selected interface."
fi

echo "=== Listening lab services ==="
lsof -nP -iUDP:53 -iUDP:67 -iUDP:123 -iTCP:443 -iTCP:7547 -iTCP:4444 -iTCP:8080 2>/dev/null || true

echo "=== Recent ARP entries ==="
arp -an -i "$IFACE" 2>/dev/null || true

echo
echo "Starting a live layer-2/DHCP capture on $IFACE."
echo "Power-cycle the femtocell now. Wait 2-3 minutes, then press Control-C."
echo "At minimum you should see ARP or DHCP Discover frames even if DHCP/DNS is misconfigured."
exec tcpdump -l -e -n -i "$IFACE" 'arp or (udp port 67 or udp port 68)'
