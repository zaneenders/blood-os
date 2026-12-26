#!/usr/bin/bash
# Offline import, expiry checks and explicit consent.
set -euo pipefail
umask 077
cd "$(dirname "$0")/../.."
d=$(mktemp -d)
trap 'find "$d" -depth -delete' EXIT
client=${BTAIL_CERT:-bin/btail-cert}
touch "$d/test-identity"
name=node.test.ts.net
openssl req -new -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc \
    -keyout "$d/key" -out "$d/cert" -days 90 -subj "/CN=$name" \
    -addext "subjectAltName=DNS:$name" -addext extendedKeyUsage=serverAuth
cat "$d/cert" "$d/key" >"$d/$name.pem"
export SSL_CERT_FILE="$d/cert"
unshare --map-current-user --keep-caps -n "$client" cert "$d/test-identity" "$name" "$d" --accept-terms | grep -q 'Certificate current'
if "$client" cert "$d/test-identity" "$name" "$d" 2>/dev/null; then exit 1; fi
echo "Offline import and consent checks passed."
