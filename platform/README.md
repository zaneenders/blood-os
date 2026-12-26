# Blood OS platform packages

The desktop, Rex and their tests compile these packages directly. Edit the files here and run Blood from the repository root.

| Package | Responsibility |
| --- | --- |
| [console](console/) | Decode keyboard events, manage logind device leases and deliver libinput pointer reports to the desktop and Rex. |
| [pty](pty/) | Spawn a process with a controlling terminal, own its master descriptor and [reap the session](pty/session.blood). |
| [kitty.policy](kitty/policy/) | Validate graphics transfer requests and [paths](kitty/policy/paths.blood) before file access. |
| [kitty](kitty/) | Read approved Kitty graphics payloads from files and shared memory. |
| [simulator](simulator/) | Prepare private test builds with virtual keyboards, pointers and displays. |
| [tailcontrol](tailnet/) | Define the tailnet control and remote access services and the desktop status report. |

The [desktop](../compositor/screen.blood) owns the display, keyboard guard and [cursor](../compositor/arrow.blood). Standalone Rex uses the [VT keyboard driver](../linuxvt/input/) and writes to its host terminal. The greeter supplies [restricted device callbacks](../compositor/signin/pointer.blood) for the period before a user session exists.

The [simulator harness](simulator/build.blood) builds the [desktop](../compositor/simulator/display.blood), [greeter](../compositor/simulator/greeter.blood) and [Rex](../rex/app/simulator.blood) test programs directly from this workspace. Each test has its own compiler store and executable.

The PTY handle, Kitty transfer policy and their tests were adapted from [Blood at ca411320](https://github.com/anomalyco/blood/tree/ca411320e0ed3ccc45752467c277865667a84e62/pkg) under its [MIT license](BLOOD-LICENSE.txt). Blood OS maintains the Linux implementations here. Upstream libraries such as `vt` and `terminal` are resolved through [package.lock](../package.lock).

## Linux interfaces

Blood OS builds these components from Blood sources. The binaries still call the system ABI. The shell uses libc for processes and terminal I/O, with no GNU Readline dependency. The desktop also links to the [graphics, input and login libraries](../GUIDE.md#build-and-verify). The compiler, system libraries and Ladybird have their own dependencies.

The [Linux PTY bindings](pty/linux.blood) target little-endian 64-bit Linux with the x86-64 or AArch64 termios layout, glibc 2.36 or newer, `/dev/pts` and `/proc`. A new session opens the [PTY slave](https://man7.org/linux/man-pages/man7/pty.7.html) as its controlling terminal. The [spawn actions](https://pubs.opengroup.org/onlinepubs/9799919799/functions/posix_spawn.html) redirect standard streams and apply the requested working directory. Private descriptors use close-on-exec. Intentional inherited descriptors stay available to the child. Closing a session uses pidfds to signal jobs in other process groups and a bounded wait for the session leader.

Local [Kitty graphics transfers](https://sw.kovidgoyal.net/kitty/graphics-protocol/#the-transmission-medium) use no-follow directory traversal and bounded positional reads. Ordinary files stay in place. Disposable files and shared memory under `/dev/shm` must have one link and belong to the effective user. A validated temporary file is removed even on a size rejection. Shared memory is removed after a successful read. Inline image data stays in the VT parser.

## Verification

```console
blood pkg fetch
blood build --release blood_shell.main -o bin/bsh
BLOOD_NO_VERDICT_CACHE=1 blood test --release platform shell --timeout 180
```

For the desktop, run [`blood run tools/verify.blood`](../GUIDE.md#build-and-verify) first. With Ladybird on `PATH`, run the browser tests in private test sessions.

```console
BLOOD_TEST_LADYBIRD=1 BLOOD_NO_VERDICT_CACHE=1 blood test --release compositor rex/tests --timeout 180
```
