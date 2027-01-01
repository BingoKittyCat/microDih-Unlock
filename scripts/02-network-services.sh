#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
require_root
load_config
[[ -d "$LAB" ]] || die "Work directory missing; run ./root.sh without sudo first."
DNSMASQ="$(command -v dnsmasq || true)"
[[ -n "$DNSMASQ" ]] || [[ ! -x /opt/homebrew/sbin/dnsmasq ]] || DNSMASQ=/opt/homebrew/sbin/dnsmasq
[[ -n "$DNSMASQ" ]] || [[ ! -x /usr/local/sbin/dnsmasq ]] || DNSMASQ=/usr/local/sbin/dnsmasq
[[ -n "$DNSMASQ" ]] || die "dnsmasq missing; rerun ./root.sh"
ifconfig "$IFACE" >/dev/null 2>&1 || die "Interface $IFACE does not exist."
ifconfig "$IFACE" up
ifconfig "$IFACE" | grep -q 'inet 192.168.154.11 ' || ifconfig "$IFACE" alias 192.168.154.11 netmask 255.255.255.0
ALIASES=(10.179.1.202 10.179.1.203 12.230.209.5 12.230.209.133 12.230.208.133 12.230.208.48)
for ip in "${ALIASES[@]}"; do
  ifconfig "$IFACE" | grep -q "inet $ip " || ifconfig "$IFACE" alias "$ip" netmask 255.255.255.255
done
LEASE_FILE="$LAB/dnsmasq.leases"
# Use a kit-local lease database. Homebrew's global database may still reserve
# .50 for a different femtocell MAC from an earlier test.
: > "$LEASE_FILE"
DHCP_HOST_LINE=""
if [[ "$FEMTO_MAC" != "auto" ]]; then
  DHCP_HOST_LINE="dhcp-host=$FEMTO_MAC,192.168.154.50,dph154,12h"
fi
cat > "$LAB/dnsmasq.conf" <<EOF
interface=$IFACE
bind-interfaces
listen-address=192.168.154.11
port=53
dhcp-range=192.168.154.50,192.168.154.99,255.255.255.0,12h
$DHCP_HOST_LINE
dhcp-leasefile=$LEASE_FILE
dhcp-option=option:router,192.168.154.11
dhcp-option=option:dns-server,192.168.154.11
dhcp-option=option:ntp-server,192.168.154.11
address=/femtocell.wireless.att.com/10.179.1.203
# DPH-154's DPE hostname is the CWMP/ACS tier, not CMHS. This more-specific
# rule must override the generic wireless.att.com mapping below.
address=/dpewe-santa-clara.wireless.att.com/10.179.1.203
address=/wireless.att.com/10.179.1.202
log-dhcp
log-queries
log-facility=-
pid-file=$LAB/dnsmasq.pid
EOF
"$DNSMASQ" --test -C "$LAB/dnsmasq.conf"
"$LAB/venv/bin/python" "$SCRIPTS_DIR/ntp_server.py" >"$LAB/ntp.log" 2>&1 &
NTP_PID=$!
trap 'kill "$NTP_PID" 2>/dev/null || true' EXIT INT TERM
sleep 1
if ! kill -0 "$NTP_PID" 2>/dev/null; then
  cat "$LAB/ntp.log" >&2
  die "NTP server failed to start (UDP 123 may already be in use)."
fi
note "DHCP/DNS/NTP active on $IFACE; power-cycle only after terminals 2 and 3 are ready"
ifconfig "$IFACE" | grep -E 'status:|media:|inet '
note "DHCP and DNS requests will appear below"
"$DNSMASQ" --keep-in-foreground -C "$LAB/dnsmasq.conf"


