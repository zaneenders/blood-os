# Trial migration from private Rex to a host tunnel

This launcher is for an existing Linux Blood Rex installation with an enrolled identity, a connected Mac Rex app, an online Rex peer, user lingering, systemd-resolved, nftables and stock Tailscale still enabled on the host. The host service runs the tunnel as the desktop account with network administration capability and a protected home directory. A root-only copy of the enrolled identity is retained under `/etc/blood-rex-host` for systemd credentials.

Build with `tailnet/build.sh`. Before cutover, check that the private user service is running the pinned node with `~/.local/lib/blood-rex/btail status "$XDG_RUNTIME_DIR/blood-rex/node.sock"`. Upgrade older private services first. See [Remote Access](../GUIDE.md#remote-access-on-a-migrated-host) for build dependencies, desktop activation and certificate privacy. The installer stages HTTPS support without requesting a certificate.

Save active work. Keep console access available. Stopping the two tunnels disconnects both Rex endpoints and can terminate jobs. Run the installer from the original host shell outside the Blood namespace. Replace PEER with a short tailnet name whose Rex server supports HTTPS.

```sh
tailnet/cutover/install.sh PEER
```

Reconnect the same Mac to the original Blood endpoint after it drops. The detached trial checks routing, per-link and default DNS, peer ping, an authenticated Rex request to the peer and a fresh connection from the same authenticated Mac. Failure restores the private tunnel and stock service. A separate five-minute timer covers an interrupted trial.

```sh
journalctl -u blood-host-trial -u blood-host-rollback -u blood-tailnet
systemctl is-active blood-tailnet tailscaled
systemctl is-enabled blood-tailnet tailscaled
systemctl --user is-active blood-rex
```

After success, Blood starts at boot and the stock package remains installed with its service disabled. The original stock Serve address is unavailable. The user service runs Rex and reads the host tunnel's status. Stopping that user service closes Rex access. Use the system service for host-wide tunnel operations.

Before removing the stock package, verify an actual reboot with local recovery access, name resolution and both directions of Rex connectivity. The trial timer only protects the initial switch. To restore stock routing and private Blood Rex from an independent terminal, launch the recovery command under the system manager.

```sh
sudo systemd-run --collect /usr/local/lib/blood-rex-host/switch.sh rollback
```

For the post-boot check, save the current boot ID in `~/.local/state/blood-os/tailnet/cutover-boot` before rebooting. After reconnecting the Mac, run `tailnet/cutover/verify.sh PEER`. Add `--remove` to ask pacman to remove only the stock package after all checks pass. This leaves its data and package cache alone. If recovering after removal, reinstall the signed cached package with `sudo pacman -U /path/to/cached-package` before the rollback command.
