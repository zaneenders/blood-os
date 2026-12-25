#!/bin/sh
# Install without restarting a running terminal service.
set -eu
umask 077
cd "$(dirname "$0")/.."
test "$(id -u)" != 0
state="$HOME/.local/state/blood-os/tailnet"
lib="$HOME/.local/lib/blood-rex"
units="$HOME/.config/systemd/user"
client=${BTAIL:-../blood-wireguard/.blood/btail}
slirp=${SLIRP4NETNS:-$(command -v slirp4netns || true)}
for file in "$client" bin/blood-tailnet "$HOME/.local/bin/rex" "$slirp"; do
    test -x "$file" || { echo "Missing executable: $file (see tailnet/GUIDE.md)" >&2; exit 2; }
done
for tool in node setpriv unshare flock ip systemctl; do command -v "$tool" >/dev/null; done
test "$(readlink -f /etc/resolv.conf)" = /run/systemd/resolve/stub-resolv.conf
test ! -L "$state/identity" && test "$(stat -c '%u:%a:%s' "$state/identity")" = "$(id -u):600:96" || exit 2
test -s "$state/rex-access.json" || { echo "Configure rex-access.json first." >&2; exit 2; }
if systemctl is-active --quiet blood-tailnet.service || systemctl is-enabled --quiet blood-tailnet.service 2>/dev/null; then
    echo "The system service already manages this identity." >&2
    exit 2
fi
install -d -m700 "$lib" "$lib/lib"
install -m700 "$client" "$lib/btail"
install -m700 "$slirp" "$lib/slirp4netns"
if test -n "${SLIRP_LIB:-}"; then install -m700 "$SLIRP_LIB" "$lib/lib/libslirp.so.0"; fi
install -m700 bin/blood-tailnet tailnet/network.sh tailnet/rex.cjs tailnet/dial.cjs "$lib"
install -Dm600 tailnet/blood-rex.service "$units/blood-rex.service"
systemctl --user daemon-reload
systemctl --user enable --now blood-rex.service
