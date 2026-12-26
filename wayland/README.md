# Blood Wayland

Blood OS starts a private Wayland server on the native desktop and in nested mode. It accepts xdg-shell windows, reads shared-memory buffers, composites surfaces and routes input. The server lives in the desktop process. Closing one application leaves the display available to others.

## Open a graphical application

From a new local Rex or standalone shell on the desktop, run the application by name.

```console
ladybird https://example.org
```

New local shells receive `BLOOD_OS_BROWSER_SCALE` with the desktop's Ladybird scale. It is `1.75` on displays at least 2240×1400 and empty on smaller displays. For Chromium, a launcher can pass `--force-device-scale-factor="$BLOOD_OS_BROWSER_SCALE"` when the variable is nonempty. Close the existing Chromium process before changing scale. After updating the compositor, start a new desktop session and open a fresh shell.

**Ctrl+L** focuses the address bar and **Ctrl+Q** closes Ladybird. This command uses the browser's normal profile. For an isolated window, run `ladybird --temporary-profile https://example.org`. If a graphics driver cannot present Vulkan frames, Ladybird can fall back to Qt. Use `--force-cpu-painting` if needed.

Blood OS runs [Blood Rex](../rex/app/embedded.blood) in the desktop process. Its [Wayland client](local_window.blood) uses a private socket pair to create an xdg toplevel and commit shared-memory frames. Rex keeps a separate connection to its session server. The desktop handles its keyboard, pointer and window decorations. New local terminals inherit the space's absolute `WAYLAND_DISPLAY` path and `XDG_SESSION_TYPE=wayland`. Graphical clients launched there connect directly to that display. Remote sessions use the remote environment.

Use **Command+Space → Ladybird** or click **Ladybird** on an empty desktop to open the graphical browser independently of the shell environment. A reattached shell might have no display address or still point to the space where it started. In that case the installed `ladybird` command can open in terminal mode or fail to connect. Launch from the desktop or use a new local terminal.

