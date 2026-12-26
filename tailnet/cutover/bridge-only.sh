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
ln -sfnT /run/blood-tailnet/node.sock "$run/node.sock"
# The bridge can identify itself at startup using its saved local record.
# Only a live node can answer a peer lookup.
cache="$HOME/.local/state/blood-os/tailnet/rex-local"
until [[ -S $run/node.sock || -s $cache ]]; do sleep .25; done
exec ./blood-tailnet bridge "$run" "" "$cache"
