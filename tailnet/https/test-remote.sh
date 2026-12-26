#!/usr/bin/bash
# Test the control and renewal scripts without network or user services.
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'find "$d" -depth -delete' EXIT
blood build blood_tailnet.fixture.main -o "$d/fixture"
export HOME="$d" XDG_RUNTIME_DIR="$d/run"
mkdir -p "$d"/{run,bin,.local/state/blood-os/tailnet,.local/lib/blood-rex/https}
cp ../../bin/btail "$d/.local/lib/blood-rex/"
cp ../../bin/blood-tailnet "$d/"
export PATH="$d/bin:/usr/bin:/bin"
cat > "$d/bin/systemctl" <<'EOF'
#!/usr/bin/bash
echo "$*" >> "$HOME/actions"
if [[ " $* " == *' show -p LoadState '* ]]; then
    printf 'LoadState=loaded\nActiveState=active\nExecMainStatus=0\n'
fi
EOF
chmod +x "$d/bin/systemctl"
cp remote.sh "$d/.local/lib/blood-rex/https/"
cp renew.sh "$d/"
cd "$d"
unshare --map-current-user --keep-caps -mn --fork --pid --kill-child bash -euo pipefail <<'FIXTURE'
mount -t tmpfs tmpfs /run
mkdir /run/blood-tailnet
mount -t tmpfs tmpfs /etc
mount --bind "$HOME/bin/systemctl" /usr/bin/systemctl
echo initial >scenario
./fixture /run/blood-tailnet/node.sock "$PWD/scenario" &
for ((i=0; i<100; i++)); do [[ -S /run/blood-tailnet/node.sock ]] && break; sleep .05; done
# The desktop sends identical requests in all three deployments.
status=/run/blood-tailnet/status
./.local/lib/blood-rex/btail status /run/blood-tailnet/node.sock > "$status"
./blood-tailnet desktop-status | cmp - "$status"
./blood-tailnet desktop-start
grep -qx -- '--no-ask-password --no-block start blood-tailnet.service' actions
mkdir -p .config/systemd/user "$XDG_RUNTIME_DIR/blood-rex"
touch .config/systemd/user/blood-rex.service
ln -s /run/blood-tailnet/node.sock "$XDG_RUNTIME_DIR/blood-rex/node.sock"
mv "$status" expected
./blood-tailnet desktop-status | cmp - expected
./blood-tailnet desktop-stop
grep -qx -- '--user --no-block stop blood-rex.service' actions
mv expected "$status"
touch /etc/blood-rex-host-$UID
./blood-tailnet desktop-status | grep -qx $'remote\toff\t8443\t-'
./blood-tailnet desktop-stop
grep -qx -- '--no-ask-password --no-block stop blood-tailnet.service' actions
rm actions
echo 'Standalone, private and host desktop controls passed.'
base=$HOME/.local/state/blood-os/rex-https
if ./blood-tailnet remote enable here.lab.ts.net; then exit 1; fi
if ./blood-tailnet remote enable other.lab.ts.net --accept-terms; then exit 1; fi
[[ ! -e actions ]]
./blood-tailnet remote enable here.lab.ts.net --accept-terms
grep -qx 'here.lab.ts.net' "$base/approved-name"
grep -q 'start --no-block blood-rex-renew.service' actions
[[ -e $base/start-requested ]]
echo renamed >scenario
if ./renew.sh; then exit 1; fi
./blood-tailnet remote status |grep -q renamed
./blood-tailnet remote disable
[[ ! -e $base/approved-name && ! -e $base/start-requested ]]
grep -q 'disable --now blood-rex.service' actions
grep -q 'disable --now blood-rex-https.service' actions
grep -q 'disable --now blood-rex-renew.timer' actions
if grep -q blood-tailnet.service actions; then exit 1; fi
echo 'Consent, activation, rename and disable checks passed.'
FIXTURE
