#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
require_root
load_config
[[ -f "$LAB/acs/acs_tr069.py" ]] || die "Patched ACS missing; rerun ./root.sh"
[[ -f "$REPO_DIR/acs/legacy.cnf" ]] || die "Missing legacy.cnf"
note "Starting CMHS on TCP 443 and DPH-154 ACS on TCP 7547"
cd "$REPO_DIR"
exec env OPENSSL_CONF="$LAB/acs/legacy.cnf" PYTHONUNBUFFERED=1 "$LAB/venv/bin/python" "$LAB/acs/acs_tr069.py"

