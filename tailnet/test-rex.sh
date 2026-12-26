#!/usr/bin/bash
# Real Rex protocol against synthetic addresses, isolated from all live sessions.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
d=$(mktemp -d /tmp/blood-rex-check.XXXXXXXX)
trap 'find "$d" -depth -delete' EXIT
mkdir -p "$d/.local/bin" "$d/.local/state/blood-os/tailnet" "$d/user/blood-rex"
ln -s "$HOME/.local/bin/rex" "$d/.local/bin/rex"
blood build blood_tailnet.fixture.main -o "$d/fixture"
mkdir -p "$d/.local/lib/blood-rex"
cp "${BTAIL:-bin/btail}" "$d/btail"
ln -s "$d/btail" "$d/.local/lib/blood-rex/btail"
cp "${BLOOD_TAILNET:-bin/blood-tailnet}" "$d/blood-tailnet"
cp tailnet/{serve-rex.sh,cutover/host-rex.sh,cutover/bridge-only.sh,cutover/one-rex.sh} "$d/"
if [[ -n ${BSERVE:-} ]]; then
    proxy="$d/.local/lib/blood-rex/https"
    mkdir -p "$proxy"
    cp "$BSERVE" "$proxy/bserve"
    cp tailnet/https/{launch.sh,certificate.sh} "$proxy/"
    # Local fixture traffic arrives via lo even with addresses on blood0.
    sed -i "s/exec .\/bserve blood0/exec .\/bserve lo/" "$proxy/launch.sh"
fi
export HOME="$d" XDG_RUNTIME_DIR="$d/user"
unset REX_SERVER REX_BLOCK REX_CONFIG
cd "$d"
unshare --map-current-user --keep-caps -mn --fork --pid --kill-child bash -eu <<'FIXTURE'
mount -t tmpfs tmpfs /run
mount -t sysfs sysfs /sys
mkdir /run/blood-tailnet
ip link set lo up
ip link add blood0 type dummy
ip address add 100.64.0.1/32 dev blood0
ip address add 100.64.0.2/32 dev blood0
ip link set blood0 up
ip route replace local 100.64.0.1 dev blood0 src 100.64.0.2 table local
socket=/run/blood-tailnet/node.sock
echo initial >scenario
./fixture "$socket" "$PWD/scenario" &
for ((i=0; i<100; i++)); do [[ -S $socket ]] && break; sleep .05; done
./btail status "$socket" | grep -q $'^online\t100.64.0.2\tclient.lab.ts.net$'
./btail resolve "$socket" client | grep -q $'^100.64.0.2\tclient.lab.ts.net$'
./blood-tailnet online-peer "$socket" client | grep -q $'^100.64.0.2\tclient.lab.ts.net$'
./btail whois "$socket" 100.64.0.2 | grep -q '"StableID":"client"'
if [[ ${ONE_REX:-0} == 1 ]]; then
    [[ -d .local/lib/blood-rex/https ]]
    mkdir -p "$XDG_RUNTIME_DIR/rex/blood-serve"
    ./blood-tailnet remember-local "$socket" "$HOME/.local/state/blood-os/tailnet/rex-local"
    mv "$socket" /run/blood-tailnet/pending
    ip link set blood0 down
    systemd-socket-activate --now --fdname=rex.socket -E HOME -E XDG_RUNTIME_DIR -E PATH \
        -l "$XDG_RUNTIME_DIR/rex/server.sock" /usr/bin/bash ./one-rex.sh >server-log 2>&1 &
    sleep .3
    [[ -S $XDG_RUNTIME_DIR/rex/server.sock && ! -S $XDG_RUNTIME_DIR/rex/blood-serve/https.sock ]]
    chmod 600 "$XDG_RUNTIME_DIR/rex/server.sock"
    setpriv --bounding-set=-all --inh-caps=-all --ambient-caps=-all bash ./bridge-only.sh >test-log 2>&1 &
    for ((i=0; i<100; i++)); do
        [[ -S $XDG_RUNTIME_DIR/rex/server.sock && -S $XDG_RUNTIME_DIR/rex/blood-serve/https.sock ]] && break
        sleep .05
    done
    "$HOME/.local/bin/rex" --autostart=false new desktop --shell=none -- /usr/bin/sleep 120 || { cat server-log; exit 1; }
    code=$(curl --silent --max-time 3 --unix-socket "$XDG_RUNTIME_DIR/blood-rex/api.sock" -o /dev/null -w '%{http_code}' 'http://localhost/localapi/v0/whois?addr=100.64.0.2')
    [[ $code == 403 ]]
    echo 'Local terminal ready before the tunnel, peer lookup refused'
    ip link set blood0 up
    mv /run/blood-tailnet/pending "$socket"
