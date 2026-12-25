# Blood OS tailnet

**Experimental.** Try this on a Linux test machine with a local console. The service manages a system-wide tunnel. A disconnect affects all users and can interrupt remote shells. Keep an independent way back in. Stock Tailscale and Blood must not own the same routes. The service skips startup when it sees `tailscale0`. It never stops the stock daemon. Check for other overlapping routes or custom interface names yourself.

## Build and enroll once

Use systemd 254 or newer, systemd-resolved, polkit, a Linux TUN device, Blood 0.0.21 and a sibling [blood-wireguard](https://github.com/zaneenders/blood-wireguard) checkout with desktop support. From a prepared Blood OS workspace, run as the desktop user.

```sh
(cd ../blood-wireguard && blood pkg fetch && blood build --release btail.main -o .blood/btail)
blood build --release blood_tailnet.main -o bin/blood-tailnet
blood build --release desktop.main -o bin/blood-os
umask 077
dir="$HOME/.local/state/blood-os/tailnet"
mkdir -p -m 700 "$dir"
btail=../blood-wireguard/.blood/btail
if [ ! -e "$dir/identity" ]; then "$btail" init "$dir/identity"; fi
"$btail" login "$dir/identity" blood-os
```

Open the private approval URL if prompted and repeat the last command. Keep the same identity on subsequent runs. Never share this file, use it on two machines or copy keys from stock Tailscale. Enrollment and map inspection need no tunnel. Never run `peers` against an identity with a live map stream.

## Install and connect

After enrollment run `tailnet/install.sh` as the desktop user. The installer uses sudo for the system changes. It creates the `blood-tailnet` account, copies the identity to `/var/lib/blood-tailnet/identity` with mode 0600, installs both helpers under `/usr/local/bin`, registers the system unit and installs a polkit rule. It refuses to replace a different identity. Both copies of the credential need protection. The installed group can read the current peer list. Active local group members can start and stop this one unit. Sign out and back in for group membership to take effect.

The installer leaves the service stopped on first install. Once competing tunnels are absent and no test is using the identity, open **Settings → Tailnet → Connect tailnet**. Alternatively run `sudo systemctl start blood-tailnet.service`. For boot startup use `sudo systemctl enable blood-tailnet.service`. A manual disconnect lasts until the next start or enabled boot. Disable startup with `sudo systemctl disable --now blood-tailnet.service`.

The session menu polls every two seconds while open. Online and Offline come from the control map. Unknown means control did not report presence. Presence does not guarantee packet delivery. The desktop receives no private keys. A map refresh can briefly hide peers. A failed process restarts with a delay that grows from five seconds to two minutes. Invalid arguments and pending browser approval require attention. If approval expires, stop the service and use the original identity to log in again.

## Check the connection

```sh
blood-tailnet status
systemctl status blood-tailnet.service
resolvectl status blood0
resolvectl query PEER_NAME
ip route get PEER_IP
ping -I blood0 -c 3 PEER_IP
```

The DNS helper uses [per-link resolver settings](https://www.freedesktop.org/software/systemd/man/latest/resolvectl.html) for the local `*.ts.net` search suffix and disables the link as a DNS default route. The TUN answers UDP A and AAAA queries at `100.100.100.100` for local and authorized peer names. Short names and full names work. Other domains use the existing system resolver. Use the full certificate name with Rex HTTPS. This does not implement recursive forwarding, TCP DNS, PTR records, exit nodes, subnet routes, Tailnet Lock or automatic key renewal. Removing the nonpersistent link removes the per-link configuration.

If the menu is unavailable, check the helper path, group membership, `systemd-resolved`, and `journalctl -u blood-tailnet.service`. For a changed DNS suffix restart the unit. Avoid publishing logs containing network details.

## Eight-hour check

For a repeatable private run install the [tailnet fixture prerequisites](https://github.com/zaneenders/blood-wireguard/blob/main/PLAN.md#tailnet-interoperability), build `interop`, `btail`, `tailcheck` and `testcontrol`, then run the following from Blood OS. The launcher uses disposable Linux namespaces and redirects DNS only inside the probe.

```sh
wg="$PWD/../blood-wireguard/.blood"
BLOOD_TAILNET="$PWD/bin/blood-tailnet" tailnet/soak-local.sh "$wg" "$wg/ref/testcontrol" 480 "$PWD/bin/tailnet.csv"
```

For a running hosted service in its own environment, run `blood-tailnet soak PEER_FQDN PEER_IPV4 480 REPORT.csv` there. Use a peer you expect to stay online. The probe invokes iproute2, getent and ping. The first row is minute zero. Each subsequent minute adds a route check, a DNS check against the independently supplied IP and a ping bound to blood0. The last column measures the whole probe in milliseconds. Any failed sample produces a nonzero final exit. Look for all 481 samples and timestamp gaps before declaring success. Sleep or shutdown can delay or interrupt a run.
