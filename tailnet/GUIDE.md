# Blood OS tailnet

**Experimental.** Keep an independent way back in. Choose one service per identity. The private Rex service owns a separate network namespace and can run beside stock Tailscale. The system-wide service skips startup when it sees `tailscale0`. Disconnecting either service can interrupt remote shells.

## Service boundaries

The upstream `btail` process owns enrollment, the authenticated map, WireGuard,
MagicDNS and certificate issuance. Blood OS owns service lifetime, the network
namespace, firewall, per-link resolver configuration and user consent. The
[Rex adapter](../rex/tailnet/) owns the remote terminal policy, the two
permitted dial ports and the [TLS listener](../rex/tailnet/https/).

| Consumer | Blood services and layers |
| --- | --- |
| Desktop | The [panel](../compositor/tailnet.blood) displays a typed [report](../platform/tailnet/report.blood). The native radio loop runs the helper asynchronously. |
| Helper | `SystemTailnet` implements `TailnetControl`. `RexRemote` implements `RemoteAccess`. The helper gets `meshapi.Network` from a public status file or the private node socket. |
| Rex | `meshlocal.SocketIdentity` returns the local and remote devices from one map. `OwnerIdentity` checks the pinned local account and device and filters out other owners before the LocalAPI response is encoded. |
| Simulator | `VirtualRadios` uses fixed network, control and remote-access layers. The simulator does not run host control commands. |

The panel sends `desktop-status`, `desktop-start` and `desktop-stop` to
`blood-tailnet`. The helper selects the system tunnel for a migrated host,
the private user service for a private installation and the standalone system
tunnel otherwise. Only a migrated host reports the Rex HTTPS controls.

The standalone system service requests `--magic-dns --status /run/blood-tailnet`.
Its group-readable status contains addresses, names and presence only. Migrated
host and private Rex installations use `--api` to create a same-user, mode
0600 node socket. The private namespace needs no status file. The node socket
can identify devices belonging to other accounts. Keep it private. Rex uses
the policy-filtered `api.sock` for LocalAPI and the separate `dial.sock`
for outbound connections. Never substitute `node.sock` for Rex's authenticated
Serve socket or personal CLI socket.

## Private Rex service

Build and enroll as described below. Install Rex at `~/.local/bin/rex` with support for `tailnet://` and `--tailscaled-socket`. The user service requires Linux user namespaces, TUN, systemd's resolved stub, Bash, util-linux, iproute2, and slirp4netns. The native Blood helper authenticates Rex requests and relays TCP streams over blood0.

Rex uses its default node-owner policy. Each new connection must pass the tailnet packet filter and resolve to an unexpired device with the same numeric owner and login as the local node. Tagged devices, missing records and ambiguous addresses are denied. The bridge pins the local identity from the authenticated map when it starts. It no longer reads `rex-access.json`. A migration grants access to all eligible same-owner devices, including new ones. To limit access further, restrict the tailnet policy before upgrading.

Run as the desktop user. The installer enables the persistent user unit. For startup before login, enable lingering for the account if appropriate.

```sh
tailnet/install-rex.sh
systemctl --user status blood-rex
~/.local/lib/blood-rex/blood-tailnet user-status
blood-rex --list
```

Use `http://BLOOD_FQDN:7297` in the remote Rex client. This endpoint uses WireGuard encryption and Rex owner authentication over IPv4. HTTP has no separate TLS layer. Use it only inside the authenticated tailnet. Rex file transfer remains disabled. The adapter checks the current Blood map on each lookup. Restarting Rex disconnects existing sessions.

New Blood OS and Blood Rex instances prefer `$XDG_RUNTIME_DIR/blood-rex/server.sock` when present. An explicit `--socket` takes priority. Saved tailnet peers use the private dial socket for IPv4 ports 443 and 7297. HTTPS still verifies the original hostname. The private server has its own sessions and host list. Other host applications retain their usual routes and DNS.

Use `blood-rex --list --socket "$XDG_RUNTIME_DIR/rex/server.sock"` to inspect the original server. To roll back, run `systemctl --user disable --now blood-rex` from an independent terminal, then reopen Blood Rex. Remove the user unit and run `systemctl --user daemon-reload` before switching to system-wide installation. Retain the enrolled identity. Changes to installed binaries take effect on the next service restart.

Run `blood test rex_tailnet blood_tailnet tailcontrol bserve` for access and destination checks. Run `tailnet/test-rex.sh` to exercise a real Rex server in an isolated network with synthetic devices. For a live outbound check set `BLOOD_NO_VERDICT_CACHE=1` and `BLOOD_REX_LIVE_URL=https://PEER_FQDN` when running `blood test blood_rex -k 'live Blood Rex'`.

## Build and enroll once

