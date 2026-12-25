# Blood OS tailnet

**Experimental.** Keep an independent way back in. Choose one service per identity. The private Rex service owns a separate network namespace and can run beside stock Tailscale. The system-wide service skips startup when it sees `tailscale0`. Disconnecting either service can interrupt remote shells.

## Private Rex service

Build and enroll as described below. Use a recent blood-wireguard with the private `owners` snapshot. Install Rex at `~/.local/bin/rex` with support for `tailnet://` and `--tailscaled-socket`. The user service requires Linux user namespaces, TUN, systemd's resolved stub, Bash, util-linux, iproute2, slirp4netns and Node.js 22 or later. The Node adapters translate local Rex requests and relay TCP streams. Blood handles the network map, WireGuard, packet policy and peer identity records.

Create `~/.local/state/blood-os/tailnet/rex-access.json` with mode 0600. Obtain device IDs and the numeric owner from a trusted tailnet inventory. On an already connected administration machine, inspect the ID, DNSName and UserID fields in `tailscale status --json`. Set `self` to the Blood device's stable ID. Allow only devices you trust with full terminal access.

```json
{"self":"BLOOD_STABLE_ID","owner":12345,"devices":["CLIENT_STABLE_ID"]}
```

Run as the desktop user. The installer enables the persistent user unit. For startup before login, enable lingering for the account if appropriate.

```sh
tailnet/install-rex.sh
systemctl --user status blood-rex
~/.local/lib/blood-rex/blood-tailnet user-status
blood-rex --list
```

Use `http://BLOOD_FQDN:7297` in the remote Rex client. This endpoint uses WireGuard encryption and Rex owner authentication over IPv4. HTTP has no separate TLS layer. Use it only inside the authenticated tailnet. The listener allows the configured stable IDs belonging to the same user and disables the Rex file transfer API. The local adapter reads the current Blood map on each lookup and denies missing or expired identities. After editing the allowlist restart the unit to disconnect existing sessions.

New Blood OS and Blood Rex instances prefer `$XDG_RUNTIME_DIR/blood-rex/server.sock` when present. An explicit `--socket` takes priority. Saved tailnet peers use the private dial socket for IPv4 ports 443 and 7297. HTTPS still verifies the original hostname. The private server has its own sessions and host list. Other host applications retain their usual routes and DNS.

Use `blood-rex --list --socket "$XDG_RUNTIME_DIR/rex/server.sock"` to inspect the original server. To roll back, run `systemctl --user disable --now blood-rex` from an independent terminal, then reopen Blood Rex. Remove the user unit and run `systemctl --user daemon-reload` before switching to system-wide installation. Retain the enrolled identity. Changes to installed binaries take effect on the next service restart.

Run `node --test tailnet/rex.test.cjs` for access and destination checks. For a live outbound check set `BLOOD_NO_VERDICT_CACHE=1` and `BLOOD_REX_LIVE_URL=https://PEER_FQDN` when running `blood test blood_rex -k 'live Blood Rex'`.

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
