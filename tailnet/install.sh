#!/bin/sh
# Run as the desktop user after building both projects. Only system
# installation commands run under sudo. Never stop or start a VPN here.
set -eu
umask 077
cd "$(dirname "$0")/.."
if [ "$(id -u)" = 0 ]; then
    echo "Run as your desktop user, without sudo." >&2
    exit 2
fi
user=$(id -un)
client=${BTAIL:-../blood-wireguard/.blood/btail}
helper=bin/blood-tailnet
key="$HOME/.local/state/blood-os/tailnet/identity"
dest=/var/lib/blood-tailnet
unit=blood-tailnet.service
if test -e "$HOME/.config/systemd/user/blood-rex.service"; then
    echo "The private Rex service manages this identity. See tailnet/GUIDE.md." >&2
    exit 2
fi
if ! test -x "$client" || ! test -x "$helper"; then
    echo "Build btail and blood_tailnet.main first. See tailnet/GUIDE.md." >&2
    exit 2
fi
if ! test -f "$key" || test -L "$key" || [ "$(stat -c '%u:%a:%s' "$key")" != "$(id -u):600:96" ]; then
    echo "Expected an enrolled, owner-only identity. See tailnet/GUIDE.md." >&2
    exit 2
fi
if ! systemctl is-active --quiet systemd-resolved.service; then
    echo "This installation requires systemd-resolved." >&2
    exit 2
fi
sudo -v
sudo systemd-sysusers --inline 'u blood-tailnet - "Blood OS tailnet" /var/lib/blood-tailnet /usr/bin/nologin'
sudo install -d -m 0700 -o blood-tailnet -g blood-tailnet "$dest"
if sudo test -e "$dest/identity"; then
    if ! sudo cmp -s "$dest/identity" "$key"; then
        echo "A different service identity exists. Leaving it intact." >&2
        exit 1
    fi
else
    # Read the key as the invoking user. The service receives no login token.
    sudo -u blood-tailnet sh -ec '
        umask 077
        set -C
        cat > /var/lib/blood-tailnet/identity
    ' < "$key"
fi
sudo install -Dm755 "$client" /usr/local/bin/btail
sudo install -Dm755 "$helper" /usr/local/bin/blood-tailnet
sudo install -Dm644 "tailnet/$unit" "/etc/systemd/system/$unit"
sudo install -Dm644 tailnet/50-blood-tailnet.rules /etc/polkit-1/rules.d/50-blood-tailnet.rules
sudo usermod -aG blood-tailnet "$user"
sudo systemctl daemon-reload
systemd-analyze verify "/etc/systemd/system/$unit"
echo "Installed. Sign out and back in for group access. No services were started."
