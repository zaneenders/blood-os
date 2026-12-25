# Saved-host integration check

From the repository root on Linux, run the optional check as your normal user.

```sh
blood run rex/tests/loopback.blood
```

It needs Blood, Rex with its SSH tunnel helper, Node.js, OpenSSL 3 or newer, OpenSSH client tools and `sshd` on `PATH`. The TLS and forwarding fixtures use Node's built-in modules and Linux `/proc/net/tcp`. No persistent daemon or account configuration is required.

The driver creates a private temporary directory, a one-day test CA, a localhost certificate, an SSH host key and a client key. The SSH client checks the generated host key and ignores the user's SSH agent and configuration. The temporary daemon listens only on IPv4 loopback, requires the test key, disables shell sessions and permits forwarding to one loopback port. The driver stops its children and removes the directory on exit.

Each case starts independent local and peer Rex servers over private Unix sockets. The [saved-host test](../app/remote_tests.blood) browses a read-only preview, rejects a stale selection, connects explicitly and renames only the peer session. It creates a second session on the peer, switches back, interrupts the control socket and verifies the restored session, block and client IDs. It also transfers 131,117 binary bytes in each direction, checks the contents and destination, and returns to the original local block.

The TLS case uses a TLS 1.3 proxy in front of the peer socket. Blood receives its private trust root through the test provider. It also checks that a mismatched hostname is rejected at the same loopback address.

The SSH case uses Rex's installed helper, OpenSSH and an unprivileged `sshd`. Some unprivileged SSH servers deny direct Unix socket forwarding. The test's SSH wrapper changes only the destination in the helper's forwarding argument to a loopback relay that connects to the peer socket. Both relays check the connecting user's ID.

These checks leave native SSH server support for direct Unix forwarding, Tailscale policy, public certificates and external network conditions to deployment testing. The default `blood test rex/app/remote_tests.blood` exercises the Unix case without starting any TCP service.
