#!/usr/bin/bash
# Test the control and renewal scripts without network or user services.
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'find "$d" -depth -delete' EXIT
export HOME="$d" XDG_RUNTIME_DIR="$d/run"
mkdir -p "$d"/{run,bin,.local/state/blood-os/tailnet,.local/lib/blood-rex/https}
export PATH="$d/bin:/usr/bin:/bin"
cat > "$d/bin/systemctl" <<'EOF'
#!/usr/bin/bash
echo "$*" >> "$HOME/actions"
EOF
chmod +x "$d/bin/systemctl"
cp remote.sh renew.sh "$d/"
cd "$d"
unshare --map-current-user --keep-caps -mn --fork --pid --kill-child bash -eu <<'FIXTURE'
mount -t tmpfs tmpfs /run
mkdir /run/blood-tailnet
mount -t tmpfs tmpfs /etc
touch /etc/blood-rex-host-$UID
echo 'local 100.64.0.1 node.lab.ts.net' >/run/blood-tailnet/owners
base=$HOME/.local/state/blood-os/rex-https
if ./remote.sh enable node.lab.ts.net; then exit 1; fi
if ./remote.sh enable other.lab.ts.net --accept-terms; then exit 1; fi
[[ ! -e actions ]]
./remote.sh enable node.lab.ts.net --accept-terms
grep -qx 'node.lab.ts.net' "$base/approved-name"
grep -q 'start --no-block blood-rex-renew.service' actions
[[ -e $base/start-requested ]]
echo 'local 100.64.0.1 changed.lab.ts.net' >/run/blood-tailnet/owners
if ./renew.sh; then exit 1; fi
./remote.sh status |grep -q renamed
./remote.sh disable
[[ ! -e $base/approved-name && ! -e $base/start-requested ]]
grep -q 'disable --now blood-rex.service' actions
grep -q 'disable --now blood-rex-https.service' actions
grep -q 'disable --now blood-rex-renew.timer' actions
if grep -q blood-tailnet.service actions; then exit 1; fi
echo 'Consent, activation, rename and disable checks passed.'
FIXTURE
