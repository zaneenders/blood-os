# blood-rex

This guide covers the full-screen [Rex](https://www.superlogical.com/rex/docs) client for Linux virtual consoles and terminal emulators. The [Blood OS desktop](../GUIDE.md#run) embeds this same client and opens directly with the session sidebar.

## Run

Start the Rex server first, then run the client as the same user.

```sh
blood-rex                  # Start a new session in your home directory
blood-rex --new -s work .  # Start "work" in the current directory
blood-rex --list           # List sessions
blood-rex -s work          # Resume "work"
```

**Ctrl+]** detaches and leaves your Rex shells running. **Super+D** also detaches in the text client. On the Blood OS desktop it splits the focused pane to the right. With `--standalone`, local PTYs live only as long as this client. Run `blood-rex --help` for display, input, shell and socket options.

On a Linux console, `blood-rex` uses the text grid and draws images with colored blocks. In a terminal emulator, `--graphics=auto` selects Kitty graphics on recognized hosts. Use `--graphics=blocks` for text or `--graphics=kitty` to request Kitty graphics. For the graphical Rex window, start [Blood OS](../GUIDE.md#run). The desktop presents it over Wayland by default.

New local terminals prefer [Blood Shell](../shell/README.md) when `~/.local/bin/bsh` is executable. Otherwise standalone terminals run Bash and persistent terminals use the server default. Set `BLOOD_REX_SHELL` to an absolute path before starting Blood Rex to choose another shell. Existing sessions keep their running programs.

## Windows and panes

One numbered tab is one Rex window. A window can contain nested splits and floating layers. Click a terminal to focus it or drag a divider to resize the split. With the Blood OS sidebar open, the five pane controls split right, split down, float the focused split, toggle zoom and close the pane. The overlapping windows button becomes available when a tiled pane has a sibling. The compact layout has two split buttons, zoom and the command palette. A new split or floating terminal starts in the current program’s directory when Rex reports a usable directory on that same host.

| Default shortcut | Action |
| --- | --- |
| Super+P or Super+Shift+P | Search the command palette |
| Super+/ | Toggle the sidebar |
| Super+R | Edit the session name. Enter saves, Esc cancels |
| Super+T | Open a new window |
| Alt+1–9 | Select a numbered window or open a new one. Super+1–9 also works in standalone Blood Rex. Blood OS reserves it for spaces |
| Super+[ or Super+] | Cycle through windows, including those beyond nine |
| Super+0 | Toggle the bar |
| Super+E or Super+Shift+E | Split right or down |
| Super+Alt+Shift+arrow | Split in a chosen direction |
| Super+Alt+arrow | Focus a neighboring pane |
| Super+Alt+[ or Super+Alt+] | Cycle through panes in layout order |
| Super+Shift+arrow | Move the divider |
| Super+Z | Zoom the focused pane or restore the layout |
| Super+W | Close the focused pane |
| Super+Shift+W | Close the tab and all its panes |
| Super+Q | Quit the client and leave server sessions running |
| Super+Shift+T | Undo a confirmed close within 30 seconds |
| Shift+Page Up/Down | Scroll the focused terminal |
| Esc | Return to live output or go back in the sidebar |

The text client asks before closing a pane or tab. Press **Enter** to confirm or **Esc** to cancel. On the desktop, Rex asks before closing the final pane of the last tab.

Command is Super on Apple keyboards. A terminal emulator may reserve some shortcuts. Both the graphical desktop and the foreground Linux text console can read physical keys. Use `--tty-keys` to keep the kernel keymap. The [optional text console keymap](linux/super.map) emits Kitty key sequences. Check its syntax with `loadkeys -b rex/linux/super.map >/dev/null` without installing it.

The Blood OS desktop also accepts **Command+K** to search sessions, **Command+Option+F** to edit the current filter and **Command+.** to toggle activity. **Command+D** and **Command+Shift+D** split right and down. **Command+Shift+Enter** zooms or restores. Switch tabs with **Ctrl+Tab** and **Ctrl+Shift+Tab** or **Command+Shift+]** and **Command+Shift+[**. **Command+Option+W** also closes the tab.

In Blood OS, click a program in the [desktop sidebar](../GUIDE.md#run) to focus its terminal. The eye button groups terminals by activity. Click a session name to fold or unfold its tabs. Hover over it and click the circled **+** to add a tab to that session. Hover over **Local** and click the stacked windows to start a local session even when a saved host is active. Pause over a clipped title to read it. The **×** on an unfocused, unsplit shell tab closes it in one click when Rex verifies the original shell is in the foreground with no reported program status. Other closes ask for confirmation. Right-click a session and choose **Close Session** to close all its tabs. The **+** menu at the top adds a block. The filter icon at the bottom left opens search. The stacked windows with a **+** at the bottom right start a session.

In a text terminal, the active program’s state appears beside the session name. Each tab has one status character. `~` means working, `.` means idle, `+` means done, `?` means waiting and `!` means error. The sidebar distinguishes approval, questions and sign-in. A leading `*` still means unread output.

### Find or organize a workspace

Open the palette with **Super+P**. Search by command name or ID. Use the arrow keys and **Enter** to choose a result, or click it. **Esc** cancels.

- **Go to Window** and **Go to Pane** filter by name or ID. **Go Back to Last Pane** returns to a previous focus in the same session. The short IDs distinguish duplicate names.
- **Rename Window** and **Rename Pane** change labels independently of the session name and program title. Move a window left or right to reorder the tabs. **Move Session Up** and **Move Session Down** change the shared session order.
- On the Blood OS desktop, drag a tab, session, named group or saved host by its name. Release at the purple line or press **Esc** to cancel. Each item moves among its siblings. Dragging a background tab keeps the active shell focused. Tab, session and group order is shared on the server. Saved-host order is local to the desktop. Clear any filter and turn off the eye view before dragging. See the [desktop guide](../GUIDE.md#run) for details.
- **Move Pane to the Right of Another Pane** places the current pane beside a terminal you choose in this session. **Swap Panes** exchanges their positions. **Move Entire Tab to Another Session** takes all panes with it and follows the active terminal on the same Rex server. In Blood OS, right-click the active terminal in the sidebar for both move commands.
- **New Floating Terminal** opens a layer. **Float Current Pane** moves a running pane into one. Drag the title bar or the lower-right corner to move or resize it. Use the palette to raise, lower, minimize or restore a layer.
- **Open Server File** and **Open Server Directory** open a viewer or browser alongside the shell when the server provides the plugin. Supply an absolute path on that host. From a terminal pane you can press **Tab** to browse server paths.

### Keep a shell or close it

**Detach Pane and Keep Running** removes the selected pane from the layout while keeping its process alive. Keep at least one other terminal available. **Restore Detached Pane** puts a detached terminal beside the focused pane. To leave the whole workspace running, detach the client with **Ctrl+]**.

If Rex keeps a finished command open, its pane still shows the output. Scroll and copy as usual. The tab shows completion or an error. Typing or pasting into it reports the exit status. Press **Super+W** to close it.

When a confirmation card appears, click the close action or press **Enter**. Click **Cancel** or press **Esc** to back out. **Close This Session** closes all its tabs and disconnects everyone in that session. Stay connected and press **Super+Shift+T** within 30 seconds to undo.

On the desktop, closing the active session or its last tab returns you to your previous terminal on this host, or another available session. The window stays open with **New Session** available if none remain. The automatic switch preserves Undo Close. In the full-screen client, choose **Undo close** on the card or **Esc** to leave. If the card shows **Return to**, press **Enter** to go back to the previous session’s terminal. Manually switching sessions ends the undo opportunity. **Close Floating Layer** requires typing `close` and ends all of its panes immediately. Rex cannot undo a layer close.

### Shared sizes and shortcuts

**Show Connected Clients** lists the Rex version, the attached clients and the size owner for the current pane. Use **Name This Client** to label the current connection. An empty value clears it.

If another client owns the terminal size, Blood Rex requests its preferred dimensions and shows the effective grid. A smaller viewport follows the cursor. **Release Pane Size to Other Clients** yields control. **Take Control of Pane Size** explicitly switches the shared terminal to your local dimensions. This can resize another client's view.

Rex keymaps can override defaults and include sequences, modes and configured Lua actions. Physical shortcuts use the Linux console key position or the alternate key reported by Kitty. Older terminals that omit physical keys use a US layout fallback. Applications requesting Kitty key events get separate presses, repeats and releases when the host reports them. Changing focus releases held keys in their original pane. **Send Key to Terminal** sends one key such as `ctrl+b` or `enter` to the program without firing a client shortcut. In a multiple-choice prompt, **Enter** toggles a row and **Ctrl+S** confirms. **Esc** cancels.

## Saved hosts and recovery

When the local host list is empty, choose **Add saved host** in the sidebar. You can also open **Add Saved Host** in the palette. Enter a unique label and one explicit network address, such as `https://studio.example` or `ssh://user@studio`. Keep passwords and tokens out of the address. Rex may test the connection when you save. The current session stays open.

On the Blood OS desktop, click a saved host to expand or collapse its sessions inline. Several groups can stay expanded. When you reopen a host, its last known tabs appear while Rex refreshes them. Moving dots indicate a pending request. Click an unavailable host again to retry. If only the tabs are unavailable, fold and reopen that session.

Hover and click **+** beside a host or choose **New Session on Host** from its menu to start a new shell. A host with no sessions also shows **New Session**. Creating a shell requires a successful directory response from that host. A failed request never falls back to the local shell. An empty session has a circled **+** for adding its first tab.

**Command+Option+N** lets you filter saved hosts by name or ID. Press **Enter** to view the host, check the name, then press **Enter** on **New session** or use **Super+N**. After a failed connection, press **R** to check which sessions exist before creating another.

Use **Remove Saved Host** from a local session, select the host and type its label exactly. Blood checks the saved list again before removing that ID. Configuration entries declared in `init.lua` stay in the list. Use the Rex configuration or CLI for those entries and for hosts with multiple addresses.

1. Click a session to keep browsing, or use ↑/↓ and Enter. In the session list, N starts a new session. In the desktop search field use Super+N.
2. On the desktop, click a session name to show or hide its tabs. Click a tab to control it in the main terminal. Local and saved hosts stay in the sidebar. The connected host updates live. Other hosts show their last known tabs. Collapse and reopen a saved host to refresh it. The separate host browser offers a **read-only preview**. The numbered tabs select individual captured terminals. Scrolling back pauses updates. Scroll down or press R to go live again. Esc returns to the list.
3. From the live preview, press **I** or click **Connect** on the graphical sidebar to enable input. The title identifies the live host. Session creation, switching, renaming and file actions now apply to that host. **Super+Shift+L** returns to the original local session.

A failed switch retains the old attachment. If a return to the local session fails, the remote stays paused. Retry **Super+Shift+L** or check the named host and press **Enter** to resume there. A dropped connection retries with backoff against the original endpoint, using exact session and block IDs. The desktop keeps the session tree, its folds and the scroll position during reconnect. Blood Rex discards input whose delivery is uncertain. If input pauses, check the visible terminal before pressing Enter. After six unsuccessful retries, use R to retry or Esc to detach.

Saved hosts support absolute Unix socket paths, `unix:///path`, `ssh://[user@]host[:port][/path]` and HTTPS. SSH uses the installed Rex helper in non-interactive mode, so authentication and host verification must already work. Bare names try HTTPS on ports 443 and 7297. Tailscale names need working DNS, access and trusted certificates. Only an explicit `http://` address permits unencrypted network transport. Blood's bundled TLS library is experimental. See the [local transport checks](tests/loopback.md) for tested configurations.

### Experimental Blood WireGuard tunnel

The [blood-wireguard client](https://github.com/zaneenders/blood-wireguard/blob/main/TAILNET.md) can provide Linux routes for Rex. Use its `btail` login, peers and up commands in an isolated test VM with a disposable identity and no other tailnet daemon. Keep the tunnel running separately. The desktop and Rex need no tunnel keys or network administration privileges.

Check `ip route get PEER_IP` for the tunnel interface before selecting a saved host. The [Blood OS service](../tailnet/GUIDE.md) enables MagicDNS. For HTTPS use the full peer name matching the trusted certificate. A literal IP requires a certificate covering that IP. For a peer running ordinary OpenSSH, a saved `ssh://user@PEER_IP` endpoint also works with a verified host key and non-interactive login.

The [isolated Rex integration test](tests/loopback.md#rex-over-a-blood-tailnet) uses local control and a stock Tailscale peer. Separate hosted tests exercised HTTPS session discovery and interactive commands against a remote Linux Rex server.

## Copy, paste and files

Drag to select visible text and release to copy it. In programs that track the mouse, a click reaches the program on release. Hold **Shift** to send a drag to the program. Scrolling works the same during and after selection. **Super+C** copies the selection again. **Ctrl+click** copies an OSC 8 hyperlink target. **Super+V** or **Paste Copied Text** pastes into the focused terminal. Blood OS shares the [desktop clipboard](../GUIDE.md#clipboard-and-neovim) across attachments and spaces. The separate `blood-rex` client keeps an attachment-local clipboard. Selections containing hidden text are refused. Both incoming text and the Rex clipboard require bracketed paste mode for multiline input. Control sequences are refused. The limit is 4 MiB including paste delimiters.

Use **Copy Program Clipboard** to read a program's reported clipboard or **Copy Terminal Scrollback** to fetch text, including large results.

| Palette command | What to enter |
| --- | --- |
| Upload File | Absolute path to one regular file on this computer |
| Drop File | Absolute local path for a pane that advertises file drops |
| Download File | Path on the server, then a new absolute local destination |
| Cancel Transfer | Stop the transfer and remove a partial download |

Press **Tab** while entering a server path to browse that server’s directory. **Enter** fills the selected path. Review it and press **Enter** again to proceed. **Esc** returns to your draft. Local upload sources and download destinations stay out of server-side path completion.

Downloads refuse existing destinations. On Linux filesystems with anonymous temporary files and procfs, only a completed download gets a name. Other filesystems use a private `.part` file in the destination directory. File drops use the palette or `Client.drop_file` in a desktop integration. External desktop drags and the system clipboard are separate from these features. **Only enable `--local-images` for trusted local programs.** It permits file and shared-memory image access and cleanup. Interactive saved hosts disable local image access.

## Terminal tools

Use **Show Terminal Info** to filter the working directory, input and screen modes, resume summary, size owner and IDs. Blood displays the saved program name and trust status without showing its command arguments or running it. **Show Pane Info** identifies a plugin pane. **Show Listening Ports** lists TCP listeners reported by Rex for the active terminal and flags incomplete results.

**Clear Screen and Scrollback** requires typing `clear`. It keeps the current line and refuses to clear an alternate screen. **Reset Terminal** requires `reset`. It resets the screen and terminal modes while the program keeps running. **Apply Blood Dark Theme** requests the shared palette and follows the pane’s ownership rules. Colors change when Rex broadcasts the theme.

## Build and test

Build on Linux with [Blood 0.0.23](../GUIDE.md#build-and-verify), Git, Clang and development files for libinput 1.19+, libudev and libsystemd. The [console package](../platform/console/) handles shared keyboard and pointer input.

From the repository root with `blood` on PATH, run

```sh
blood pkg fetch
blood check rex/app/ platform/console/ linuxvt/input/
blood lint rex/app/ platform/console/ linuxvt/input/
blood build --release blood_rex.main -o bin/blood-rex
blood build --release blood_rex_pty.main -o bin/blood-rex-probe
blood build --release blood_shell.main -o bin/bsh
blood test --release rex/app/ platform/console/ linuxvt/input/ --timeout 180
BLOOD_NO_VERDICT_CACHE=1 blood test --release rex/tests/ --timeout 180
install -Dm755 bin/blood-rex "$HOME/.local/bin/blood-rex"
```

The [VT input package](../linuxvt/input/) reads the console keymap and restores the keyboard and terminal settings if the client exits unexpectedly. The [desktop](../compositor/rex_font.blood) supplies the glyphs for the graphical window and owns the display.

Integration tests require `rex` on PATH, Bash and `loadkeys`. They use private Rex servers, pseudo-terminals and simulated input devices. Test VT switching and trackpad gestures on hardware.
