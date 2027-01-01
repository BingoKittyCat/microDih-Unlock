#!/usr/bin/env bash
set -euo pipefail

cmhs_host=${1:-${DPH_CMHS_HOSTNAME:-}}
acs_host=${2:-${DPH_ACS_HOSTNAME:-dpewe-santa-clara.wireless.att.com}}
cmhs_ip=10.179.1.202
acs_ip=10.179.1.203

[[ -n "$cmhs_host" ]] || {
  echo "Usage: $0 cmhs-region-name.wireless.att.com [femtocell-or-dpewe-hostname]" >&2
  exit 2
}
[[ "$cmhs_host" =~ ^cmhs[a-z0-9-]+\.wireless\.att\.com$ ]] || {
  echo "Refusing unexpected CMHS hostname: $cmhs_host" >&2
  exit 2
}
[[ "$acs_host" =~ ^(femtocell|dpewe-[a-z0-9-]+)\.wireless\.att\.com$ ]] || {
  echo "Refusing unexpected ACS hostname: $acs_host" >&2
  exit 2
}

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
acs_dir="$ROOT_DIR/work/acs"
key="$acs_dir/leaf.key"
cmhs_chain="$acs_dir/chain202.pem"
acs_chain="$acs_dir/chain203.pem"

OPENSSL_BIN="$(command -v openssl || true)"
[[ ! -x /opt/homebrew/opt/openssl@3/bin/openssl ]] || OPENSSL_BIN=/opt/homebrew/opt/openssl@3/bin/openssl
[[ ! -x /usr/local/opt/openssl@3/bin/openssl ]] || OPENSSL_BIN=/usr/local/opt/openssl@3/bin/openssl
[[ -n "$OPENSSL_BIN" ]] || { echo "openssl is required" >&2; exit 1; }
for path in "$key" "$cmhs_chain" "$acs_chain"; do
  [[ -s "$path" ]] || { echo "Missing or empty: $path" >&2; exit 1; }
done

stamp=$(date -u +%Y%m%dT%H%M%SZ)
install -d -m 0700 "$ROOT_DIR/cert-backups"
backup_dir=$(mktemp -d "$ROOT_DIR/cert-backups/$stamp.XXXXXX")
tmp_dir=$(mktemp -d /tmp/dph154-certs.XXXXXX)
trap 'rm -rf -- "$tmp_dir"' EXIT
umask 077
cp -a "$key" "$cmhs_chain" "$acs_chain" "$backup_dir/"

# Preserve the historical chain following the first (server leaf) certificate.
awk '/-----BEGIN CERTIFICATE-----/ { cert++ } cert >= 2 { print }' \
  "$cmhs_chain" > "$tmp_dir/legacy-tail.pem"
grep -q 'BEGIN CERTIFICATE' "$tmp_dir/legacy-tail.pem" || {
  echo "Could not extract the legacy certificate tail from $cmhs_chain" >&2
  exit 1
}

make_leaf() {
  local hostname=$1 legacy_ip=$2 organization=$3 unit=$4 san=$5 output=$6
  local subject="/O=$organization/CN=$hostname"
  local ca_dir="$tmp_dir/ca-${legacy_ip##*.}"
  local request="$ca_dir/request.pem"
  local config="$ca_dir/openssl.cnf"
  [[ -z "$unit" ]] || subject="/O=$organization/OU=$unit/CN=$hostname"

  install -d -m 0700 "$ca_dir/newcerts"
  : > "$ca_dir/index.txt"
  printf '1000\n' > "$ca_dir/serial"
  cat > "$config" <<EOF
[ ca ]
default_ca = local_ca
[ local_ca ]
database = $ca_dir/index.txt
serial = $ca_dir/serial
new_certs_dir = $ca_dir/newcerts
certificate = $cmhs_chain
private_key = $key
default_md = sha256
policy = policy_any
unique_subject = no
[ policy_any ]
organizationName = optional
organizationalUnitName = optional
commonName = supplied
[ server_ext ]
basicConstraints = critical,CA:TRUE
subjectAltName = $san
subjectKeyIdentifier = hash
EOF

  "$OPENSSL_BIN" req -new -sha256 -key "$key" -subj "$subject" -out "$request"
  "$OPENSSL_BIN" ca -selfsign -batch -notext -rand_serial \
    -config "$config" -keyfile "$key" -in "$request" -out "$output" \
    -startdate 20000101000000Z -enddate 20380101000000Z \
    -extensions server_ext
  "$OPENSSL_BIN" x509 -in "$output" -noout -checkhost "$hostname" >/dev/null
  "$OPENSSL_BIN" x509 -in "$output" -noout -checkip "$legacy_ip" >/dev/null
}

make_leaf "$cmhs_host" "$cmhs_ip" attmobility TPE \
  "DNS:$cmhs_host,IP:$cmhs_ip" "$tmp_dir/cmhs-leaf.pem"
make_leaf "$acs_host" "$acs_ip" att '' \
  "DNS:$acs_host,DNS:femtocell.wireless.att.com,DNS:Femtocell.wireless.att.com,DNS:dpewe-santa-clara.wireless.att.com,IP:$acs_ip" \
  "$tmp_dir/acs-leaf.pem"

cat "$tmp_dir/cmhs-leaf.pem" "$tmp_dir/legacy-tail.pem" > "$tmp_dir/chain202.pem"
cat "$tmp_dir/acs-leaf.pem" "$tmp_dir/legacy-tail.pem" > "$tmp_dir/chain203.pem"

key_modulus=$("$OPENSSL_BIN" rsa -in "$key" -noout -modulus 2>/dev/null)
for chain in "$tmp_dir/chain202.pem" "$tmp_dir/chain203.pem"; do
  cert_modulus=$("$OPENSSL_BIN" x509 -in "$chain" -noout -modulus)
  [[ "$cert_modulus" == "$key_modulus" ]] || {
    echo "Generated certificate does not match $key" >&2
    exit 1
  }
done

cp "$tmp_dir/chain202.pem" "$tmp_dir/chain203.pem" "$acs_dir/"
chmod 600 "$acs_dir/chain202.pem" "$acs_dir/chain203.pem"

echo "Installed exact CMHS certificate: $cmhs_host ($cmhs_ip)"
echo "Installed exact ACS certificate:  $acs_host ($acs_ip)"
echo "Previous files backed up under:   $backup_dir"
echo "Bootstrap validity window:         2000-01-01 through 2038-01-01 UTC"
