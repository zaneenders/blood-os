#!/usr/bin/bash
# Only offer removal after an independent, successful boot and a live Mac connection.
set -euo pipefail
cd "$(dirname "$0")"
[[ ${1:-} =~ ^[a-z0-9-]+$ && $# -le 2 && ( $# == 1 || $2 == --remove ) ]] || {
    echo 'usage: verify.sh PEER [--remove]' >&2
    exit 2
}
state=$HOME/.local/state/blood-os/tailnet
run=$XDG_RUNTIME_DIR/blood-rex
trap 'echo "Verification failed at line $LINENO. Stock package unchanged." >&2' ERR
systemctl is-active --quiet blood-tailnet
systemctl is-enabled --quiet blood-tailnet
systemctl --user is-active --quiet blood-rex
systemctl --user is-enabled --quiet blood-rex
[[ -e /sys/class/net/blood0 && ! -e /sys/class/net/tailscale0 && -e /etc/blood-rex-host-$UID ]]
if systemctl is-active --quiet tailscaled || systemctl is-enabled --quiet tailscaled 2>/dev/null; then
    echo 'Stock service still active or enabled.' >&2
    exit 1
fi
read -r ip fqdn < <(awk -v peer="$1" '$1=="online" && index($3,peer ".")==1 {print $2,$3; exit}' /run/blood-tailnet/status)
[[ $ip =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ && $fqdn =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
ip route get 100.100.100.100 | grep -q ' dev blood0 '
getent ahostsv4 "$1" | awk -v ip="$ip" '$1==ip {ok=1} END {exit !ok}'
"$HOME/.local/lib/blood-rex/blood-tailnet" soak "$fqdn" "$ip" 0 "$run/verify.csv"
echo 'Route, MagicDNS and peer ping passed.'
"$HOME/.local/bin/rex" --timeout 8s -S "https://$fqdn" ls >/dev/null
"$HOME/.local/bin/rex" --autostart=false -S "$run/server.sock" client ls --json | "$HOME/.local/lib/blood-rex/blood-tailnet" check-mac >/dev/null
echo 'Inbound Mac and outbound Rex checks passed.'
[[ -s $state/cutover-boot ]]
if cmp -s "$state/cutover-boot" /proc/sys/kernel/random/boot_id; then
    echo 'Still on the original boot. Reboot before removing Tailscale.' >&2
    exit 1
fi
echo 'Verified on a new boot.'
if [[ ${2:-} == --remove ]]; then
    trap - ERR
    sudo /usr/bin/pacman -R tailscale
fi
