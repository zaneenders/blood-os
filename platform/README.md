# Blood platform adapters

Bootstrap copies the [desktop screen and pointer adapters](desktop/) and shared Rex input code into `compositor/platform/`. The virtual display in `desktop/` is used only by the compositor and greeter tests. The standalone Rex client uses the [VT keyboard driver](../linuxvt/input/) and writes to its host terminal.

The [bootstrap](../bootstrap/main.blood) reads a pinned Git revision from `../blood` or `BLOOD_SOURCE`. It extracts the needed Blood packages and their notices into the ignored `pkg/` directory. It never edits the source checkout. Run it from the Blood OS root after editing files here.

```console
(cd bootstrap && blood run main.blood)
```

| Component | Reused from Blood | Supplied by Blood OS |
| --- | --- | --- |
| [Shell prompt](../shell/prompt.blood) | `terminal` input decoding, `tui.TextInputState`, `ui.tokens` cell widths, `std.os` terminal restoration | History, search, completion, inline rendering and handoff to foreground commands |
| [PTY](pty/spawn.blood) | `pkg/pty` handles, checks, read/write loops, exit state and tests, `std.sys` process actions and environments | Linux controlling terminals, child PATH lookup, resize, signal delivery and [session cleanup](pty/session.blood) |
| [Kitty graphics](kitty/transfer.blood) | `vt.Terminal` parser, `ui.terminal.KittyTransferLimits`, path helpers and transfer tests | [Request validation](kitty/policy/paths.blood) and Linux file and shared-memory reads |
| [Wayland server](../wayland/README.md) | `std.os` sockets and descriptor operations, Blood graphics and terminal packages | Wire protocol, object lifetimes, surfaces, xdg-shell, input, clipboard and rendering |

The generated PTY package keeps the pinned public types and target-gated ConPTY declarations. The bootstrap replaces the POSIX implementation in the generated copy and separates Kitty policy in `pkg/ui/terminal` from file access in `pkg/kitty`. A matching, fully staged tree can refresh the local adapters offline. If a prior bootstrap left the pinned C helpers behind, only copies matching the known Git blobs are removed. A locally edited copy is left unused with a warning.

## Linux interfaces

Blood OS builds these components from Blood sources. The binaries still call the system ABI. The shell uses libc for processes and terminal I/O, with no GNU Readline dependency. The desktop also links to the [graphics, input and login libraries](../GUIDE.md#build-and-verify). The compiler, system libraries and Ladybird have their own dependencies.

The [Linux PTY bindings](pty/linux.blood) target little-endian 64-bit Linux with the x86-64 or AArch64 termios layout, glibc 2.36 or newer, `/dev/pts` and `/proc`. A new session opens the [PTY slave](https://man7.org/linux/man-pages/man7/pty.7.html) as its controlling terminal. The [spawn actions](https://pubs.opengroup.org/onlinepubs/9799919799/functions/posix_spawn.html) redirect standard streams and apply the requested working directory. Private descriptors use close-on-exec. Intentional inherited descriptors stay available to the child. Closing a session uses pidfds to signal jobs in other process groups and a bounded wait for the session leader.

Local [Kitty graphics transfers](https://sw.kovidgoyal.net/kitty/graphics-protocol/#the-transmission-medium) use no-follow directory traversal and bounded positional reads. Ordinary files stay in place. Disposable files and shared memory under `/dev/shm` must have one link and belong to the effective user. A validated temporary file is removed even on a size rejection. Shared memory is removed after a successful read. Inline image data stays in the VT parser.

## Verification

```console
blood build --release blood_shell.main -o bin/bsh
BLOOD_NO_VERDICT_CACHE=1 blood test --release pkg/pty pkg/ui/terminal pkg/kitty shell --timeout 180
```

For the desktop, use the [complete build commands](../GUIDE.md#build-and-verify) first. With Ladybird on `PATH`, run the browser tests in private test sessions.

```console
BLOOD_TEST_LADYBIRD=1 BLOOD_NO_VERDICT_CACHE=1 blood test --release compositor rex/tests --timeout 180
```
