#!/usr/bin/bash
# HTTPS-only host tunnel. rex.service owns both listeners, even when offline.
set -eu
umask 077
run="$XDG_RUNTIME_DIR/blood-rex"
personal="$XDG_RUNTIME_DIR/rex"
# Older desktop clients use this path to find the private dial adapter.
ln -sfnT "$personal/server.sock" "$run/server.sock"
# Only the authenticated Serve socket belongs inside the HTTPS proxy jail.
ln -sfnT "$personal/blood-serve" "$run/tls"
for name in owners status; do
    ln -sfnT "/run/blood-tailnet/$name" "$run/$name"
done
# Keep just the local device row. Peer lookups always use the live map.
cache="$HOME/.local/state/blood-os/tailnet/rex-local"
save_local() {
    head -n 1 "$run/owners" > "$cache.next"
    [[ -s $cache.next ]] && mv -fT "$cache.next" "$cache"
}
if [[ ! -s $run/owners && -s $cache ]]; then
    read -r kind address _ < "$cache"
    (until [[ -s $run/owners ]]; do sleep 1; done; save_local) &
else
    until [[ -s $run/owners ]]; do sleep .25; done
    read -r kind address _ < "$run/owners"
    save_local
fi
[[ $kind == local && $address =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ ]]
exec ./blood-tailnet bridge "$run" "$address" "$cache"
