#!/usr/bin/bash
set -euo pipefail
umask 077
lib="$HOME/.local/lib/blood-rex/https"
base="$HOME/.local/state/blood-os/rex-https"
cd "$base"
exec 9>renew.lock
flock -n 9
read -r role ip dns _ < /run/blood-tailnet/owners
[[ $role == local && $dns =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
[[ $(cat approved-name) == "$dns" ]]
install -d -m700 "$base/native"
cert="$base/native/$dns.pem"
# Import a working certificate once. btail validates it before deciding to renew.
if [[ ! -e $cert && -s server.pem ]]; then install -m600 server.pem "$cert"; fi
"$lib/btail" cert "$HOME/.local/state/blood-os/tailnet/identity" "$dns" "$base/native" --accept-terms </dev/null
openssl verify -purpose sslserver -verify_hostname "$dns" -untrusted "$cert" "$cert"
openssl x509 -in "$cert" -noout -checkend 86400
read -r role ip current _ < /run/blood-tailnet/owners
[[ $role == local && $current == "$dns" && $(cat approved-name) == "$dns" ]]
tmp=$(mktemp ./chain.XXXXXXXX)
trap 'rm -f "$tmp"' EXIT
cat "$cert" > "$tmp"
if ! cmp -s "$tmp" server.pem; then
    mv -f "$tmp" server.pem
    openssl x509 -in server.pem -out server.crt
    touch reload-needed
fi
if [[ -e start-requested ]]; then
    systemctl --user enable blood-rex.service blood-rex-https.service
    systemctl --user start blood-rex.service
    if [[ -e reload-needed ]]; then
        systemctl --user restart blood-rex-https.service
        rm reload-needed
    else
        systemctl --user start blood-rex-https.service
    fi
    rm start-requested
elif [[ -e reload-needed ]]; then
    # A scheduled check must never turn remote access back on.
    systemctl --user try-restart blood-rex-https.service
    rm reload-needed
fi
