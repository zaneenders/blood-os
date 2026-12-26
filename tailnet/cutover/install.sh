#!/usr/bin/bash
# Run from the original host (outside the private WireGuard namespace).
set -euo pipefail
export PATH=/usr/bin:/bin
cd "$(dirname "$0")"
if (( EUID != 0 )); then
    [[ -e /sys/class/net/tailscale0 && ! -e /sys/class/net/blood0 ]] || {
        echo 'Use the original host terminal outside the private network.' >&2; exit 2; }
    [[ ${1:-} =~ ^[a-z0-9-]+$ ]] || { echo 'Expected a peer short name.' >&2; exit 2; }
    systemctl --user is-active --quiet blood-rex
    systemctl --user is-enabled --quiet blood-rex
    [[ $(loginctl show-user "$USER" -p Linger --value) == yes ]]
    [[ -S $XDG_RUNTIME_DIR/blood-rex/node.sock ]] || {
        echo 'Upgrade the private Blood Rex service to the socket client before cutover.' >&2; exit 2; }
    ../https/install.sh
    exec sudo -- /usr/bin/bash "$PWD/install.sh" "$1"
fi
[[ ${SUDO_USER:-} =~ ^[a-z_][a-z0-9_-]*$ && $SUDO_UID != 0 && ${1:-} =~ ^[a-z0-9-]+$ ]]
[[ $(id -u "$SUDO_USER") == "$SUDO_UID" ]]
home=$(getent passwd "$SUDO_USER" | cut -d: -f6)
cfg=/etc/blood-rex-host
lib=/usr/local/lib/blood-rex-host
unit=/etc/systemd/system/blood-tailnet.service
identity="$home/.local/state/blood-os/tailnet/identity"
[[ ! -L $identity && $(stat -c '%u:%a:%s' "$identity") == "$SUDO_UID:600:96" ]]
[[ -e /sys/class/net/tailscale0 && ! -e /sys/class/net/blood0 ]]
[[ ! -e /etc/blood-rex-host-$SUDO_UID && ! -e /run/blood-rex-host-$SUDO_UID ]]
for service in tailscaled systemd-resolved; do systemctl is-active --quiet "$service"; done
systemctl is-enabled --quiet tailscaled
if systemctl is-active --quiet blood-host-trial.service blood-host-rollback.service; then exit 2; fi
if systemctl is-active --quiet blood-host-rollback.timer; then
    [[ -e $cfg/managed ]]
    systemctl stop blood-host-rollback.timer
fi
if [[ -e $unit && ! -e $cfg/managed ]]; then echo 'Existing system unit, aborting'; exit 2; fi
if nft list table inet blood_rex >/dev/null 2>&1; then echo 'Existing firewall table, aborting'; exit 2; fi
nft --check --file input.nft
umask 077
install -d -m700 "$cfg"
install -d -m755 "$lib"
if [[ -e $cfg/identity ]]; then
    runuser -u "$SUDO_USER" -- cat "$identity" | cmp -s - "$cfg/identity"
else
    runuser -u "$SUDO_USER" -- cat "$identity" > "$cfg/identity.new"
    [[ $(stat -c %s "$cfg/identity.new") == 96 ]]
    mv "$cfg/identity.new" "$cfg/identity"
fi
printf '%s\n' "$SUDO_USER" > "$cfg/user"
printf '%s\n' "$1" > "$cfg/peer"
install -m600 input.nft "$cfg"
install -m755 "$home/.local/lib/blood-rex/"{blood-tailnet,btail} switch.sh "$lib"
sed "s/@USER@/$SUDO_USER/" host.service > "$cfg/unit"
install -m644 "$cfg/unit" "$unit"
touch "$cfg/managed"
systemctl daemon-reload
systemd-analyze verify "$unit"
systemd-run --unit=blood-host-trial --collect -p RuntimeMaxSec=280 "$lib/switch.sh" trial
echo 'Reconnect to Blood-Air. Automatic rollback in five minutes unless checks pass.'
