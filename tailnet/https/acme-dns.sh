#!/usr/bin/bash
set -eu
read -r role ip dns _ < /run/blood-tailnet/owners
[[ $role == local && $dns =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
[[ ${2%.} == "_acme-challenge.$dns" && $3 =~ ^[a-zA-Z0-9_-]{43}$ ]]
case "$1" in
    present) exec "$HOME/.local/lib/blood-rex/https/btail" acme-dns \
        "$HOME/.local/state/blood-os/tailnet/identity" "$dns" "$3" ;;
    cleanup) exit 0 ;; # The control server expires temporary proofs.
    *) exit 2 ;;
esac
