#!/bin/sh
# Build the upstream program with its own TLS lock. The OS lock pins both
# the node and its socket client, even with an unclean sibling checkout.
set -eu
cd "$(dirname "$0")/.."
mkdir -p bin
out=$PWD/bin
tmp=$(mktemp -d "$out/.tailnet.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
repository=https://github.com/zaneenders/blood-wireguard.git
locked_revision() {
    awk -v package="\"$1\"" '
        $1 == "name:" { found = ($2 == package) }
        found && $1 == "commit:" { gsub(/"/, "", $2); print $2; exit }
    ' package.lock
}
revision=$(locked_revision meshapi)
if ! printf '%s\n' "$revision" | grep -Eq '^[a-f0-9]{40}$' || [ "$revision" != "$(locked_revision meshlocal)" ]; then
    echo 'Pin meshapi and meshlocal to the same WireGuard commit and run blood pkg lock.' >&2
    exit 2
fi
blood pkg fetch --frozen
source_dir=${BLOOD_WIREGUARD_SRC:-../blood-wireguard}
if ! git -C "$source_dir" cat-file -e "$revision^{commit}" 2>/dev/null; then
    source_dir="$tmp/repo"
    git init -q --bare "$source_dir"
    git -C "$source_dir" fetch --quiet --depth=1 "$repository" "$revision"
fi
mkdir "$tmp/upstream"
git -C "$source_dir" archive -o "$tmp/node.tar" "$revision" workspace.blood package.lock pkg cmd tests examples
tar -xf "$tmp/node.tar" -C "$tmp/upstream"
(
    cd "$tmp/upstream"
    blood pkg fetch --frozen
    blood check btail
    blood build --frozen --release btail.main -o "$tmp/btail"
)
blood build --release blood_tailnet.main -o "$tmp/blood-tailnet"
blood build --release bserve.main -o "$tmp/bserve"
for tool in btail blood-tailnet bserve; do mv -f "$tmp/$tool" "$out/$tool"; done
