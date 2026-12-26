#!/bin/sh
# Upgrade an already migrated host. Never restart a remote shell here.
set -eu
cd "$(dirname "$0")/.."
test "$(id -u)" != 0
test -e "/etc/blood-rex-host-$(id -u)"
systemctl is-active --quiet blood-tailnet.service
systemctl --user is-active --quiet blood-rex.service
host=/usr/local/lib/blood-rex-host
unit=/etc/systemd/system/blood-tailnet.service
test -x "$host/btail"
test -x "$HOME/.local/lib/blood-rex/blood-tailnet"
test -x bin/btail && test -x bin/blood-tailnet || { echo 'Run tailnet/build.sh first.' >&2; exit 2; }
# Preserve local hardening and change only the managed ExecStart. Reject a
# custom command before staging any binaries that require the new socket.
old="ExecStart=$host/btail up blood0 /run/blood-tailnet/identity blood-os --desktop /run/blood-tailnet"
new=$(grep '^ExecStart=' tailnet/cutover/host.service)
current=$(grep '^ExecStart=' "$unit")
if [ "$current" != "$old" ] && [ "$current" != "$new" ]; then
    echo 'Custom tunnel command. Review tailnet/cutover/host.service before upgrading.' >&2
    exit 2
fi
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
sed "s|^ExecStart=.*|$new|" "$unit" > "$stage/blood-tailnet.service"
systemd-analyze verify "$stage/blood-tailnet.service"
tailnet/https/install.sh
sudo -v
tailnet/https/port443.sh
# Keep the previous binaries outside the live paths for console recovery.
sudo install -d -m700 "$host/previous"
sudo cp -p "$host/btail" "$host/blood-tailnet" "$host/switch.sh" "$unit" "$host/previous/"
for name in btail blood-tailnet; do
    sudo install -m755 "bin/$name" "$host/$name.next"
    sudo mv -T "$host/$name.next" "$host/$name"
done
sudo install -m755 tailnet/cutover/switch.sh "$host/switch.sh"
if [ "$current" != "$new" ]; then
    sudo install -m644 "$stage/blood-tailnet.service" "$unit.next"
    sudo mv -T "$unit.next" "$unit"
    sudo systemctl daemon-reload
fi
echo 'Installed. Reboot from a local console to activate both binaries.'
