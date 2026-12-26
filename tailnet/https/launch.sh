#!/usr/bin/bash
set -eu
umask 077
run="$XDG_RUNTIME_DIR/blood-rex"
base="$HOME/.local/state/blood-os/rex-https"
cd "$HOME/.local/lib/blood-rex/https"
# The Rex Serve listener independently authorizes the actual client IP
# via the native LocalAPI. Never forward to the trusted local CLI socket.
export REX_JAIL="$run/tls"
export REX_PEM="$base/server.pem"
until [[ -S $REX_JAIL/https.sock && -S $run/node.sock && -s $REX_PEM ]]; do sleep 1; done
read -r ip dns < <("$HOME/.local/lib/blood-rex/btail" local "$XDG_RUNTIME_DIR/blood-rex/node.sock")
[[ $ip =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ $dns =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
openssl x509 -in "$REX_PEM" -noout -checkend 0
openssl x509 -in "$REX_PEM" -noout -checkhost "$dns" | grep -q 'does match'
exec ./bserve blood0 "$run/node.sock" "$REX_PEM" "$REX_JAIL/https.sock"
