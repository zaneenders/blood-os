#!/usr/bin/bash
set -eu
read -r ip dns < <("$HOME/.local/lib/blood-rex/btail" local "/run/blood-tailnet/node.sock")
[[ $dns =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
[[ ${2%.} == "_acme-challenge.$dns" && $3 =~ ^[a-zA-Z0-9_-]{43}$ ]]
case "$1" in
    present) exec "$HOME/.local/lib/blood-rex/btail" acme-dns \
        "$HOME/.local/state/blood-os/tailnet/identity" "$dns" "$3" ;;
    cleanup) exit 0 ;; # The control server expires temporary proofs.
    *) exit 2 ;;
esac
