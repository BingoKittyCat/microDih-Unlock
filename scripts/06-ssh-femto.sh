#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
load_config
[[ -f "$LAB/dph154_root" ]] || die "Key missing; run ./root.sh first"
ssh_options
exec ssh "${SSH_OPTS[@]}" "root@$FEMTO_IP"
