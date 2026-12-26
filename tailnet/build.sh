#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p bin
(
    cd tailnet/wireguard
    blood pkg fetch --frozen
    blood check
    blood build --frozen --release blood_wireguard.main -o ../../bin/btail
)
blood build --release blood_tailnet.main -o bin/blood-tailnet
# Keep the pinned tunnel separate until the companion certificate CLI is released.
source_dir=${BLOOD_WIREGUARD_SRC:-../blood-wireguard}
if test -f "$source_dir/cmd/btail/cert.blood"; then
    out="$PWD/bin"
    (cd "$source_dir" && blood check &&
        blood build --frozen --release btail.main -o "$out/btail-cert" &&
        blood build --frozen --release bserve.main -o "$out/bserve")
fi
