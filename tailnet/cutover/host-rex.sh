#!/usr/bin/bash
set -eu
run="$XDG_RUNTIME_DIR/blood-rex"
ln -sfnT /run/blood-tailnet/node.sock "$run/node.sock"
until [[ -S $run/node.sock && -e /sys/class/net/blood0 ]]; do sleep 1; done
exec bash ./serve-rex.sh "$@"
