#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
load_config
ACS_DIR="$LAB/acs"
[[ -f "$ACS_DIR/leaf.key" ]] || die "Missing $ACS_DIR/leaf.key; run ./patch-acs.sh first."

OPENSSL_BIN="$(command -v openssl || true)"
[[ ! -x /opt/homebrew/opt/openssl@3/bin/openssl ]] || OPENSSL_BIN=/opt/homebrew/opt/openssl@3/bin/openssl
[[ ! -x /usr/local/opt/openssl@3/bin/openssl ]] || OPENSSL_BIN=/usr/local/opt/openssl@3/bin/openssl
[[ -n "$OPENSSL_BIN" ]] || die "OpenSSL missing."

umask 077
[[ ! -f "$ACS_DIR/chain203.pem" ]] || cp -p "$ACS_DIR/chain203.pem" "$ACS_DIR/chain203.pem.upstream.bak"
"$OPENSSL_BIN" req -new -x509 -sha256 \
  -key "$ACS_DIR/leaf.key" \
  -out "$ACS_DIR/chain203.pem" \
  -days 3650 \
  -subj '/O=att/CN=dpewe-santa-clara.wireless.att.com' \
  -addext 'subjectAltName=DNS:dpewe-santa-clara.wireless.att.com,DNS:femtocell.wireless.att.com,DNS:Femtocell.wireless.att.com,IP:10.179.1.203'
chmod 600 "$ACS_DIR/chain203.pem"
echo "Created DPH-154 ACS certificate for dpewe-santa-clara.wireless.att.com"
