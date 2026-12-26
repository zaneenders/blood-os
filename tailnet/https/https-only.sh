#!/usr/bin/bash
# Close the legacy listener immediately without stopping the live Rex server.
set -euo pipefail
export PATH=/usr/bin:/bin
if (( EUID != 0 )); then
    [[ -e /etc/blood-rex-https-$UID ]]
    "$HOME/.local/lib/blood-rex/https/remote.sh" status | grep -q $'^remote\tready\t443\t'
    exec sudo /usr/bin/bash "$0"
fi
cfg=/etc/blood-rex-host
uid=$(id -u "$(cat "$cfg/user")")
[[ -e /etc/blood-rex-host-$uid && -e /etc/blood-rex-https-$uid ]]
nft list chain inet blood_rex rex_https >/dev/null
rules=$cfg/input.nft
umask 077
next=$(mktemp "$cfg/.https-only.XXXXXXXX")
trap 'if [[ -f $next ]]; then unlink "$next"; fi' EXIT
rule='iifname "blood0" ip daddr 100.64.0.0/10 tcp dport 7297 reject with tcp reset'
if ! grep -Fq "$rule" "$rules"; then
    cat "$rules" >"$next"
    printf '\nadd rule inet blood_rex input %s\n' "$rule" >>"$next"
    nft --check -f "$next"
    mv -fT "$next" "$rules"
fi
if ! nft list chain inet blood_rex input | grep -q 'tcp dport 7297 reject'; then
    nft "add rule inet blood_rex input $rule"
fi
touch "/etc/blood-rex-https-only-$uid"
echo 'Rex HTTP blocked on blood0. HTTPS stayed online.'
