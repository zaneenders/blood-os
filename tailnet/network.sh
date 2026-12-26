#!/usr/bin/bash
# systemd owns the entire process group, including the private namespace.
set -eu
state="$HOME/.local/state/blood-os/tailnet"
run="$XDG_RUNTIME_DIR/blood-rex"
if [[ -e /run/blood-rex-host-$UID || -e /etc/blood-rex-host-$UID ]]; then
    if [[ -e /etc/blood-rex-https-only-$UID || -e $HOME/.local/state/blood-os/rex-https/https-only ]]; then
        exec bash ./host-rex.sh
    fi
    exec bash ./host-rex.sh --bootstrap-http
fi
if [[ ${1:-} != inside ]]; then
    [[ $(stat -c '%u:%a:%s' "$state/identity") == "$UID:600:96" ]] || exit 2
    exec 9<"$state/identity"
    flock -n 9 || exit 2
    unshare --map-current-user --keep-caps -nm bash ./network.sh inside 9<&- &
    ns=$!
    for ((i=0; i<100; i++)); do
        [[ -e $run/ready ]] && break
        sleep .05
    done
    [[ -e $run/ready ]]
    LD_LIBRARY_PATH="$PWD/lib" ./slirp4netns --configure --disable-host-loopback --mtu=1500 "$ns" tap0 9<&- &
    wait -n
    exit 1
fi

mount -t sysfs sysfs /sys
# Keep the host's runtime sockets available, but isolate resolver state.
mount -t tmpfs tmpfs /run/systemd/resolve
echo 'nameserver 10.0.2.3' > /run/systemd/resolve/stub-resolv.conf
touch "$run/ready"
for ((i=0; i<150; i++)); do
    if ip route show default | grep -q 'dev tap0'; then break; fi
    sleep .1
done
ip route show default | grep -q 'dev tap0'
echo 1 > /proc/sys/net/ipv4/conf/tap0/rp_filter
# Never send missing peer routes through the host's default gateway.
ip route add unreachable 100.64.0.0/10
ip -6 route add unreachable fd7a:115c:a1e0::/48
./btail up blood0 "$state/identity" blood-os --magic-dns --api "$run/node.sock" &
tunnel=$!
for ((i=0; i<900; i++)); do
    if [[ -S $run/node.sock ]]; then break; fi
    if ! kill -0 "$tunnel"; then wait "$tunnel"; exit 1; fi
    sleep .1
done
[[ -S $run/node.sock ]]
setpriv --bounding-set=-all --inh-caps=-all --ambient-caps=-all bash ./serve-rex.sh --bootstrap-http &
wait -n
exit 1
