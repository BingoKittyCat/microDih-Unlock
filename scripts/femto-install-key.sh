#!/bin/sh
set -eu
BASE=/var/ipaccess
HOME_DIR="$BASE/root_home"
KEYS="$HOME_DIR/.ssh/authorized_keys"
cp -p "$BASE/nv_env.sh" "$BASE/nv_env.sh.bak-before-root-ssh"
mkdir -p "$HOME_DIR/.ssh"
chmod 700 "$HOME_DIR/.ssh"
[ ! -f "$KEYS" ] || cp -p "$KEYS" "$KEYS.bak-before-root-ssh"
wget -qO "$HOME_DIR/.ssh/new_root.pub" http://192.168.154.11:8080/root.pub
touch "$KEYS"
grep -qxF "$(cat "$HOME_DIR/.ssh/new_root.pub")" "$KEYS" || cat "$HOME_DIR/.ssh/new_root.pub" >> "$KEYS"
chmod 600 "$KEYS"
sed -i '/^\(export \)\?ENV_VERBOSE_CONSOLE_ENABLED=/d' "$BASE/nv_env.sh"
sed -i '/^\(export \)\?ENV_FIREWALL_DISABLED=/d' "$BASE/nv_env.sh"
printf '\nexport ENV_VERBOSE_CONSOLE_ENABLED="TRUE"\nexport ENV_FIREWALL_DISABLED="TRUE"\n' >> "$BASE/nv_env.sh"
grep '^export ENV_\(VERBOSE_CONSOLE_ENABLED\|FIREWALL_DISABLED\)' "$BASE/nv_env.sh"
echo "Key installed; test SSH from the Mac."