else
    mode=()
    if [[ ! -d .local/lib/blood-rex/https ]]; then mode=(--bootstrap-http); fi
    setpriv --bounding-set=-all --inh-caps=-all --ambient-caps=-all bash ./host-rex.sh "${mode[@]}" >test-log 2>&1 &
fi
for ((i=0; i<80; i++)); do
    [[ -S $XDG_RUNTIME_DIR/blood-rex/server.sock && -S $XDG_RUNTIME_DIR/blood-rex/api.sock ]] && break
    sleep .05
done
endpoint=http://100.64.0.1:7297
check() {
    "$HOME/.local/bin/rex" -S "$endpoint" --timeout 3s server status
}
if [[ -d .local/lib/blood-rex/https ]]; then
    [[ -S $XDG_RUNTIME_DIR/blood-rex/tls/https.sock ]]
    [[ -z $(ss -Hntl 'sport = :7297') ]]
    if check >status 2>&1; then exit 1; fi
    echo '100.64.0.1 here.lab.ts.net' > ./hosts
    mount --bind ./hosts /etc/hosts
    ip route replace local 100.64.0.1 dev lo src 100.64.0.2 table local
    bash .local/lib/blood-rex/https/certificate.sh >/dev/null
    bash .local/lib/blood-rex/https/launch.sh &
    endpoint=https://here.lab.ts.net:8443
    export SSL_CERT_FILE="$HOME/.local/state/blood-os/rex-https/server.crt"
    for ((i=0; i<60; i++)); do
        ss -Hntl 'sport = :8443' | grep -q 8443 && break
        sleep .05
    done
    check > status
    grep -q 'owner over tailscale via tailnet-serve' status
    if [[ ${ONE_REX:-0} == 1 ]]; then
        rex="$HOME/.local/bin/rex"
        "$rex" --autostart=false ls --json >local-sessions
        "$rex" --autostart=false -S "$XDG_RUNTIME_DIR/blood-rex/server.sock" ls --json | cmp - local-sessions
        "$rex" -S "$endpoint" ls --json | cmp - local-sessions
        "$rex" -S "$endpoint" window new remote -s desktop --shell=none -- /usr/bin/sleep 120
        "$rex" --autostart=false window ls -s desktop | grep -q remote
        echo 'Desktop, CLI and authenticated HTTPS share one session'
    fi
    denied() {
        code=$(curl --cacert "$SSL_CERT_FILE" -sS --max-time 3 -o /dev/null -w '%{http_code}' \
            -H 'Upgrade: websocket' -H 'Connection: Upgrade' -H 'Sec-WebSocket-Version: 13' \
            -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' "$@" "$endpoint/api/control")
        test "$code" = 403
    }
    denied -H 'Origin: https://evil.example'
    ip addr add 100.64.0.3/32 dev lo
    ip route replace local 100.64.0.1 dev lo src 100.64.0.3 table local
    denied -H 'X-Forwarded-For: 100.64.0.2' -H 'Tailscale-User-Login: owner'
    ip route replace local 100.64.0.1 dev lo src 100.64.0.2 table local
    [[ -z $(ss -Hntl 'sport = :7297') ]]
    echo 'Rex HTTPS authentication, closed HTTP port, origin and forged header checks passed'
else
    check > status
    grep -q 'owner over tailscale' status
fi
echo new-device >scenario
check > status
for scenario in foreign changed-local expired; do
    echo "$scenario" >scenario
    if check > status 2>&1; then exit 1; fi
    grep -q '403' status
done
echo 'New same-owner device accepted, changed identities and expired peers denied'
echo initial >scenario
mv "$socket" /run/blood-tailnet/saved
if check > status 2>&1; then exit 1; fi
grep -q '403' status
mv /run/blood-tailnet/saved "$socket"
check > status
ip address del 100.64.0.1/32 dev blood0
code=$(curl --silent --max-time 3 --unix-socket "$XDG_RUNTIME_DIR/blood-rex/api.sock" -o /dev/null -w '%{http_code}' http://localhost/localapi/v0/status)
test "$code" = 403
echo 'Rex authentication, map withdrawal, restoration and interface loss passed'
FIXTURE
