#!/usr/bin/bash
# Install as the Rex user. No network changes or certificate requests here.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
lib="$HOME/.local/lib/blood-rex"
dest="$lib/https"
units="$HOME/.config/systemd/user"
[[ $UID != 0 && -x $lib/blood-tailnet ]]
proxy=${BSERVE:-../../bin/bserve}
client=${BTAIL_CERT:-../../bin/btail-cert}
for file in "$proxy" "$client" /usr/bin/openssl /usr/bin/curl; do
    [[ -x $file ]] || { echo "Missing $file. Build the companion tools first." >&2; exit 2; }
done
"$client" --help 2>&1 | grep -q "btail cert IDENTITY FQDN PRIVATE_DIR --accept-terms"
install -d -m700 "$dest" "$HOME/.local/state/blood-os/rex-https"
mkdir -p "$units"
stage() {
    if [[ ! $1 -ef $2 ]]; then
        install -m700 "$1" "$2.next"
        mv -fT "$2.next" "$2"
    fi
}
stage "$proxy" "$dest/bserve"
stage "$client" "$dest/btail"
for file in remote.sh renew.sh launch.sh; do stage "$file" "$dest/$file"; done
stage ../cutover/host-rex.sh "$lib/host-rex.sh"
stage ../network.sh "$lib/network.sh"
stage ../serve-rex.sh "$lib/serve-rex.sh"
for file in blood-rex-*.service blood-rex-*.timer; do install -m600 "$file" "$units/"; done
systemctl --user daemon-reload
