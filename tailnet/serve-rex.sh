#!/usr/bin/bash
# systemd terminates the whole group if either process exits.
set -eu
umask 077
run="$XDG_RUNTIME_DIR/blood-rex"
state="$HOME/.local/state/blood-os/tailnet"
read -r kind address _ < "$run/owners"
[[ $kind == local && $address =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ ]]
./blood-tailnet bridge "$run" "$address" &
adapter=$!
for ((i=0; i<100; i++)); do
    if [[ -S $run/api.sock && -S $run/dial.sock ]]; then break; fi
    kill -0 "$adapter"
    sleep .05
done
[[ -S $run/api.sock && -S $run/dial.sock ]]
mkdir -p "$run/tls"
# A host with HTTPS must never fall back to plaintext if TLS fails.
extra=()
if [[ ${1:-} == --bootstrap-http ]]; then
    extra=(--extra-listen "tailnet://$address:7297")
fi
"$HOME/.local/bin/rex" server run --listen "unix://$run/server.sock" \
    --extra-listen "tailnet-serve://$run/tls/https.sock" \
    "${extra[@]}" --tailscaled-socket "$run/api.sock" \
    --state-dir "$state/rex" --no-fs &
wait -n
exit 1
