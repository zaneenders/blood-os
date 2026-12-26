#!/usr/bin/bash
# Control the host-mode Rex service independently of the system tunnel.
set -euo pipefail
umask 077
base="$HOME/.local/state/blood-os/rex-https"
run="$XDG_RUNTIME_DIR/blood-rex"
[[ -e /etc/blood-rex-host-$UID ]]
manager() { systemctl --user "$@"; }
if [[ $1 == disable ]]; then
    # Stop renewal before it can restart a disabled listener.
    manager disable --now blood-rex-renew.timer
    manager stop blood-rex-renew.service
    manager disable --now blood-rex-https.service
    rm -f "$base/approved-name" "$base/start-requested"
    manager disable --now blood-rex.service
    exit
fi
read -r ip dns < <("$HOME/.local/lib/blood-rex/btail" local "/run/blood-tailnet/node.sock")
[[ $dns =~ ^[a-z0-9-]+\.[a-z0-9-]+\.ts\.net$ ]]
case "$1" in
    enable)
        # A changed name needs a fresh confirmation, even across a reconnect.
        [[ ${2:-} == "$dns" && ${3:-} == --accept-terms ]]
        mkdir -p "$base"
        exec 9>"$base/renew.lock"
        flock -n 9
        tmp=$(mktemp "$base/.name.XXXXXXXX")
        printf '%s\n' "$dns" > "$tmp"
        mv -f "$tmp" "$base/approved-name"
        touch "$base/start-requested"
        exec 9>&-
        manager enable blood-rex-renew.timer
        manager start blood-rex-renew.timer
        manager start --no-block blood-rex-renew.service
        ;;
    status)
        port=8443
        [[ ! -e /etc/blood-rex-https-$UID ]] || port=443
        state=off
        expiry=-
        if manager is-active --quiet blood-rex.service && [[ ! -e $base/https-only && ! -e /etc/blood-rex-https-only-$UID ]] &&
            ss -Hntl 'sport = :7297' | grep -Fq "$ip:7297"; then state=http; fi
        if [[ -s $base/approved-name ]]; then
            state=failed
            if [[ $(cat "$base/approved-name") != "$dns" ]]; then state=renamed
            elif manager show --property=ActiveState --value blood-rex-renew.service | grep -qx activating; then state=pending
            elif [[ -S $run/tls/https.sock && -s $base/server.pem ]] &&
                manager is-active --quiet blood-rex-https.service &&
                ss -Hntl 'sport = :8443' | grep -Fq "$ip%blood0:8443" &&
                openssl verify -purpose sslserver -verify_hostname "$dns" -untrusted "$base/server.pem" "$base/server.pem" >/dev/null 2>&1; then
                expiry=$(openssl x509 -in "$base/server.pem" -noout -enddate -dateopt iso_8601 | cut -c10-19)
                state=ready
                if ! manager is-active --quiet blood-rex-renew.timer || manager is-failed --quiet blood-rex-renew.service; then state=warning; fi
            fi
        fi
        printf 'remote\t%s\t%s\t%s\n' "$state" "$port" "$expiry"
        ;;
    *) exit 2 ;;
esac
