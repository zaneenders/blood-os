#!/usr/bin/bash
# Stage both halves together for the next user-manager start. Do not restart
# either server here, as the caller may be running in one of its terminals.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
lib="$HOME/.local/lib/blood-rex"
units="$HOME/.config/systemd/user"
[[ $UID != 0 && -e /etc/blood-rex-host-$UID && -e /etc/blood-rex-https-only-$UID ]]
[[ -x $HOME/.local/bin/rex && -x $lib/blood-tailnet && -x /usr/bin/curl ]]
[[ -x ../../bin/blood-tailnet ]]
[[ -S /run/blood-tailnet/node.sock ]] || {
    echo 'Upgrade the host tunnel with tailnet/upgrade-host.sh and reboot first.' >&2; exit 2; }
for unit in rex.socket rex.service blood-rex.service blood-rex-https.service; do
    systemctl --user is-enabled --quiet "$unit"
done
install -d -m700 "$units/blood-rex.service.d" "$units/rex.service.d"
install -m700 ../../bin/blood-tailnet "$lib/blood-tailnet.next"
mv -fT "$lib/blood-tailnet.next" "$lib/blood-tailnet"
cache="$HOME/.local/state/blood-os/tailnet/rex-local"
"$lib/blood-tailnet" remember-local /run/blood-tailnet/node.sock "$cache"
for name in one-rex.sh bridge-only.sh; do
    install -m700 "$name" "$lib/$name.next"
    mv -fT "$lib/$name.next" "$lib/$name"
done
install -m600 one-rex.conf "$units/rex.service.d/zzz-one-rex.conf"
install -m600 bridge-only.conf "$units/blood-rex.service.d/bridge-only.conf"
systemd-analyze --user verify rex.service rex.socket blood-rex.service blood-rex-https.service
systemctl --user daemon-reload
echo 'One Rex server staged. Save work before rebooting. Existing sessions are still running.'
