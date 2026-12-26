#!/bin/sh
# Upgrade an already migrated host. Never restart a remote shell here.
set -eu
cd "$(dirname "$0")/.."
test "$(id -u)" != 0
test -e "/etc/blood-rex-host-$(id -u)"
systemctl is-active --quiet blood-tailnet.service
systemctl --user is-active --quiet blood-rex.service
lib="$HOME/.local/lib/blood-rex"
host=/usr/local/lib/blood-rex-host
test -x "$host/btail"
test -x "$lib/blood-tailnet"
test -x bin/btail && test -x bin/blood-tailnet || { echo 'Run tailnet/build.sh first.' >&2; exit 2; }
tailnet/https/install.sh
sudo -v
tailnet/https/port443.sh
# Keep the previous binaries outside the live paths for console recovery.
sudo install -d -m700 "$host/previous"
sudo cp -p "$host/btail" "$host/blood-tailnet" "$host/switch.sh" "$host/previous/"
for name in btail blood-tailnet; do
    sudo install -m755 "bin/$name" "$host/$name.next"
    sudo mv -T "$host/$name.next" "$host/$name"
done
sudo install -m755 tailnet/cutover/switch.sh "$host/switch.sh"
install -m700 bin/btail bin/blood-tailnet tailnet/serve-rex.sh tailnet/cutover/host-rex.sh tailnet/network.sh "$lib"
echo 'Installed. Reboot from a local console to activate both binaries.'
