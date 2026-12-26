# Blood OS desktop guide

Blood OS is a Linux desktop prototype written in Blood. Graphical sign-in on tty1 opens the desktop. The compositor owns the display, keyboard and pointer and embeds the [Blood Rex client](rex/CLIENT.md).

## Set up and install

Blood OS runs on an existing Linux installation. You can try the GUI without changing how your machine boots or signs in.

1. Install [Blood](https://github.com/anomalyco/blood#get-started) 0.0.23 and the [build dependencies](#build-and-verify). Run these commands as your regular user from the Blood OS root.

   ```console
   blood pkg fetch
   blood build --release desktop.main -o bin/blood-os
   ```

2. Choose one way to try the desktop. Both options use local shells and work without a Rex server. On the native desktop, press **Enter** to open a terminal. Nested mode opens the terminal immediately.

   | Where you are | Command | Exit |
   | --- | --- | --- |
   | Terminal with Kitty graphics support | `bin/blood-os --nested --standalone` | **F12** |
   | Foreground Linux text console with an active display and DRM access | `bin/blood-os --standalone` | **Ctrl+Alt+Esc** |

3. To run the desktop from any directory, link the build into your user account once. Keep the checkout in place and include `$HOME/.local/bin` in your `PATH`. Rebuilding `bin/blood-os` updates the next launch.

   ```console
   mkdir -p "$HOME/.local/bin"
   ln -s "$PWD/bin/blood-os" "$HOME/.local/bin/blood-os"
   export PATH="$HOME/.local/bin:$PATH"
   blood-os --help
   ```

4. **Optional graphical login.** To launch Blood OS after signing in on tty1, follow the [Blood Login installation guide](login/README.md#graphical-sign-in). It covers the greeter build, preview, installation, tty2 recovery and restoring text login. Skip this step to keep your current display manager.

### Update an existing desktop

If you used the old bootstrap, move the generated `compositor/platform/` and `pkg/` directories outside this checkout once. Keep any local edits for comparison. Old files under `compositor/platform/` would otherwise load alongside the new sources.

After updating the checkout, fetch the locked dependencies and rebuild. The last command updates a copied installation and skips a link that already points to this build. Start a new desktop session to use the update. The greeter can stay installed.

```console
blood pkg fetch
blood build --release desktop.main -o bin/blood-os
test bin/blood-os -ef "$HOME/.local/bin/blood-os" || install -Dm755 bin/blood-os "$HOME/.local/bin/blood-os"
```

### Browser profiles after an upgrade

No setup is required. New accounts use Chromium’s usual profile and Ladybird’s `blood-os` profile in every space. Existing shared profiles and earlier selections stay in use.

On the first desktop login after an upgrade, Blood OS checks each browser separately. If only numbered profiles exist, it prefers those with personal bookmarks and chooses the most recently updated one using settings and bookmark timestamps. With no personal bookmarks, it uses the latest saved settings. The desktop remembers that choice across spaces and logins. It uses the selected profile in place and leaves the others intact.

### Keyboard defaults

On the native desktop, hold **Caps Lock** as **Left Ctrl**. For example, **Caps Lock+C** sends **Ctrl+C** in the terminal and **Caps Lock+Alt+Esc** exits the desktop. This applies to the embedded Rex client and native Wayland apps on every launch. Both physical Ctrl keys still work.

The login screen, other virtual consoles and the separate `blood-rex` program keep their usual keyboard mapping. Nested mode receives keyboard input from the host terminal. No system-wide remap or `sudo` is needed for this shortcut.

## Launcher and spaces

Press **Command+Space** to open the launcher. Type to filter results, use **↑/↓** to select, then press **Enter** or click a result. **Esc** goes back or dismisses the launcher. Results include installed applications, open windows across spaces, local Rex sessions, files, commands and settings. Select a window to focus it in its original space. Select a session to attach it in the current space.

Click the **blood drop** at the top left for System Settings, About Blood OS and Log Out. Rex sessions also offer Blood Vitals, which opens the installed `vitals` dashboard in a new session. The native desktop includes Sleep, Restart and Shut Down. These actions and Log Out ask for confirmation with Cancel selected. Sleep leaves the session unlocked.

The launcher checks the user and system XDG applications directories when opened. It reads visible `.desktop` entries with an executable `Exec` command. Terminal applications open in a new Rex session and require Rex mode. Files appear after two characters. Search covers visible filenames in your home directory and below Desktop, Documents, Downloads, Pictures, Videos and Music. It checks up to 48 folders and 4,096 files and shows up to 40 file matches. It never searches file contents.

### Desktop settings

Open **Blood menu → System Settings** or search for **System Settings** with **Command+Space**. Select a section in the sidebar or use **Tab** and **Shift+Tab**. Drag sliders in Display and Trackpad, or select a row with **↑/↓** and adjust with **←/→**. **Enter** cycles a value or opens a panel. Type to search across settings. **Esc** returns from search or closes the panel.

Blood OS saves desktop preferences in `$XDG_CONFIG_HOME/blood-os/desktop.conf` (normally `~/.config/blood-os/desktop.conf`). Brightness controls use the live hardware levels.

| Setting | Choices |
| --- | --- |
| Appearance | Rose, mint or blue accents |
| Wallpaper | Configured photo, generated background or solid midnight |
| Display scale | 85%, 100%, 125% or 150% of the native desktop font size, starting at the next login. Small screens fall back to the standard size. |
| Launcher shortcut | Command+Space, optionally also Alt+Space |
| Default browser | Ladybird or Chromium for Command+B when no app is open |
| Open files with | System associations through `xdg-open` or the chosen browser |
| Trackpad · Sensitivity | Base two-finger scroll speed, initially 25% |
| Trackpad · Swipe boost | Extra speed for fast gestures, initially up to 30 percentage points |
| Trackpad · Half boost speed | Speed at which half the boost applies, initially 500 input units per second |
| Trackpad · Gesture timeout | Pause that resets acceleration, initially 50 ms |
| Screen brightness | 5–100% on the built-in display |
| Keyboard brightness | 0–100%, with 0 turning off the backlight |

Search for **brightness**, select a row with **↑/↓** and adjust it with **←/→**. Each press changes the level by five percentage points or one hardware step on keyboards with fewer levels. The native desktop uses systemd-logind through `busctl`. A missing backlight appears as **Unavailable**.

Run `blood-os settings brightness` to read both percentages as JSON. Use `blood-os settings brightness --screen 75 --keyboard 25` to change both, or omit either flag to leave that device alone.

The browser and file choices apply to Blood OS. Rex window size, tab numbers and sidebar state are per space. Settings also includes the clock, Wi-Fi, Bluetooth, battery, Tailnet and screen capture.

Press **Command+Space**, type **trackpad**, then use **↑/↓** to select a setting and **←/→** to adjust it. Changes apply immediately across spaces. Lower sensitivity for finer movement or reduce swipe boost if flicks travel too far. For a linear response, set boost to zero. At 100% sensitivity with zero boost, the desktop forwards the original movement.

These controls affect two-finger scrolling in Wayland apps and the embedded Rex terminal, including Codex. Chromium receives continuous movement. Ladybird and terminal programs scroll in whole steps, so small movements can accumulate before the page moves. Physical mouse wheels use their existing speed.

Run `blood-os settings trackpad` to inspect the saved settings as JSON. For example, `blood-os settings trackpad --sensitivity 20 --boost 25` changes two values and prints the result. Use `--help` for ranges and units. The running desktop picks up changes in about one second, including in an open Settings panel. Agents can run `blood-os __agent_prompt` for guidance from the installed version.

### Spaces and windows

Click the clock or choose **Settings → Time zone**. Search for a city such as Denver or type **Mountain Time**. The desktop clock and capture filenames follow the city's daylight saving rules across all spaces. The choice persists in `$XDG_CONFIG_HOME/blood-os/timezone` (normally `~/.config/blood-os/timezone`). Choose **System default** to follow the machine again. The login screen and applications keep their own time settings.

**Command+1–9** switches desktop spaces from Rex or a graphical app. The top bar highlights the current space’s number even when it’s empty. When you leave an empty space, its number disappears. Spaces with a running terminal or app stay visible and clickable. A new space starts empty and opens no shells until you choose one.

For example, leave Rex in space 1, press **Command+2**, then press **Command+Space**, type **Chromium**, and press **Enter**. Chromium uses your usual profile in every space. If either browser is already open, the launcher switches to its window. **Command+1** returns to Rex. **Command+Tab** cycles windows within a space and briefly shows window previews. Click a preview to focus that window. You can open Rex, Chromium, or Ladybird in any space. Spaces are local to this login. Rex sessions are shared, so select **New session** for an independent shell or choose an existing session to see the same work.

| Window action | Shortcut |
| --- | --- |
| Snap the focused window to the left or right half | **Control+Command+←/→** |
| Move the divider by four character cells | **Control+Command+Shift+←/→** |
| Maximize a tiled window | **Command+Enter** |

Snap two windows to opposite sides to work side by side. Click the other side to focus it. A floating Rex window also snaps when you drag its title bar to a side edge and maximizes when you drag to the top. Tiling requires at least 80 columns and respects application size limits.

## Blood Shell and Ladybird

New local terminals use [Blood Shell](shell/README.md) when `~/.local/bin/bsh` is executable. In Rex, new Blood Shell tabs display `bsh` and the current directory. The path updates at each prompt. Without it, standalone terminals use Bash and persistent terminals use the Rex server default. Existing terminals keep their shell. Run `bash` for Bash syntax or set `BLOOD_REX_SHELL=/bin/bash` before starting the desktop to override the default.

When a Mac or CLI client creates a blank session on this Linux host, the server can start the account login shell directly. The [Rex login hook](shell/README.md#select-blood-shell-in-rex) starts `bsh` in those new sessions, tabs and splits while preserving the Bash account used by the greeter.

At the 🩸 prompt, try `= 6i64 * 7` or `run examples/hello.blood "Blood OS"` from the repository root.

In a new local terminal on Blood OS, run `ladybird https://example.org`. **Ctrl+L** focuses the address bar and **Ctrl+Q** closes the browser. This uses Ladybird's normal profile. Use `ladybird --temporary-profile https://example.org` for a disposable one.

## Wayland display

The desktop starts a private Wayland display for each space by default. The [Rex client](rex/app/embedded.blood) has its own Wayland window. New local shells in Rex and in standalone mode inherit the space's display address. A remote shell uses its own host's environment.

After updating the desktop, start a new desktop session and open a new shell. Reattaching a persistent shell preserves its previous environment. Run `blood-os --wayland-info` in a fresh shell to check the live connection. To try the new build without ending an older session, run `blood-os --nested --standalone` in a Kitty graphics terminal and launch Ladybird inside it. **F12** exits nested mode.

If Ladybird appears inside a terminal, the installed wrapper may have selected terminal mode because the shell had no graphical display address. **Command+Space → Ladybird** uses the same saved Ladybird profile in every space. The desktop uses 175% scale at 2560×1600 and lets Ladybird select GPU painting when available. **Ctrl+L** focuses the address bar. **Ctrl+Q** closes the browser. **Super+B** opens the selected browser if no external app is open, otherwise it toggles the front app. See [Wayland setup, controls and troubleshooting](wayland/README.md).

## Run

From a foreground Linux text console, run `bin/blood-os` as your login user. Graphical sign-in opens the desktop. Press **Enter** to open Rex with the sidebar visible. Rex resumes the newest listed session with a terminal. If none is running, click **New Session** or press **Super+N**. On Apple keyboards, **Command** is **Super**.

Press **Command+W** to close the focused Rex pane. Other panes in the tab stay open. **Command+Shift+W** closes the whole tab. Rex asks before closing the final pane of the last tab.

**Command+Q** quits the entire Rex client and leaves its server sessions running. Click the red button or press **Alt+F4** to hide the window while keeping the client attached. Press **Enter** on the desktop to resume Rex.

**Command+/** toggles the right sidebar. **Local** and each saved host contain sessions. Each muted session name sits above its tabs. Click a host or session name to fold or unfold it. Click a tab with a terminal or app icon to focus it. The highlighted tab receives your typing. You can switch directly between tabs on different hosts while keeping the same sidebar open.

**Drag a name to reorder the sidebar.** Release at the purple line, or press **Esc** to cancel. Hold near the top or bottom to scroll. Drag a tab within its session, a session within its group, or a named group above or below another group on the same host. All the panes in a tab move together. The focused terminal keeps receiving your typing. To transfer a tab between sessions, right-click it and choose **Move to Session**.

Rex shares tab, session and named group order with other clients of that server. Drag saved hosts to arrange them on this desktop. **Local** stays first and **Other sessions** stays below the named groups. The saved-host order lives in `$XDG_CONFIG_HOME/blood-os/rex-host-order.json` (normally `~/.config/blood-os/rex-host-order.json`). Clear the filter and leave the eye view to reorder items.

The eye button groups terminals by **Needs attention**, **Working** and **Done**. Click it again to return to the previous scroll position. In a long session list, scroll with the wheel or touchpad, then drag the scrollbar to move farther. It fades when you stop.

If **Waiting for shared Rex** appears when opening Rex, the desktop is waiting for the server your other devices use. Choose **Local** to work offline. Tabs created there stay on this machine. To use the shared server once it is ready, open Rex in a fresh desktop space.

| Action | Mouse | Keyboard |
| --- | --- | --- |
| Show or hide the sidebar | Click the panel icon at the right end of the title bar | **Super+/** |
| Find a session | Click the filter icon at the bottom left of the sidebar | **Super+K** in Rex |
| Edit the current filter | Click the filter text | **Super+Alt+F** |
| Toggle activity | Click the eye | **Super+.** |
| Resume or switch | Click a tab under its session name | In search, type a name or ID, then **↑/↓** and **Enter** |
| Rename a session on the current host | Right-click the session and choose **Rename Session** | **Super+R** for the current session, or **F2** or **Super+R** for a selected sidebar search result |
| Create a session | Click the stacked windows with a **+** at the bottom for the active host. Type a name in the filter first to name it. To start a shell on this computer, hover over **Local** and click its stacked windows | **Super+N** or **Enter** when a name has no matches |
| Create a session on a saved host | Hover over the host and click **+**, or expand an empty host and click **New session** | **Super+Alt+N**, filter the hosts, press **Enter** to open one, then **Enter** on **New session** |
| Clear the filter | Click **×** in the search field | **Ctrl+U** |
| Return to the shell | Click the terminal | **Esc** while searching also clears the filter |
| Create a group | Hover over **Local** while connected locally and click **+ Group** | **Command+Space**, search for **New session group** |
| Add to a group | Click **+ Session** beside the group name and enter a session name | Search for `Group / Name` and press **Super+N** |
| Add a block | Click **+** at the top of the sidebar | **Command+Space**, search for **New block** |
| Select or add a tab | Click a terminal to select it. Hover over the session name and click **+** to add a tab, or right-click and choose **New Tab in Session** | **Alt+1–9** selects or opens a tab. **Super+T** adds one. **Ctrl+Tab** and **Ctrl+Shift+Tab** cycle through tabs. **Super+[** and **Super+]** work with or without **Shift** |
| Split the focused pane | Click the vertical or horizontal split button | **Super+D** or **Super+E** splits right. Add **Shift** to split down. **Super+Alt+Shift+arrow** splits in any direction |
| Change pane focus | Click a pane | **Super+Alt+arrow** moves by direction. **Super+Alt+[** and **Super+Alt+]** cycle in layout order |
| Resize a pane | Drag a divider | **Super+Shift+arrow** moves the divider |
| Float the focused split | With the sidebar open, click the overlapping windows between Split and Zoom | **Super+P**, search for **Float Current Pane** |
| Zoom or restore | Click the diagonal arrows | **Super+Shift+Enter** or **Super+Z** |
| Find a command | Click **⌘** at the top of the sidebar | **Super+P** |
| Close a pane or tab | Hover over a terminal and click **×** to close that pane. The **×** on a numbered tab closes all its panes | **Super+W** or **Ctrl+Super+W** closes a pane. **Super+Shift+W** or **Super+Alt+W** closes a tab. When prompted, **Enter** confirms and **Esc** cancels |
| Close a session | Right-click the session name, choose **Close Session** and confirm | **Command+Space**, choose **Close session**, then **Enter** to confirm or **Esc** to cancel |

Closing a session closes every tab and disconnects peers. Use **Ctrl+]** to detach and leave the session running.

When the active session closes or loses its last tab, the Rex window stays open. Rex returns to your previous terminal on the same host or focuses another available session. If none remain, the sidebar and **New Session** stay available. Press **Super+Shift+T** within 30 seconds to undo a close, even after Rex automatically switches sessions.

Right-click the active terminal in the sidebar to move it. **Move Pane Beside…** puts just that pane to the right of a terminal you choose in the same session, including one in another tab. **Move Tab to Session…** moves the whole tab with all its panes and follows it to the selected session on this host.

**+ Group** picks a random name, such as `quiet-meadow`, and creates the group's first session, called **Main**. Groups use the shared Rex label format `Group / Session` with a space on each side of the slash. Rename an existing session to `Work / Logs` to put it in **Work**, or remove the prefix to take it out. Groups disappear when their last session leaves. Search shows the full labels. The top **+** menu offers terminal splits, a new tab, a floating terminal and available server blocks.

Click the filter icon at the bottom left to search session names, IDs and terminal titles. Exact session names come first. A short ID distinguishes duplicate names. Search with the full ID or at least four characters from it. Clearing the filter brings hosts back. Clicking a result keeps the list and filter in place and sends typing to the selected shell. **Enter** opens the selection and hides the sidebar. Other shells keep running.

When renaming, type to replace the selected name or use the arrow keys to edit it. Press **Enter** to save or **Esc** to cancel. The name changes on the Rex server, so other clients see the update. Renaming a background session keeps the active shell in place.

The numbers in the desktop bar switch spaces. The native Rex title bar starts with tab numbers hidden. Press **Super+0** to show or hide them. Each tab can contain multiple panes. Right-click a session in the sidebar to move or rename it without leaving the current shell. Hover over a session name and click the chevron to collapse or expand its terminals. Search and the eye view include collapsed terminals.

The [command palette](rex/CLIENT.md#windows-and-panes) also lets you find, label, move or swap panes, reorder windows and sessions, open files on the current server and control who sets a shared terminal's size. Choose **Detach Pane and Keep Running** to hide a shell and **Restore Detached Pane** to bring it back beside the focused pane.

Drag over text to copy it, including in Codex. Clicks and scrolling still work while using mouse-aware programs. Hold **Shift** while dragging to send the drag to the program. **Super+C** copies the selection again and **Super+V** pastes into the focused terminal. The desktop shares UTF-8 text across Rex sessions, standalone shells, spaces and Wayland applications. In Ladybird, **Super+C**, **Super+X** and **Super+V** work alongside the usual Ctrl shortcuts. See [clipboard and file controls](rex/CLIENT.md#copy-paste-and-files).

On taller displays the sidebar lists each session’s terminals under its name. Pause over a clipped title or path to read it. Codex conversations have a white badge, Neovim has a blue badge and shells have a green prompt. A blue dot on a badge marks an unread tab. Explicit window and pane labels take priority in the title bar. Otherwise, the window shows the active title while the sidebar is open and the session name when it is hidden. For terminals without a title, the sidebar uses the foreground process name and the shell’s working directory when available. Search matches program titles as well as session names. Rename changes the session name.

The desktop and embedded Rex controls use the terminal’s monospace font. Local terminals and remote previews share a dark palette for the 16 standard ANSI colors. Applications can override those colors or supply their own RGB values.

The sidebar and numbered tabs show [Rex program status](https://www.superlogical.com/rex/docs/build/program-status). Animated dots beside a conversation and a spinner in its tab mean work is in progress. The dots disappear when Codex is idle. A green check means done and a red cross means error. Amber icons indicate a question, permission request (shield), sign-in request (lock) or other wait (pause). The sidebar shows each terminal’s status separately. The eye view puts the most recent updates first within each group. On a numbered tab with several panes, requests for input take priority, followed by errors, work in progress, completion and idle.

Click a saved host to expand or collapse it. Reopen a group to refresh its session list. Click a tab under a session to control it in the main terminal. Check the **Live** host name in the title before typing.

To start a shell, click **+** beside a saved host. An empty host also shows **New session** inside the group. In the separate host browser, choose **New session** or press **Super+N**. If a connection fails, press **R** to check the list before trying again.

Session creation, switching, renaming and file actions now use that host. **Super+Shift+L** returns to the original local session. If a disconnect interrupts input, check the terminal before pressing **Enter** to resume. See [saved hosts and recovery](rex/CLIENT.md#saved-hosts-and-recovery).

The active space number shares a rounded highlight with the red, yellow and green window controls. Hover over the controls to see their symbols. They operate the focused Wayland app or maximized Rex window. When the space numbers are hidden, the controls sit beside the Blood OS icon. A floating Rex window keeps them in its title bar. Browsers may also draw their own buttons inside the tab strip.

| Button | Action | Shortcut |
| --- | --- | --- |
| Red | Close the focused window | **Alt+F4** |
| Yellow | Minimize to an icon beside the space number | **Command+M** |
| Green | Enter or leave full screen within the desktop work area | **Control+Command+F** |
| Option-click green | Zoom or restore the window | **Command+Enter** |

Minimized windows keep running. Hover over an icon to see the window title. Click to switch to its space and restore the window, or use **Command+Tab** in that space. If the icons run out of room, click the count or **…** in the bar for a list. Scroll or use the arrow keys to select a window.

Right-click an icon or a window in the list for **Restore**, **Close** or **Quit**. **Close** asks the app to close just that window. **Quit** asks the Wayland client to close all its windows on that connection, like **Command+Q**. The icon stays until the window closes or is restored. If an app needs you to save changes, restore it to answer the prompt.

In Rex, **Close** hides the window and **Quit** detaches the client. Your Rex sessions keep running. In `--standalone` mode, the menu marks **Quit** as **End local shells**. It hangs up that space's local shells, so save your work first.

**Super+Shift+Space** returns from an app or switches between Rex and the desktop while the shell keeps running. **Ctrl+Alt+Esc** exits the desktop and ends a graphical login. **Ctrl+Alt+Fn** switches virtual consoles.

Press **Command+Shift+5** (**Super+Shift+5**) or click the circular button near the clock to open the screen capture toolbar on the desktop or in Rex. Press **Esc** or click outside to cancel.

| Action | Mouse | Keyboard |
| --- | --- | --- |
| Save a full-screen PNG to `~/Pictures/Screenshots/` | Click **Capture** | **Enter** |
| Start a silent full-screen movie | Click **Record** | **R** |
| Stop and save the movie to `~/Videos/Recordings/` | Click the red stop button near the clock | **Command+Shift+5** |

The desktop bar shows elapsed time while recording and briefly shows the filename or an error after capture. Captures stay local and include the native pointer. In nested mode the host pointer is outside the captured image. Movies use QuickTime Photo-JPEG with up to 20 changed frames per second. Long recordings with constant motion can use substantial disk space. To share feedback with Codex in this workspace, ask it to look at your latest screenshot.

### Tailnet

Open **Settings → Tailnet** or search for **WireGuard** to connect, confirm a disconnect or view peer names, addresses and online status. With the [private Blood Rex service](tailnet/GUIDE.md#private-rex-service) installed, these controls manage the Rex tunnel. Disconnecting it ends remote access through that endpoint. Blood OS prefers its Rex socket when available. The system-wide service remains available for machines without the private service.

### Wi-Fi, Bluetooth and power

Click the status icons beside the clock, or press **Super+Space** and search for **wifi**, **bluetooth** or **battery**. Settings contains the same controls on narrow screens. Use the arrow keys to move, **Enter** to choose and **Esc** to cancel. Each desktop controls the hardware of the machine running Blood OS.

- **Wi-Fi** shows the connected network, signal strengths and security. Choose **Scan for networks** to refresh the list. Choose a network and press **Enter** to join. For a secured network, type its password or leave the field empty to try a saved key. NetworkManager handles connection profiles. Use `nmtui` for hidden networks and advanced authentication.
- **Bluetooth** shows connected and paired devices first. Select a connected device to disconnect, a paired device to reconnect or **Find devices** to scan. Select a nearby device to request pairing. Only approve a matching code shown on both devices. More complex PIN flows may require `bluetoothctl`.
- **Battery** shows the charge, power source, estimated remaining time, power draw, full capacity relative to design and cycles when the hardware provides them. The gauge turns red at 15% or below when unplugged. Blood OS checks Linux power supplies every five seconds and hides the gauge if no system battery reports a percentage.

The desktop reads cached status with `/usr/bin/nmcli` and `/usr/bin/busctl`. Bluetooth actions use `/usr/bin/bluetoothctl`. Radio operations use the signed-in user's existing permissions. Passwords go to NetworkManager's client through standard input. The local desktop log records the operation and outcome and omits network names, device IDs and credentials.

### Clipboard and Neovim

In a fresh Blood OS shell, `blood-os --copy` reads stdin and `blood-os --paste` writes the current text to stdout. Both preserve trailing newlines. The desktop holds one UTF-8 selection in memory, accessible through a same-user socket in the private runtime directory. The limit is 4 MiB minus 12 bytes reserved for terminal paste delimiters. Logging out clears the text. Each nested desktop has a separate socket.

```console
echo "From Blood Shell" | blood-os --copy
blood-os --paste
```

For Neovim, put the following local provider before the SSH or Rex fallback in your options file. Keep the existing remote provider in an `elseif` branch. Open a fresh local shell and restart Neovim after changing the provider. Use `yy` to copy a line, `y` in visual mode to copy a selection and `p` to paste. Both `"+` and `"*` use the desktop clipboard.

```lua
vim.opt.clipboard = "unnamedplus"
local ssh = vim.env.SSH_TTY or vim.env.SSH_CONNECTION
local socket = not ssh and vim.env.BLOOD_OS_CLIPBOARD
local clip = socket and vim.uv.fs_stat(socket)
if clip and clip.type == "socket" and clip.uid == vim.uv.getuid() and vim.fn.executable("blood-os") == 1 then
  local copy, paste = { "blood-os", "--copy" }, { "blood-os", "--paste" }
  vim.g.clipboard = {
    name = "Blood OS",
    copy = { ["+"] = copy, ["*"] = copy },
    paste = { ["+"] = paste, ["*"] = paste },
    cache_enabled = 0,
  }
end
```

Run `:echo provider#clipboard#Executable()` in Neovim to check for `Blood OS`. Reattaching a Rex shell preserves its environment. If `printenv BLOOD_OS_CLIPBOARD` prints nothing, use **Super+T** to open a fresh local tab in the updated desktop and start Neovim there.

Remote hosts receive no local clipboard address. For an OSC 52 yank in a remote Rex program, choose **Copy Program Clipboard** from **Super+P** to bring the text into the desktop. Paste into a remote terminal with **Super+V**.

### Native and nested sessions

Use `bin/blood-os --standalone` for local shells or `bin/blood-os -s LABEL` to open an existing Rex session immediately. Native mode needs a foreground text VT with an active mode, DRM access, a supported keyboard layout and a monospace font. Keyboard controls remain available if logind declines pointer access.

To try the windowed terminal inside a Rex tab or another terminal with Kitty graphics support, run

```console
bin/blood-os --nested --standalone
```

Drag the title bar to move the window. Option-click the green button or press **Super+Enter** to maximize and restore. **F12** exits the nested desktop. In standalone mode, closing the desktop ends its local shells.

For persistent sessions, use `--nested` to open session search or `--nested -s LABEL` to resume a session. The client rejects attempts to attach to the session running the nested desktop.

## Desktop logs

Logging starts automatically with the native desktop. When something feels wrong, press **Command+Space**, type **mark issue** and press **Enter**. This puts a marker in the local journal with the space, app category, recording status and recent desktop timings. It leaves your app and any screen recording running. From a terminal, `blood-os --mark` adds a timestamp only. A command marker uses `space=0` because a shell can outlive the space that started it.

Run `blood-os --logs` to review events for your account in the desktop time zone. Look for **Issue marked**. The command merges the last 100 desktop records, up to 30 crash records for Blood OS, Rex and Ladybird, and the last 10 markers. Busy frame reports cannot crowd crashes or markers out of their own lists. The journal controls retention and access.

The native desktop records Ladybird launches and exits, Wayland protocol errors, Rex connection changes and saved host session counts. A count of zero means the host answered. A directory failure means the list could not be loaded. The event descriptions omit host and session names, URLs, window titles, terminal text, clipboard contents and keystrokes.

**Slow frame** means desktop processing took at least 50 ms. Timing excludes the wait for input. The report breaks down work on other spaces, Rex, Wayland and display updates, including screen capture. Each space reports at most one slow frame every 30 seconds. `suppressed` counts additional slow frames since the previous report.

**Busy desktop** summarizes sustained work across spaces at most once a minute. It appears when processing took at least 20% of the interval, at least 12 passes took over 16 ms, or at least three took 50 ms or more. `updates` counts display updates. `work_ms` is elapsed processing time within `window_ms`, including time waiting on services during a pass. `peak_ms` is the longest pass. A launcher marker includes the current and preceding 30-second intervals when available.

Watch live desktop events with `journalctl --user -t blood-os -f -o cat`. Set `BLOOD_OS_LOG=0` when launching the desktop to disable these diagnostics. Nested sessions and offline previews log only with `BLOOD_OS_LOG=1`. Keep full journal exports, core dumps and [verbose browser traces](wayland/README.md) private. They can contain application data that the summary omits.

## Desktop wallpaper

Place a JPEG at `~/.config/blood-os/wallpaper.jpg` (or `$XDG_CONFIG_HOME/blood-os/wallpaper.jpg` if set). Native and nested desktops load it at startup and center-crop it to fill the screen. Preview the result with `bin/blood-os --desktop-preview desktop.png` using a new output filename. If the image is missing or cannot be loaded, the desktop uses the mountain background.

## GPU wallpaper

Edit the GLSL fragment shader in [wallpaper.blood](compositor/wallpaper.blood). Build and render a frame without taking over a console or starting Rex. Use a new output filename.

```console
blood build --release desktop.main -o bin/blood-os
bin/blood-os --gpu-preview wallpaper.png
```

The [Blood graphics package](graphics/gpu.blood) opens a DRM render node through GBM and creates a surfaceless EGL context for OpenGL ES 3. When no photo loads, the shader draws the mountain background once at startup. The desktop reads the result into the CPU canvas and releases the GPU context. The CPU composites the window, controls and pointer for DRM/KMS output. If GPU rendering fails, the desktop draws the wallpaper on the CPU. The GPU preview reports the renderer and requires hardware rendering.

Blood OS and the greeter use [linuxvt](linuxvt/) for display ownership, VT switching and font rendering. The desktop supplies glyphs to the embedded Rex window. The separate `blood-rex` executable draws through a terminal and shares the [VT input driver](linuxvt/input/) and [console package](platform/console/) with the desktop. It needs no DRM device or display privileges.

## Reproduce the preview

```console
bin/blood-os --preview desktop.png
bin/blood-os --preview-panes panes.png
bin/blood-os --preview-activity activity.png
bin/blood-os --preview-session-menu session-menu.png
bin/blood-os --preview-tab-menu tab-menu.png
bin/blood-os --preview-palette palette.png
bin/blood-os --preview-launcher launcher.png
bin/blood-os --preview-system-menu menu.png
bin/blood-os --preview-settings settings.png
```

Use new filenames. Each command connects the embedded client to a temporary Rex server and saves the rendered pixels. The panes, palette and launcher scenes show a nested split. The temporary server has its own home, socket and state. It does not attach to your existing sessions.

Run `bin/blood-os --wayland-preview browser.png` to check the installed Ladybird with an offline page, mouse, keyboard, clipboard and popup test. It uses a temporary browser profile.

### Capture a Rex interaction sequence offscreen

From the Blood OS checkout on Linux, run the following with the build and test dependencies below. Use a fresh private directory for each run.

```sh
frames=$(mktemp -d /tmp/blood-rex-frames.XXXXXXXX) &&
  BLOOD_REX_FRAMES="$frames" BLOOD_NO_VERDICT_CACHE=1 \
  blood test --release compositor -k 'isolated Rex frame sequence' --timeout 90
printf 'Frame directory %s\n' "$frames"
```

Open `index.html` in the output directory and keep it with all 201 PNGs. Select **Session header**, **Hover controls**, **Tab changes**, **Drag to reorder**, **Saved host**, **Context menus**, **Tab rename**, **Floating pane** or **Window**. Play at 1× or slow down and step with the arrow keys. **Sidebar detail** magnifies both sidebars. Drag either one vertically to line up the rows.

The renderer samples each transition every 16 ms. Session and host disclosure and tab changes settle over 320 ms. Hover controls fade in over 96 ms and out over 128 ms. Floating pane minimization runs for 128 ms. **Saved host** pauses the test connection while the host reopens so you can see which tabs appear before the refresh arrives. The pauses between actions are staged.

For a side-by-side comparison, choose **Load native Rex reference** and select a local screenshot or a browser-compatible recording of the same action. For video, pause on the first visible change, step Blood to the corresponding frame and click **Align here**. Play or step through that transition. Re-align for the next action since the pauses are staged. Switching scenes clears alignment. The viewer uses local files and needs no web server. Browser playback may skip frames. Use a live capture to compare frame pacing.

The original numbered PNGs remain available. Frames 01–05 cover tab hover, right-click and rename dismissal. Frames 06–09 cover a floating terminal and its chip. Frames 10–11 show whole-window minimize and restore.

The test uses the checkout's compositor, an offscreen 1440 × 900 console and two temporary Rex servers with private homes and Unix sockets. It needs no graphical login. Each saved PNG is decoded and checked against the composed frame. The test leaves the PNGs in your directory, including any completed before a failure. Existing names are never overwritten. Delete the directory when finished. Omit `BLOOD_REX_FRAMES` to exercise the same interactions without saving images. Disabling the verdict cache makes Blood execute the test even after a recent pass.

To add a checkpoint, edit [the frame sequence](compositor/rex_frames_tests.blood). Drive input with `pointer_report`, `click_at`, `handle_key` or `desktop_paste`, advance the desktop with `desktop_turn`, check the expected state and call `rex_frame` with a unique name. The scenario uses fixture commands and sampled animation times. Fonts, shell output and activity can vary. Use a live recording to investigate physical input or frame pacing.

### Drive a private Rex surface one action at a time

From the checkout root, start a test that holds the same offscreen three-pane fixture open. The runner creates a **new** mode 0700 directory for this run. Leave `BLOOD_REX_FRAMES` unset.

```sh
work=$(mktemp -d /tmp/rex-agent.XXXXXXXX) || exit 1
ui="$work/ui"
BLOOD_REX_AGENT="$ui" BLOOD_NO_VERDICT_CACHE=1 \
  blood test --release compositor -k 'isolated Rex frame sequence' --timeout 420 &
runner=$!
printf 'Inspect %s/0.png once 0.ok exists\n' "$ui"
```

Read `0.png` for the starting state. Supply a single UTF-8 command of at most 1024 bytes by renaming a complete file into place in the same directory. For example, after inspecting the initial frame, right-click a tab with the following command.

```sh
printf '%s\n' 'right 1310 231' > "$ui/request" && mv "$ui/request" "$ui/1.in"
```

Wait for `1.ok` before reading `1.png`. Choose the next action from the actual pixels. Publish it as `2.in`, then continue in order. An invalid request produces `N.error`, consumes that number and leaves the UI unchanged. Stop waiting if the process exits or `closed` appears. Use one driver and never reuse the directory.

| Input | Effect |
|---|---|
| `observe` | Service pending events and render again |
| `move X Y`, `click X Y`, `right X Y` | Hover, left click or right click at absolute pixels from the top left of the 1440 × 900 frame |
| `press X Y`, `move X Y`, `release X Y` | Drag across multiple observations |
| `scroll-up X Y`, `scroll-down X Y` | Scroll at the pointer |
| `key NAME` | Send press and release for escape, enter, backspace, tab, up, down, left, right, super+p, super+r or super+t |
| `text VALUE` | Paste a single line into an open menu, search or picker. Shell text is rejected. |
| `advance MS` | Advance the presentation clock by 0–2000 ms. Use successive 16 ms steps for transitions. |
| `quit` | End the test and write `closed` |

The runner freezes the presentation clock between commands. The private shell and server continue running. If a reply is still pending, send `observe` or `advance 16`. The loop ends after 90 idle seconds, five minutes total or 100 commands. Send `quit` as the next numbered request and run `wait "$runner"` for normal cleanup. The temporary server, home and socket are retired. Delete your private work directory when finished with the frames and command files.

The driver is test-only and uses a local directory, with no network listener or live desktop input. The test runs with your user account’s normal filesystem permissions. Use trusted commands and synthetic data. Input files and images may contain typed text. See [the driver](compositor/rex_agent_tests.blood) for the exact input rules.

To exercise the saved-host sidebar, use this variant in place of the three-pane fixture. It starts a private peer named `tower` on a temporary Unix socket. The same numbered commands and cleanup apply. Click the globe row, send `advance 320` to run the disclosure animation and use `observe` until the child session and its tab appear. Click the host name twice to hide and restore the list. Run the test without the environment variable for its normal connection assertions.

```sh
work=$(mktemp -d /tmp/rex-host.XXXXXXXX) || exit 1
ui="$work/ui"
BLOOD_REX_HOST_AGENT="$ui" BLOOD_NO_VERDICT_CACHE=1 \
  blood test --release compositor -k 'desktop directly connects to a saved host' --timeout 420 &
runner=$!
```

## Project layout

[workspace.blood](workspace.blood) lists the local packages. Each package declares its dependencies in `package.blood`. The compositor has separate entry points for the desktop, greeter and simulators.

| Area | Where to work |
| --- | --- |
| Desktop and sign-in | [compositor/](compositor/) owns the desktop, display and [greeter](compositor/signin/). [login/](login/) starts the login session. |
| Applications | [rex/app/](rex/app/) provides the embedded and standalone Rex client. [shell/](shell/) contains Blood Shell and its [prompt and search tools](shell/tools/). |
| Display and input | [graphics/](graphics/), [linuxvt/](linuxvt/) and [wayland/](wayland/) handle rendering, Linux virtual terminals and the Wayland server. |
| Shared Linux code | [platform/](platform/README.md) contains the console, PTY and Kitty graphics packages. Its [simulator](platform/simulator/) supports desktop and [Rex integration tests](rex/tests/). |
| Networking | [tailnet/](tailnet/GUIDE.md) builds the helper and pinned node CLI. [platform/tailnet/](platform/tailnet/) defines the OS services. [rex/tailnet/](rex/tailnet/) handles remote access and HTTPS. |

Declare libraries from Blood with `source: .Blood`. After changing dependencies, run `blood pkg lock` and commit [package.lock](package.lock) with the manifests. Use `blood pkg why vt` to see which packages depend on `vt` and which revision they use.

## Build and verify

Build on little-endian 64-bit Linux with Blood 0.0.23, Git and Clang. The Blood Rex client, console driver and fixtures live in this repository. Install the separate [Rex](https://www.superlogical.com/rex/docs) CLI and server for persistent sessions, the live desktop preview and integration tests.

[workspace.blood](workspace.blood) pins the compiler. If you have another version installed, run `blood toolchain install 0.0.23`. The first `blood pkg fetch` downloads the libraries in [package.lock](package.lock) to Blood’s cache. You can skip cloning the Blood source repository. Once the cache is populated, `blood pkg fetch --offline` verifies the dependencies without network access.

Install the development files for libdrm, GBM, EGL, GLESv2 with ES 3 support, FreeType, Fontconfig, libinput, libudev, libsystemd and PAM. The [Rex HTTPS listener](tailnet/GUIDE.md) and its tests also use OpenSSL and libevent with TLS support. The desktop needs a monospace font. The [Blood Shell](shell/README.md) editor uses Blood's terminal and TUI packages. The [Linux PTY backend](platform/README.md) uses glibc 2.36 or newer for pidfds. The console tests also use kbd's `loadkeys`.

On Arch Linux with a working graphics stack, these packages cover the common build and test dependencies. Keep the Mesa or other GBM provider appropriate for your hardware. Check that `fc-match monospace` finds a font and `blood --version` reports the expected compiler.

```console
sudo pacman -S --needed git tar clang bash kbd libdrm libglvnd freetype2 fontconfig harfbuzz noto-fonts-emoji libinput systemd-libs pam openssl libevent
```

For the full build and test suite, run [the verification script](tools/verify.blood) from the repository root.

```console
blood run tools/verify.blood
```

The script fetches dependencies, builds all seven release binaries in `bin/`, runs the release tests with cached verdicts disabled, then runs `blood check` and `blood lint`. It prints each command and stops on the first failure. If you linked installed commands to `bin/`, the next launch uses the new build.

The tests exercise the release binaries with private PTYs and Rex servers. The [console simulators](platform/simulator/) build separate executables with virtual input and display devices.

Set `BLOOD_TEST_CHROMIUM=1` to test Chromium launch, focus, tiling and previews with an isolated profile. To exercise the installed Ladybird through both the Wayland display and the terminal renderer, set `BLOOD_TEST_LADYBIRD=1` and `BLOOD_NO_VERDICT_CACHE=1` for the compositor and Rex tests. Both use local pages and temporary browser profiles.

For a machine with Wi-Fi, Bluetooth and a battery, `BLOOD_TEST_RADIOS=1` enables read-only checks against NetworkManager, BlueZ and Linux power supplies. Join, scan and pairing tests use simulated tools. Set `BLOOD_TEST_NVIM_CONFIG` to the absolute path of a trusted Neovim options file to test a real yank and paste in a private Rex shell. The test uses the clipboard of a temporary nested desktop.

## Sign in

[Blood Login](login/README.md) draws a native graphical sign-in screen on tty1 with mouse and trackpad support. Run `USER=demo bin/blood-greeter --preview login-preview.png` from this directory for an offscreen preview. Type the password and press **Enter** to start Blood OS. Click the name or press **Tab** to edit it. **Ctrl+Alt+Esc** at the greeter opens text login and tty2 remains available for recovery.

**Command+/** toggles the sidebar in both the desktop and full-screen Rex clients. On a preview server, **New block** offers the file browser, viewer and compatible plugins. See [Swatches](rex/README.md#swatches) for a small editable Lua block.

## Boundaries

FreeType draws terminal text on the CPU. Nested output sends a 1280 × 800 PNG through the Kitty graphics protocol and uses the host mouse pointer. Each changed frame is encoded in full, so nested mode is intended for development.

The [client](rex/app/embedded.blood) connects to the local Rex socket and reads block streams. Each space can have one Rex window with a tab for each server window. **Alt+1–9** reaches the first nine directly. Local shells in `--standalone` use their own PTYs and have nine slots. A space shows one toplevel window with its popups and subsurfaces at a time. Clients need shared-memory rendering. With `--no-wayland`, Rex draws directly to the desktop.
