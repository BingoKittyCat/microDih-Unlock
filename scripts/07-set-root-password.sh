#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
require_macos
load_config
[[ -f "$LAB/dph154_root" ]] || die "Install and test key SSH first."
ssh_options
umask 077
read -r -s -p 'New DPH-154 root password: ' ROOT_PASSWORD; echo
[[ -n "$ROOT_PASSWORD" ]] || die "Password cannot be empty."
OPENSSL_BIN="$(command -v openssl || true)"
[[ ! -x /opt/homebrew/opt/openssl@3/bin/openssl ]] || OPENSSL_BIN=/opt/homebrew/opt/openssl@3/bin/openssl
[[ ! -x /usr/local/opt/openssl@3/bin/openssl ]] || OPENSSL_BIN=/usr/local/opt/openssl@3/bin/openssl
[[ -n "$OPENSSL_BIN" ]] || die "OpenSSL missing; rerun ./root.sh"
printf '%s\n' "$ROOT_PASSWORD" | "$OPENSSL_BIN" passwd -5 -stdin > "$LAB/root.hash"
unset ROOT_PASSWORD
# Dropbear 0.50 may close a completed exec channel without sending an SSH
# exit-status message. OpenSSH then exits nonzero even though stdout is valid,
# so validate the received content instead of trusting the transport status.
ssh "${SSH_OPTS[@]}" "root@$FEMTO_IP" 'cat /etc/passwd' > "$LAB/passwd.factory" || true
grep -q '^root:' "$LAB/passwd.factory" || die "Could not retrieve a valid /etc/passwd from the femto."
"$LAB/venv/bin/python" - "$LAB" <<'PY'
from pathlib import Path
import sys
lab = Path(sys.argv[1])
lines = (lab / "passwd.factory").read_text().splitlines(keepends=True)
root_hash = (lab / "root.hash").read_text().strip()
for i, line in enumerate(lines):
    if line.startswith("root:"):
        fields = line.rstrip("\n").split(":")
        fields[1] = root_hash
        lines[i] = ":".join(fields) + "\n"
        break
else:
    raise SystemExit("No root entry found")
(lab / "passwd.updated").write_text("".join(lines))
PY
cat "$LAB/passwd.updated" | ssh "${SSH_OPTS[@]}" "root@$FEMTO_IP" 'cat > /var/ipaccess/passwd.root.new' || true
INSTALL_RESULT=$(ssh "${SSH_OPTS[@]}" "root@$FEMTO_IP" 'sh -s' <<'REMOTE'
set -eu
[ -f /var/ipaccess/passwd.factory.bak-before-root-password ] || \
    cp -p /etc/passwd /var/ipaccess/passwd.factory.bak-before-root-password
[ -f /var/ipaccess/nv_env.sh.bak-before-passwd-hook ] || \
    cp -p /var/ipaccess/nv_env.sh /var/ipaccess/nv_env.sh.bak-before-passwd-hook
cat /var/ipaccess/passwd.root.new > /var/ipaccess/passwd.root
chmod 644 /var/ipaccess/passwd.root
if ! grep -q 'Mount the persistent local password' /var/ipaccess/nv_env.sh; then
cat >> /var/ipaccess/nv_env.sh <<'EOF'

# Mount the persistent local password database before starting Dropbear.
if [ -f /var/ipaccess/passwd.root ] && ! grep -q ' /etc/passwd ' /proc/mounts; then
    /bin/mount --bind /var/ipaccess/passwd.root /etc/passwd
fi
EOF
fi
sh -n /var/ipaccess/nv_env.sh

# Activate it now.  Some old kernels do not report a file bind mount in
# /proc/mounts consistently, so verify the password field itself instead.
if ! grep -q ' /etc/passwd ' /proc/mounts 2>/dev/null; then
    /bin/mount --bind /var/ipaccess/passwd.root /etc/passwd 2>/dev/null || true
fi
persist_hash=$(awk -F: '$1 == "root" { print $2; exit }' /var/ipaccess/passwd.root)
live_hash=$(awk -F: '$1 == "root" { print $2; exit }' /etc/passwd)
if [ "$live_hash" != "$persist_hash" ]; then
    cat /var/ipaccess/passwd.root > /etc/passwd
    live_hash=$(awk -F: '$1 == "root" { print $2; exit }' /etc/passwd)
fi
[ -n "$persist_hash" ]
[ "$live_hash" = "$persist_hash" ]
sync
echo __DPH_PASSWORD_INSTALLED__
REMOTE
) || true
printf '%s\n' "$INSTALL_RESULT"
printf '%s\n' "$INSTALL_RESULT" | grep -q '__DPH_PASSWORD_INSTALLED__' || \
  die "Femto did not confirm password activation."
rm -f "$LAB/root.hash" "$LAB/passwd.updated"
echo "Password installed. Test with scripts/08-test-password-login.sh"

