#!/usr/bin/env bash
set -euo pipefail
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
CONFIG_FILE="$KIT_DIR/config.env"
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
note() { printf '\n==> %s\n' "$*"; }
load_config() {
  [[ -f "$CONFIG_FILE" ]] || die "Run ./root.sh from the package folder first."
  source "$CONFIG_FILE"
  : "${IFACE:?Missing IFACE}"
  : "${FEMTO_MAC:?Missing FEMTO_MAC}"
  : "${REPO_DIR:?Missing REPO_DIR}"
  FEMTO_IP=${FEMTO_IP:-192.168.154.50}
  LAB="$KIT_DIR/work"
}
require_macos() { [[ "$(uname -s)" == Darwin ]] || die "This kit is for macOS."; }
require_root() { [[ "$EUID" -eq 0 ]] || die "Run this script with sudo."; }
ssh_options() {
  # Dropbear 0.50 can reset during key exchange when modern OpenSSH sends its
  # full proposal. Offer only the period-correct algorithms it understands.
  SSH_OPTS=(
    -i "$LAB/dph154_root"
    -o KexAlgorithms=diffie-hellman-group1-sha1
    -o HostKeyAlgorithms=ssh-rsa
    -o PubkeyAcceptedAlgorithms=ssh-rsa
    -o Ciphers=aes128-cbc
    -o MACs=hmac-sha1
    -o Compression=no
    -o StrictHostKeyChecking=accept-new
    -o BatchMode=yes
    -o IdentitiesOnly=yes
    -o PreferredAuthentications=publickey
  )
}

