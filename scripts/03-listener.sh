#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
require_root
load_config
NCAT="$(command -v ncat || true)"
[[ -n "$NCAT" ]] || [[ ! -x /opt/homebrew/bin/ncat ]] || NCAT=/opt/homebrew/bin/ncat
[[ -n "$NCAT" ]] || [[ ! -x /usr/local/bin/ncat ]] || NCAT=/usr/local/bin/ncat
[[ -n "$NCAT" ]] || die "ncat missing; rerun ./root.sh"
note "Listening on 192.168.154.11:4444"
exec "$NCAT" -l 192.168.154.11 4444

