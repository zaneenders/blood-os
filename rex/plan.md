# Blood Rex plan

**Goal** — Pick up a running Rex workspace on Blood OS after using it on macOS. Windows, nested panes, running programs, session names and Codex activity should be recognizable. Changing the layout on either client should preserve the processes and keep input in its intended terminal.

Blood Rex is the Linux client in this repository. The separate `../blood-rex` checkout can differ. The Rex server owns the sessions and layout. Keep shared behavior in [rex/app](app/). The [desktop](../GUIDE.md#run) embeds the [same client](app/embedded.blood) as [full-screen Blood Rex](CLIENT.md). Put desktop window controls in [compositor](../compositor/).

## Status on 24 December 2026

The five client milestones below have automated tests against Rex `1.1.0-preview.4`, API revision **69**. A checkmark means the linked behavior works in these fixtures. Real mixed Mac and Linux use, a tailnet deployment and physical console input still need field checks. See [remaining work](#remaining-work) and the [verification commands](#verify-and-hand-off). The implemented terminal workflows and their default shortcuts are in the [client guide](CLIENT.md).

An isolated build and the release binaries in `bin/` each passed all **403 tests** with Ladybird enabled and the verdict cache disabled. The separate [transport check](tests/loopback.md) passed on Unix, TLS and SSH loopback. The [preview scenes](../compositor/rex.blood) use a real disposable server and a simulated Codex status.

## 1. Preserve windows, layers and panes

- [x] Parse a two-window fixture with a nested split, unavailable leaf and floating layer. Check window order, IDs, fractional bounds, zoom and per-window focus in [rex_tests.blood](app/rex_tests.blood).
- [x] Retain each server window and layer in [rex_layout.blood](app/rex_layout.blood). Split nodes point to their before and after children. Unsupported leaves stay visible without opening a terminal stream. A wholly unsupported session fails attachment safely.
- [x] Keep VTs, scrollback, pending input, activity and streams together by block ID. [Reconciliation](app/rex.blood) and the [two-client regression](app/pane_attach_tests.blood) cover an external swap during typing and removal of a pending target.
- [x] Separate storage from Super+1–9. [Window navigation](app/workspace.blood) and [bounded polling](app/embedded.blood) reach window 16 with input and other descriptors present. The independent `--standalone` PTY mode still has nine slots.
- [x] Use [session.bootstrap](app/rex_bootstrap.blood) on a new revision 69 app connection when the session ID is exact. [Private server tests](app/rex_bootstrap_tests.blood) compare a two-pane attach with and without the optimization. Check session identity, event ordering, expiry and single use before passing a ticket to a terminal stream.

## 2. Display and edit real splits

- [x] Each live tab selects one window. [Pane geometry](app/panes.blood) drives nested splits, headings, zoom, sidebar width, [native drawing](app/pane_pixels.blood), [text output](app/pane_render.blood) and terminal sizes. [Tests](app/pane_tests.blood) include odd and tiny grids.
- [x] Route keys and paste to the focused block. Route pointer events and scrollback within [pane bounds](app/pane_mouse.blood). Test focus, cursor, graphics, [text selection](app/selection_tests.blood) and per-window [activity](app/activity_tests.blood).
- [x] Split in four directions, navigate by direction or layout order, and follow peer focus changes. [Server tests](app/pane_server_tests.blood) check the resulting IDs and order. [Desktop tests](../compositor/rex_pane_tests.blood) click the title buttons.
- [x] Drag dividers, resize by keyboard and zoom or restore. [Layout edits](app/pane_commands.blood) change the split ratio. [Sizing](app/rex_size.blood) reports the resulting grids, follows another owner's effective size and supports deliberate handoff. Reject stale drags when another client changes a split before release.

**End-to-end check** — [pane_attach_tests.blood](app/pane_attach_tests.blood) creates two windows in a separate client, attaches Blood Rex, keeps unique markers in each shell through a swap and divider drag, hands off the size, changes windows, detaches and reattaches. Both clients agree on the resulting layout.

## 3. Control the workspace

- [x] Rename windows and panes independently of the session and program title. Reorder windows, move or swap panes and transfer a window to another session. [Server tests](app/pane_server_tests.blood) check surviving block IDs.
- [x] Confirm pane and window closes. Use `client.undo_close` for 30 seconds. [Closing the last pane](app/pane_commands.blood) keeps the connection available for undo without creating a replacement shell. [Detach tests](tests/suite/rex_tests.blood) check that running shells survive.
- [x] Render floating layers in server order. Raise, lower, drag, resize, minimize and restore them. Test [overlap and pointer routing](app/pane_tests.blood) and [server geometry](app/pane_server_tests.blood).
- [x] Keep finished commands readable when Rex preserves the terminal. [Delivery tests](app/rex_delivery_tests.blood) cover success, failure, stable streams and read-only output. A [PTY regression](tests/suite/browse_tests.blood) switches back to a running shell beside a `--keep-open` command.
- [x] Pick panes, windows and destinations by name or ID, detach an individual pane and restore its running process. [Tests](app/workspace_choices_tests.blood) check collisions, stale IDs and process survival.
- [x] Reorder sessions, confirm a whole session close and undo it on the same connection. [Close tests](app/session_commands_tests.blood) also check the separate irreversible floating layer command. Both commands require typing `close` and revalidate what will be closed.
- [x] Inspect the [current connection and pane](app/workspace_details_tests.blood), name this client, view listeners and explicitly send a key to the terminal. Keep connection and listener data out of server-initiated actions.

## 4. Work across hosts and reconnect

- [x] Keep [read-only preview](app/preview.blood) separate from [interactive attach](app/remote.blood). Support Unix sockets, SSH and verified HTTPS, including reachable tailnet names. Preserve the original attachment if a host switch fails. See [saved-host tests](app/remote_tests.blood) and [loopback verification](tests/loopback.md).
- [x] Reconnect to the original endpoint, session ID and block ID. Never replay unacknowledged input. Prompt before resuming if a pane disappeared or text was uncertain. [Recovery tests](app/remote_tests.blood) cover a server restart, competing owners and a replacement session with the same label.
- [x] Automatically request size ownership without taking it from another client. [Two-client tests](app/pane_server_tests.blood) verify inactive browsing, queued sizes, release and explicit takeover.
- [x] Manage [saved hosts](app/host_commands_tests.blood) from a local attachment. Validate labels and addresses and recheck the ID and revision before removing a record. Configuration entries stay intact. The server may test a saved connection.
- [x] Bound socket and [control traffic](app/rex_network_tests.blood). [Delivery tests](app/rex_delivery_tests.blood) exercise lost layout and mouse acknowledgements, queue limits and a prompt cancellation that arrives before a queued answer can be sent.

## 5. Support Rex actions and terminal data

- [x] Support configured keymaps, key sequences, Lua actions, the command palette, prompts, replies and cancellation. [Client tests](app/action_tests.blood) and [private PTY tests](tests/suite/action_tests.blood) cover reload, peer requests and input isolation.
- [x] Read clipboard and large results by ID. [Transfer tests](app/rex_file_tests.blood) cover a single-file drop, upload and download over `rex.data.bytes.v1`, refusal, cancellation and partial-file cleanup. [Selection tests](app/selection_tests.blood) cover visible text and mouse-reporting overrides. The clipboard is private to one attachment. Host paste and internal paste share the terminal’s control and multiline checks. Downloads use an unnamed file when supported and otherwise check the identity of the named staging file before cleanup.
- [x] Restore hyperlink targets and expose working directories and safe resume metadata. [File and metadata tests](app/rex_file_tests.blood) cover restoration. [Caption tests](../compositor/session_caption_tests.blood) protect the distinction between the session name and program title.
- [x] Distinguish logical and physical shortcuts in the [desktop](../compositor/rex_action_tests.blood). Keep Kitty presses, repeats and releases with the [original pane](app/key_events_tests.blood). A [PTY probe](tests/suite/key_events_tests.blood) verifies the encoded bytes. [Desktop input tests](../compositor/session_tests.blood) cover early input and overflow.
- [x] Browse [server paths](app/path_picker_tests.blood) for open and download actions. Tab completes a server path, Enter fills the field and a separate Enter runs the command. Keep local source and destination names out of these requests.
- [x] Inspect terminal modes, apply the Blood palette and confirm clear or reset on the intended pane. [Terminal tests](app/terminal_tests.blood) check the real stream and a shared owner.

## Working baseline to preserve

- [x] Same-user Unix socket, control WebSocket, one-time data tickets, terminal streams and [snapshot restore](app/rex_snapshot.blood).
- [x] List, create, attach, switch and detach sessions with keyboard, pointer, paste, resize, scrollback and Kitty graphics. See [PTY tests](tests/suite/rex_tests.blood).
- [x] [Rename](app/rename.blood) by stable ID, including a background session with a duplicate name. Preserve Unicode while editing.
- [x] Show the Codex badge, animated work indicator, idle, done, waiting and error states. See [desktop activity tests](../compositor/activity_tests.blood) and [text client tests](tests/suite/rex_tests.blood). The text interface uses one-cell status markers and spells out the focused program’s state. [Event ordering tests](app/activity_tests.blood) keep a stale reply from overwriting a newer report or title.
- [x] Discover terminal UI plugins, including the browser, viewer and [Swatches](README.md#swatches). Open a server file or browse a directory beside a shell.

## Remaining work

- [ ] **Next field check** — Use an explicitly designated test session on macOS and Blood OS. Repeat the end-to-end check above with a real Codex turn, mouse selection and a floating layer. Check owner handoff, input and idle CPU on a Retina display and a smaller Linux console.
- [ ] Check a real saved Tailscale host and direct SSH Unix forwarding. The [loopback fixture](tests/loopback.md) uses temporary credentials, a local TLS proxy and a local relay on the final SSH hop. Test latency and disconnects. Move synchronous connection setup off the UI thread if it stalls input. The bundled TLS implementation is experimental.
- [ ] Connect native desktop data offers if system clipboard and external file drags are wanted. Current file drops use the palette or `Client.drop_file`. Preserve explicit consent, no overwrite and cancellation. Extend to directories and multiple files only with transfer tests.
- [ ] Check non-US physical keyboards and older negotiated revisions. Simulated VT and Kitty input cover the reported key positions. When no position is reported, Blood uses a US layout fallback. Peer commands only cover supported actions on this attachment. Cross-server command relay is out of scope for now.

Server administration, pairing, audio, port forwarding and non-terminal block UIs are separate product decisions. Opening a terminal plugin already supports its interactive interface without implementing every plugin-specific method.

## Protocol reference

The original audit found **20 direct calls** across 170 advertised methods. The current production source uses **56 of 86 control methods** and **all 22 terminal methods** directly. That is **78 of 170**. The 92 without outgoing calls include 30 control methods and 62 methods belonging to separate block creators. These counts measure distinct outgoing RPC names, including the terminal calls carried by `block.method`. Some features use events or other mechanisms, including responding to `client.perform` and detaching by closing the connection.

| Method family | Called | Advertised | Notes |
| --- | ---: | ---: | --- |
| Sessions and layouts | 39 | 44 | Includes ownership, bootstrap, transfer and close |
| Blocks, creators and data connections | 5 | 5 | Terminal and byte streams use separate tickets |
| Saved hosts and target lookup | 4 | 5 | The client filters its own destination lists |
| Client | 6 | 10 | Incoming commands use `client.reply` |
| Server, focus history and help | 2 | 22 | Server version and reverse focus history |
| Terminal | 22 | 22 | Includes clipboard, byte streams, metadata and mode queries |
| Other block creators | 0 | 62 | Browser, viewer, audio, tunnel and onboarding |

Use the [server schemas](https://www.superlogical.com/rex/docs/automate/server-api) for the installed version. Save the catalog and run the [inventory tool](tools/coverage.blood) from the root. It reads source call sites and emits a CSV with file and line references. Review new dynamic dispatch manually.

```sh
rex --autostart=false api call server.version
rex --autostart=false api list --json > bin/rex-api.json
rex --autostart=false api describe session.view --json
rex --autostart=false block types --json
blood run rex/tools/coverage.blood -- bin/rex-api.json > bin/Rex-Protocol-Methods.csv
```

## Verify and hand off

Run from the project root. Follow [build prerequisites and bootstrap](../GUIDE.md#build-and-verify) for a fresh checkout. Bootstrap stages pinned libraries in `pkg/` and copies shared input adapters from `rex/app/` and display adapters from `platform/desktop/` into `compositor/platform/`. Edit the originals and rerun bootstrap after changing an adapter.

```sh
blood check pkg/pty pkg/ui/terminal pkg/kitty wayland shell graphics compositor login linuxvt/input linuxvt rex/app rex/tests
blood lint pkg/pty pkg/ui/terminal pkg/kitty wayland shell graphics compositor login linuxvt/input linuxvt rex/app rex/tests
blood build --release blood_shell.main -o bin/bsh
blood build --release desktop.greeter_main -o bin/blood-greeter
blood build --release blood_login.main -o bin/blood-login
blood build --release blood_rex.main -o bin/blood-rex
blood build --release blood_rex_pty.main -o bin/blood-rex-probe
blood build --release desktop.main -o bin/blood-os
BLOOD_NO_VERDICT_CACHE=1 blood test --release pkg/pty pkg/ui/terminal pkg/kitty wayland shell graphics compositor login linuxvt/input linuxvt rex/app rex/tests --timeout 180
bin/blood-os --preview-panes bin/rex-panes.png
bin/blood-os --preview-palette bin/rex-palette.png
```

With Ladybird installed, set `BLOOD_TEST_LADYBIRD=1` to include the browser tests. Use fresh preview filenames. Run [additional transport checks](tests/loopback.md) when changing endpoints or reconnect logic. Use disposable servers and explicit session and block IDs. Leave the user's desktop and sessions running.

Mark finished tasks `[x]` with a link to evidence. Update remaining work, [desktop controls](../GUIDE.md#run) and the [client guide](CLIENT.md) together.
