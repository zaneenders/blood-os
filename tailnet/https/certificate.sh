#!/usr/bin/bash
set -eu
umask 077
base="$HOME/.local/state/blood-os/rex-https"
read -r ip dns < <("$HOME/.local/lib/blood-rex/btail" local "$XDG_RUNTIME_DIR/blood-rex/node.sock")
[[ $dns =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
mkdir -p "$base"
cd "$base"
if [[ ! -e server.pem ]]; then
    d=$(mktemp -d ./new.XXXXXXXX)
    trap 'rm -f "$d/key" "$d/cert" "$d/pem"; rmdir "$d"' EXIT
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc -days 180 \
        -subj "/CN=$dns" -addext "subjectAltName=DNS:$dns" \
        -addext 'basicConstraints=critical,CA:FALSE' -addext 'keyUsage=critical,digitalSignature' \
        -addext extendedKeyUsage=serverAuth -keyout "$d/key" -out "$d/cert"
    cat "$d/cert" "$d/key" > "$d/pem"
    ln "$d/pem" server.pem
fi
openssl x509 -in server.pem -out server.crt
if [[ -f approved-name ]]; then
    openssl verify -untrusted server.pem -verify_hostname "$dns" -purpose sslserver server.crt
else
    openssl verify -trusted server.crt -verify_hostname "$dns" -purpose sslserver server.crt
fi
openssl x509 -in server.crt -noout -enddate -fingerprint -sha256
