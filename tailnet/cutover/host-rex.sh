#!/usr/bin/bash
set -eu
run="$XDG_RUNTIME_DIR/blood-rex"
for name in owners status; do
    ln -sfn "/run/blood-tailnet/$name" "$run/$name"
done
until [[ -s $run/owners && -s $run/status && -e /sys/class/net/blood0 ]]; do sleep 1; done
exec bash ./serve-rex.sh "$@"
