#!/bin/sh
# Shell only coordinates the namespace and bind mounts. Blood owns the
# control fixture, tunnel, peer checks and sampling loop.
set -eu
if [ "$#" -ne 4 ]; then
    echo 'usage: soak-local.sh WIREGUARD_BIN_DIR CONTROL MINUTES CSV' >&2
    exit 2
fi
: "${BLOOD_TAILNET:=/usr/local/bin/blood-tailnet}"
exec unshare -Urnmpf --mount-proc sh -ec '
    mount -t tmpfs tmpfs /run
    exec "$1/interop" --tailnet-probe "$2" "$1/btail" "$1/tailcheck" \
        unshare -m sh -ec "$5" probe "$6" "$3" "$4"
' fixture "$@" '
    # Some systems link resolv.conf into the private /run.
    if [ ! -e /etc/resolv.conf ]; then
        case "$(readlink /etc/resolv.conf)" in
            /run/systemd/resolve/*|../run/systemd/resolve/*)
                mkdir -p /run/systemd/resolve
                touch /etc/resolv.conf ;;
            *) exit 2 ;;
        esac
    fi
    printf "nameserver 100.100.100.100\noptions timeout:2 attempts:1\n" > /run/test-dns
    mount --bind /run/test-dns /etc/resolv.conf
    exec "$1" soak stock-test 100.64.0.1 "$2" "$3"
' "$BLOOD_TAILNET"