By default, all spaces use the same Ladybird desktop profile (`blood-os`) and Chromium’s usual profile. The first launch opens on the current display. Subsequent launches switch to the space running that browser. To open it elsewhere, quit the browser and launch it in the desired space. Blood OS [selects an existing profile automatically on upgrade](../GUIDE.md#browser-profiles-after-an-upgrade). The plain shell command still uses Ladybird’s default profile. The offline preview always uses a temporary profile.

These options apply when starting `blood-os` and affect Ladybird launched by the desktop.

| Setting | Effect |
| --- | --- |
| `QT_SCALE_FACTOR=1.5` | Set browser controls and page content to 150%. The desktop defaults to 175% on displays at least 2240 pixels wide and 1400 pixels tall. Smaller displays use Qt’s default. |
| `BLOOD_LADYBIRD_TEMPORARY=1` | Use disposable profiles for this desktop session. |
| `BLOOD_LADYBIRD_CPU=1` | Force CPU painting for troubleshooting. By default Ladybird selects the painting backend. Qt can display GPU-painted pages through Wayland shared memory even when direct Vulkan presentation is unavailable. |

## Check the display

Run `blood-os --wayland-info` in a new local terminal to list the globals and versions on the live display. This opens a new connection and waits for a registry round trip. Each space gets a private display socket when you first visit it. The desktop removes the sockets on exit.

A missing or unsafe runtime directory leaves the desktop usable with a Wayland warning. Check that `XDG_RUNTIME_DIR` or the default `/run/user/$UID` is a private directory owned by your user. Use `--wayland` to require the server at startup, or `--no-wayland` to skip it. The desktop never changes the greeter, account shell or system environment.

## Build and run

Follow the [workspace build guide](../GUIDE.md#build-and-verify) and rebuild `desktop.main` as `bin/blood-os`. The server uses the desktop's existing display and input dependencies. Linux system interfaces are declared in [linux.blood](linux.blood) and the Blood standard library. No Wayland scanner, generated bindings, C sources or libwayland-server are required.

| Run from | Command | Result |
| --- | --- | --- |
| Foreground Linux text console | `blood-os` | Native desktop with Rex and its own Wayland display |
| Foreground Linux text console | `blood-os --standalone` | Native desktop with local PTYs |
| Kitty graphics terminal | `blood-os --nested --standalone` | A separate desktop with an immediate shell |
| Kitty graphics terminal | `BLOOD_REX_SHELL="$HOME/.local/bin/bsh" blood-os --nested --standalone` | A new display with Blood Shell |
| Kitty graphics terminal | `blood-os --nested --exec PROGRAM [ARGS...]` | One graphical client, with arguments passed directly |
| Noninteractive shell | `blood-os --wayland-preview proof.png` | Offline browser, input and popup test |

Native modes need seat access on a foreground VT. Nested mode can run alongside an older desktop. The `--exec` mode closes the display when the child exits. Use a normal terminal in the desktop for programs that need standard input or output. The desktop's optional `--ladybird [URL]` startup mode uses the same settings as the launcher.

| Key | Action in a Wayland-enabled desktop |
| --- | --- |
| **Super+B** | Launch Ladybird if no app window is mapped, otherwise switch between Rex and the app |
| **Super+Tab** | Cycle windows in this space, including Rex |
| **Super+M** | Minimize to the space bar. Click the window icon or cycle back to restore it |
| **Super+Enter** | Toggle between maximized and the app's preferred size |
| **Ctrl+Super+F** | Toggle full screen within the desktop work area |
| **Super+W** | Send **Ctrl+W** to the focused app to close the active tab |
| **Alt+F4** | Close the front window |
| **Super+Q** | Request closure of every mapped top-level window on the focused client connection. Rex detaches from its session |
| **Super+Space** | Open the searchable launcher |
| **Super+1–9** | Switch desktop spaces |
| **Super+Shift+Space** | Return from the app or switch between Rex and the desktop |
| **Ctrl+Alt+Esc** | Exit the desktop |
| **F12** | Exit nested mode |

Nested mode also accepts **Alt+B** and **Alt+Tab** for switching when an app window is open. With no app open, **Alt+B** moves back a word in Blood Shell. The native console uses **Ctrl+Alt+Fn** for VT switching. **Super+Shift+5** opens the capture toolbar.

Blood OS groups window controls with the active space number in the desktop bar for Wayland windows and maximized Rex windows. An unmaximized Rex window has controls in its title bar. Blood OS requires [server-side decorations](https://wayland.app/protocols/xdg-decoration-unstable-v1) whenever a client negotiates decorations, even if it requests client-side controls. Apps that skip negotiation or embed controls in their toolbars may still show extra buttons. Window shortcuts work in either case.

Minimizing from an app's own controls or the desktop puts an icon beside its space number. Right-click the icon to restore the window, close it, or ask every mapped toplevel on the same Wayland connection to close. The desktop sends normal `xdg_toplevel.close` events and waits for the app to unmap its windows. See [the desktop guide](../GUIDE.md) for the overflow list and Rex behavior.

## Protocol references

The implementation follows the [Wayland wire protocol](https://wayland.freedesktop.org/docs/book/Protocol.html), the [core interface descriptions](https://wayland.app/protocols/wayland) in `/usr/share/wayland/wayland.xml`, and the [stable xdg-shell protocol through version 7](https://wayland.app/protocols/xdg-shell). The [viewporter](https://wayland.app/protocols/viewporter) and [single-pixel buffer](https://wayland.app/protocols/single-pixel-buffer-v1) specifications describe the additional surface controls. Object lifetimes, dispatch, layout, raster operations and input handling are implemented in Blood. The server omits the deprecated `wl_shell` interface as recommended by the core specification.

The socket transport uses [Linux Unix-domain descriptor passing](https://man7.org/linux/man-pages/man7/unix.7.html). The server builds a self-contained US [XKB text keymap](https://xkbcommon.org/doc/current/keymap-text-format-v1-v2.html) and sends it in a sealed memory file. The launcher checks that an inherited `XKB_CONFIG_ROOT` still exists. If the previous space removed it or the system has no XKB tree, the launcher supplies a temporary include directory for Qt.

Ladybird uses Qt popups for link previews. The server allows Qt to reuse a surface for the same role after both the old popup and its xdg surface are destroyed. It discards the old geometry and grab state and still rejects overlapping or incompatible roles.

| Global | Advertised version | Implemented behavior |
| --- | ---: | --- |
| `wl_compositor` | 7 | Surface commits, incremental damage reads, frame and release callbacks, input regions, offsets, integer scale and eight transforms |
| `wl_shm` | 3 | ARGB8888 and XRGB8888 pools, resizing, stride and bounds checks, independent buffer lifetime |
| `wl_output` | 4 | One work area below the desktop bar, scale 1, 60 Hz, name and description |
| `wl_seat` | 11 | Pointer, button grabs, high-resolution wheel and touchpad scroll, cursor surfaces, keyboard focus, modifiers and repeat |
| `xdg_wm_base` | 7 | Configure and remap, activation, size hints, constrained edges, window geometry, maximize, fullscreen, popup placement, grabs, dismissal and reposition |
| `zxdg_decoration_manager_v1` | 1 | Server-side decorations, applied on commit after configure acknowledgment |
| `wl_subcompositor` | 1 | Synchronized and desynchronized commits, parent-relative positions and stacking |
| `wl_fixes` | 2 | Registry destruction and validation of removal acknowledgements for a fixed set of globals |
| `wl_data_device_manager` | 4 | Clipboard offers between focused clients and pointer drags within the visible window tree |
| `wp_viewporter` | 1 | Fractional source crops, destination sizing and nearest-neighbor scaling |
| `wp_fractional_scale_manager_v1` | 1 | Per-surface preferred scale of 120/120 for native pixels, with client-side UI scaling |
| `wp_single_pixel_buffer_manager_v1` | 1 | Premultiplied RGBA buffers for solid colors |

Protocol coverage is partial. The shell shows one toplevel tree or two side-by-side tiles. Both visible tiles receive frame callbacks. Only the focused tile receives keyboard input. The shell can decline interactive moves, resizes and minimization. Fullscreen fills the work area under the bar. The native VT forwards key presses, repeats and releases with a US keymap. The nested terminal translates individual keys into taps. There is no IME, touch seat, primary selection, Xwayland, DMA-BUF, GPU presentation or multi-monitor layout. The server targets little-endian 64-bit Linux. The nested display encodes each changed frame as a PNG.

Wayland clients can exchange selections directly. Blood OS also requests a bounded UTF-8 copy for the [desktop clipboard](../GUIDE.md#clipboard-and-neovim). Only the keyboard-focused client receives a text offer. Neither changing the selection nor focusing a new client generates a paste keystroke. **Super+C**, **Super+X** and **Super+V** send the corresponding Ctrl shortcuts to the focused Wayland app.

A bracketed paste from the outer terminal offers up to 1 MiB of UTF-8 to the focused client and sends **Ctrl+V**. This temporary offer expires when the client loses focus. For clients without a data device, short printable ASCII pastes use keystrokes.

## Validation

```console
blood test --release wayland
blood check wayland compositor rex/app
blood build --release blood_shell.main -o bin/bsh
blood build --release desktop.main -o bin/blood-os
blood build --release desktop.greeter_main -o bin/blood-greeter
bin/blood-os --wayland-preview proof.png
BLOOD_TEST_LADYBIRD=1 BLOOD_NO_VERDICT_CACHE=1 blood test --release compositor --timeout 180
```

Choose a new preview filename. The preview uses a local HTML page, clicks the page, sends the letter **a**, pastes **Café λ** through the Wayland data device, opens a context menu, dismisses it with an outside click and verifies the resulting title. It saves the composed browser image and requests a clean close. The opt-in link test repeatedly hovers over a local link and checks that the preview appears and disappears each time. The opt-in Rex test launches plain `ladybird` in a new shell on the default desktop and checks page colors, keyboard input and the display after browser exit. The opt-in console test sends VT keycodes to a simulated display and checks the framebuffer, hide and restore, client exit and console restoration. Only the browser tests need Ladybird on `PATH`.

Start with `blood-os --logs` to check for [recorded desktop events and crashes](../GUIDE.md#desktop-logs). Look for a Wayland rejection immediately before a Ladybird exit. A normal window close has exit code zero.

Set `BLOOD_WAYLAND_TRACE=1` to trace request IDs, opcodes, sizes and disconnect reasons to standard error. This also includes Ladybird diagnostics, which may contain URLs. Redirect that stream to a private file in nested mode. For example, run `BLOOD_WAYLAND_TRACE=1 blood-os --wayland-preview trace.png 2>wayland.log`.

The desktop checks that the runtime directory is private and owned by the user. The socket is mode 0600 and peers must have the same effective user ID. Limits per display and connection include eight clients, 2,048 objects per client, 128 surfaces per client, 256 retained shared-memory files per client and 128 MiB of copied pixels per client. Buffer reads use positional I/O, so a short or truncated file causes a client error. Run trusted local apps. This prototype shares the user's privileges.