Install the [Blood OS build dependencies](../GUIDE.md#build-and-verify), systemd 254 or newer, systemd-resolved and polkit. You also need a Linux TUN device. Install OpenSSL and libevent development files with TLS support for the HTTPS listener. Run the build from the project root as the desktop user. The build reads the WireGuard commit from the workspace lock, archives it from `../blood-wireguard` or `BLOOD_WIREGUARD_SRC` when available, and fetches the exact commit from Git otherwise. It builds the CLI in a temporary directory with its own TLS lock. Uncommitted edits in the sibling checkout do not enter the build.

```sh
blood pkg fetch
tailnet/build.sh
blood build --release desktop.main -o bin/blood-os
umask 077
dir="$HOME/.local/state/blood-os/tailnet"
mkdir -p -m 700 "$dir"
btail=bin/btail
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

## Upgrade an existing host

For a host already migrated using the [host cutover](cutover/GUIDE.md), run `tailnet/build.sh` and `tailnet/upgrade-host.sh` as the desktop user. The latter requests sudo to update the protected system binaries and retains the prior versions in `/usr/local/lib/blood-rex-host/previous`. Reboot when you have console access and have saved your terminal work. Reconnect the Mac and run `tailnet/cutover/verify.sh PEER`.

Upgrade the helper, CLI, launch scripts and unit together. For a host still using `--desktop`, the upgrade script preserves the existing unit settings, saves a copy of the unit and replaces its managed launch command. It leaves custom commands alone. Activate the new socket before switching to a single Rex server. For an existing private installation, rebuild and rerun `tailnet/install-rex.sh`, then restart the user unit from an independent terminal after saving work. A standalone system installation uses `tailnet/install.sh`.

The same `bin/btail` handles login, the tunnel, local queries and certificates. To change the dependency, update the `meshapi` and `meshlocal` revisions together in the package manifests, then run `blood pkg lock`, `tailnet/build.sh` and the tests below. Publish the pinned WireGuard commit before building from an empty cache on another machine.

### Remote Access on a migrated host

Open **Tailnet → Enable Rex HTTPS** in the Blood OS desktop. Check the full
machine name, review the [Let’s Encrypt subscriber agreement](https://letsencrypt.org/repository/)
and confirm. Certificate transparency logs permanently record the hostname.
The action approves only that hostname. A rename requires fresh confirmation.
The certificate does not authorize
additional devices.

The panel shows provisioning progress, the Rex URL, certificate expiration
and renewal warnings. Save that HTTPS URL in the connecting Rex app.
After confirming the Mac has reconnected over HTTPS, run
`bash tailnet/https/https-only.sh` on the host. This blocks inbound TCP 7297
on blood0 immediately and permanently with sudo. The next host Rex start
omits the HTTP listener even if TLS fails. The private pre-migration network
still uses port 7297 for initial access.

Turning off Remote Access stops the bridge and cancels renewal. With separate
servers this also ends Blood Rex sessions. The host tunnel stays connected.
Local certificate files remain private on disk. Disabling access does not revoke a certificate.

#### One Rex server on an HTTPS-only host

On an already migrated HTTPS-only host with the personal Rex service and
socket enabled, build with `tailnet/build.sh`
and run `bash tailnet/cutover/install-one-rex.sh`. Save work on
both servers before rebooting. The desktop and CLI keep the personal server's
state and host ID. The previous remote store stays on disk separately.
Running programs cannot migrate between servers. File transfer remains
disabled for both local and remote clients.

The Blood service supplies identity and dialing. Its local socket is an alias
for the personal socket. HTTPS uses the separate authenticated Serve listener.
At boot, the bridge can answer Rex's initial device status query using the
unexpired local device row saved in `~/.local/state/blood-os/tailnet/rex-local`.
No peer rows are saved. Remote access requires a live interface and an authenticated lookup on the node socket.
During startup the desktop checks `$XDG_RUNTIME_DIR/rex/starting` and keeps
processing input until systemd receives the server's ready notification.

Turning off remote access leaves local terminals running. If the bridge is
disabled at boot or identity takes longer than 65 seconds to become available,
Rex starts locally. After restoring the bridge, save work and restart
`rex.service` to enable its HTTPS listener.

Compare `rex whoami --json` with
`rex -S "$XDG_RUNTIME_DIR/blood-rex/server.sock" whoami --json`. Both should
show the same instance ID. The isolated test is
`ONE_REX=1 BSERVE=bin/bserve bash tailnet/test-rex.sh`.
To restore the two servers, remove only `rex.service.d/zzz-one-rex.conf` and
`blood-rex.service.d/bridge-only.conf` under `~/.config/systemd/user`, reload
the user manager and reboot after saving work.

The host installer stages the user services and configures port 443 on blood0.
Existing migrations without that rule can use 8443 or run
`tailnet/https/port443.sh` once as the desktop user. This requires sudo.
The proxy forwards to Rex's dedicated Serve socket. The native bridge checks
the source device against the node owner and fresh network map.

#### Building and testing

Build the listener with a C compiler, OpenSSL and libevent with TLS support.
The certificate client uses /usr/bin/openssl and /usr/bin/curl. The installer
accepts `BSERVE` and `BTAIL` to override the executable paths. It stages the
tools without requesting a certificate. The first renewal check imports a
valid existing server.pem into the private native directory and checks it
before requesting a new order.

The listener binds to the tunnel address and interface on TCP 8443. A host
can redirect port 443 to it. It accepts only the Rex control and data
WebSocket routes and rebuilds the forwarding headers. Restart the listener
after changing the node address, login, hostname or certificate. The Rex
backend always verifies the actual source address through its own LocalAPI.

The timer checks twice daily. The client handles the DNS proof using the
existing identity. Keys and ACME state stay under
`~/.local/state/blood-os/rex-https`. A new certificate restarts the proxy
and can briefly disconnect HTTPS sessions. An unchanged certificate leaves
the listener running. Check `systemctl --user status blood-rex-renew.service`
for failures. Keep service logs private.

Run `tailnet/https/test-cert.sh` and `tailnet/https/test-remote.sh` for
isolated workflow checks. Run `BSERVE=bin/bserve bash tailnet/test-rex.sh`
to exercise HTTPS with synthetic peers and check that port 7297 stays closed.

## Testing the desktop without a tunnel

Run `blood test desktop -k tailnet` to exercise the actual controls with
synthetic services. The private `desktop.simulator.main` program reads
`BLOOD_OS_TEST_TAILNET` at startup. The default is a connected node with
two peers. The other scenarios are `stopped`, `approval`, `connecting`,
`refreshing`, `expired`, `unavailable`, `removed`, `ready` and `warning`.
A simulated confirmation changes only the simulator's in-memory state.
