#!/usr/bin/bash
# Runs detached under the system manager. No dependencies on the login shell.
set -euo pipefail
export PATH=/usr/bin:/bin
lib=/usr/local/lib/blood-rex-host
cfg=/etc/blood-rex-host
user=$(cat "$cfg/user")
uid=$(id -u "$user")
home=$(getent passwd "$user" | cut -d: -f6)
run=/run/user/$uid
runtime=/run/blood-rex-host-$uid
persistent=/etc/blood-rex-host-$uid
as_user() {
    timeout 18 runuser -u "$user" -- env -i HOME="$home" USER="$user" PATH="$home/.local/bin:/usr/bin:/bin" XDG_RUNTIME_DIR="$run" "$@"
}
manager() { as_user /usr/bin/systemctl --user "$@"; }
mac() {
    as_user "$home/.local/bin/rex" --autostart=false -S "$run/blood-rex/server.sock" client ls --json |
        as_user "$lib/blood-tailnet" check-mac "$@"
}
restore() {
    rm -f "/etc/blood-rex-https-$uid"
    echo 'Restoring stock Tailscale and private Blood Rex'
    systemctl stop blood-host-rollback.timer || :
    systemctl stop blood-tailnet.service || :
    systemctl disable blood-tailnet.service || :
    systemctl enable --now tailscaled.service
    for file in "$runtime" "$persistent"; do
        if [[ -e $file ]]; then unlink "$file"; fi
    done
    manager restart blood-rex.service
    echo 'Original services restarted'
}
probe() {
    systemctl is-active --quiet blood-tailnet.service &&
        ! systemctl is-active --quiet tailscaled.service &&
        [[ ! -e /sys/class/net/tailscale0 ]] &&
        ip route get "$ip" | grep -q ' dev blood0 ' &&
        ip route get 100.100.100.100 | grep -q ' dev blood0 ' &&
        timeout 10 resolvectl query -4 -i blood0 "$fqdn" | grep -Fq " $ip " &&
        timeout 10 getent ahostsv4 "$fqdn" | awk -v ip="$ip" '$1==ip {ok=1} END {exit !ok}' &&
        ping -n -q -I blood0 -c 1 -W 5 "$ip" >/dev/null &&
        as_user "$home/.local/bin/rex" --timeout 8s -S "https://$fqdn" ls >/dev/null
}
case "${1:-}" in
    rollback)
        systemctl stop blood-host-trial.service || :
        restore
        exit ;;
    trial) ;;
    *) exit 2 ;;
esac
[[ ! -e $persistent && ! -e $runtime ]]
systemctl is-active --quiet tailscaled
manager is-active --quiet blood-rex
mac_id=$(mac)
[[ $mac_id =~ ^[a-zA-Z0-9_-]+$ ]]
peer=$(cat "$cfg/peer")
read -r ip fqdn < <(as_user awk -v peer="$peer" '$1=="online" && index($3,peer ".")==1 {print $2,$3; exit}' "$run/blood-rex/status")
[[ $ip =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ && $fqdn =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
as_user "$home/.local/bin/rex" --timeout 8s -S "https://$fqdn" ls >/dev/null
echo 'Preflight passed. Arming independent rollback.'
systemd-run --collect --unit=blood-host-rollback --on-active=5min --timer-property=AccuracySec=1s "$lib/switch.sh" rollback
trap 'systemctl start --no-block blood-host-rollback.service || true' ERR
touch "$runtime"
manager stop blood-rex
systemctl stop tailscaled
systemctl start blood-tailnet
systemctl is-active --quiet blood-tailnet
manager start blood-rex
resolvectl flush-caches
echo 'Waiting for host DNS, peer connectivity and the same Mac app to reconnect'
deadline=$((SECONDS+200))
until probe && mac "$mac_id" >/dev/null; do
    if (( SECONDS >= deadline )); then echo 'Checks timed out'; false; fi
    sleep 4
done
sleep 5
probe
mac "$mac_id" >/dev/null
touch "$persistent"
if nft list chain inet blood_rex rex_https >/dev/null 2>&1; then touch "/etc/blood-rex-https-$uid"; fi
systemctl enable blood-tailnet
systemctl disable tailscaled
systemctl stop blood-host-rollback.timer
trap - ERR
unlink "$runtime"
echo 'Host cutover passed. Stock Tailscale is installed and disabled.'
