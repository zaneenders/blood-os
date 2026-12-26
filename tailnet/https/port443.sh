#!/usr/bin/bash
# Add an interface-scoped redirect without restarting Blood or Rex.
set -euo pipefail
if (( EUID != 0 )); then exec sudo /usr/bin/bash "$0"; fi
rules=/etc/blood-rex-host/input.nft
[[ -f $rules ]]
uid=$(id -u "$(cat /etc/blood-rex-host/user)")
marker="/etc/blood-rex-https-$uid"
if grep -q 'chain rex_https' "$rules"; then
    nft list chain inet blood_rex rex_https >/dev/null
    touch "$marker"
    exit
fi
umask 077
add=$(mktemp)
next=$(mktemp /etc/blood-rex-host/.input.XXXXXX)
trap 'rm -f "$add" "$next"' EXIT
cat > "$add" <<'RULES'

table inet blood_rex {
    chain rex_https {
        type nat hook prerouting priority dstnat; policy accept;
        iifname "blood0" ip daddr 100.64.0.0/10 fib daddr type local tcp dport 443 redirect to :8443
    }
}
RULES
cat "$rules" "$add" > "$next"
nft --check -f "$add"
nft -f "$add"
mv -f "$next" "$rules"
touch "$marker"
