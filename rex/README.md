# Blood Rex

See the [project checklist](plan.md) for verified behavior and remaining field checks. The [client guide](CLIENT.md) covers shortcuts, saved hosts and file transfers.

Blood OS embeds the [client](app/) in its terminal window. The [desktop picker](../GUIDE.md#run) and the [full-screen client](CLIENT.md) use the same local Rex server. They share terminal state, block streams and [keyboard handling](../linuxvt/input/). The desktop presents the graphical window over Wayland by default. The `blood-rex` executable draws through the host terminal.

A Rex tab shows one server window, including its tiled panes and floating layers. Use **Super+E** to split right, **Super+Shift+E** to split down, **Super+R** to rename the session, and **Super+P** to find any command. On Apple keyboards use **Command** for **Super**.

The desktop opens a fresh shell alongside the [Rex sidebar](app/sidebar.blood) and provides [session search](../compositor/sessions.blood) and [window controls](../compositor/session_ui.blood). The [embedded client](app/embedded.blood) opens a replacement session before releasing the previous connection. The [integration tests](tests/suite/) use disposable servers and [simulated devices](../platform/simulator/).

## Swatches

Swatches is an editable color picker for Rex 1.1.0-preview.4. Its Lua module registers `org.blood.swatches` on the server. Blood Rex discovers the terminal UI and draws it alongside shell tabs. Each instance keeps its own color and channel selection.

### Try it

In the Blood OS sidebar choose **New block → Swatches**. **Command+/** toggles the sidebar in Blood OS and the [full-screen client](CLIENT.md). Use **↑/↓** to choose a channel, **←/→** to change it by one, **Page Up/Down** to change it by 16, **Home/End** for the limits, **R** to reset and **Q** to close. **Command+1** returns to the first tab.

From a Rex shell you can also open a block beside that shell. The shell's full block ID identifies the session and split anchor.

```console
rex block new -s "$REX_BLOCK" -b "$REX_BLOCK" org.blood.swatches
```

### Edit and reload

Rex reads `~/.config/rex/init.lua` by default. Keep other settings there. The [registration](init.lua) loads [swatches.lua](swatches.lua) from the same directory on servers that support Lua plugins. Edit the installed module to try different colors, keys or rendering. To work from this repository, copy the edited module into the config directory before reloading.

```console
rex config check
rex config reload
rex block types
```

Check that `rex server status` shows the plugin running. The CLI and server can be on different versions. The server needs Lua plugin support. Run these commands in a shell on the server you want to change. Reloading can restart a changed plugin and briefly interrupt its blocks.

For a new block, give the Lua module, plugin registration and block flavor unique names. Define `draw(self, frame)` and `key(self, event)` and keep instance data in `self.state`. Rex exposes the terminal interface when the block defines `draw`. Blood Rex lists available terminal flavors without mandatory options under **New block**. Use `rex block types --json` and `rex block new` for flavors requiring options.
