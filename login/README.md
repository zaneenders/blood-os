# Blood Login

Blood Login runs on tty1. Its graphical screen is a Blood program that shares the desktop’s Linux VT and DRM/KMS adapters. The keyboard uses the console layout. The greeter opens only mouse and touchpad devices through libinput, then releases the display and pointer before the user session starts. A standard text login remains available on tty2.

## Graphical sign-in

First [try the native desktop](../GUIDE.md#set-up-and-install) from a text console. Graphical login needs systemd, `agetty`, Linux-PAM with `/etc/pam.d/login`, sudo and a regular account with `/bin/bash` or `/usr/bin/bash` as its shell. The installer refuses to proceed if a display manager is enabled. You can keep your existing login setup and start Blood OS manually instead.

**Caps Lock** works normally at the password prompt. After sign-in, the native desktop treats it as **Left Ctrl** until the session ends. Updating the desktop alone does not require reinstalling the greeter.

The installer’s username is preselected. Type your password and press **Enter** to open the Blood OS desktop. To use another account, click the name or press **Tab**, clear it with **Ctrl+U**, type the new name and press **Enter**. **Shift+Tab** also moves between fields. Editing the name erases the password. **Escape** clears the password or restores the original username while editing the name. Passwords clear after one minute of inactivity and on a console switch.

Sign-in opens the desktop. Click **Rex** or press **Enter** to choose a session, or press **Command+N** to create one. With no server, click **Rex** or press **Enter** for a local terminal. **Command+Space** opens the launcher. **Ctrl+Alt+Esc** exits the desktop and logs out.

Click **Sidebar** or press **Command+/** to show or hide sessions, hosts and blocks. Click **Search** to [search sessions](../GUIDE.md#run). Type to filter, then click a session or use the arrow keys and **Enter**.

### Upgrading a customized tty1

Skip this step for a fresh installation. The installer checks its own files byte for byte and refuses to overwrite a different configuration.

If your existing `/etc/systemd/system/getty@tty1.service.d/80-blood-graphical.conf` includes a `[Unit]` section for a local GPU service, copy that section to a separate `70-local-display.conf` in the same directory. Keep tty2 available and run the **old** `blood-login --text` before rebuilding or replacing the binary. Then follow the build and installation steps below. Your local drop-in will keep the machine-specific boot ordering.

### Build and test

From the Blood OS root, run the [bootstrap](../GUIDE.md#build-and-verify). The greeter uses the same graphics and input libraries as Blood Rex plus the system’s Linux-PAM library. The [Figtree](https://github.com/erikdkennedy/figtree) typeface and its [OFL license](assets/OFL.txt) are bundled as private assets.

```console
(cd bootstrap && blood run main.blood)
blood build --release blood_rex.main -o bin/blood-rex
blood build --release desktop.main -o bin/blood-os
blood build --release desktop.greeter_main -o bin/blood-greeter
blood build --release blood_login.main -o bin/blood-login
USER=demo bin/blood-greeter --preview login-preview.png
USER=demo bin/blood-greeter --preview-2x login-retina.png
```

For the simulator and integration tests, follow the [full workspace build and verification steps](../GUIDE.md#build-and-verify), including the separate Rex CLI.

Choose a new filename for each preview. The normal preview is 1280 × 800 and `--preview-2x` renders at 2560 × 1600. It renders a PNG without opening a console, input device or PAM transaction. The simulator tests build a separate program in a temporary directory. They use a private PTY, display fixtures and an isolated PAM configuration. Physical input and a real account login require testing at the machine.

### Enable on tty1

Run as your regular user. Skip a file copy if that installed name already points at the build output. Keep the existing Rex CLI and user socket for hosts and sessions.

```console
test bin/blood-login -ef "$HOME/.local/bin/blood-login" || install -Dm755 bin/blood-login "$HOME/.local/bin/blood-login"
test bin/blood-os -ef "$HOME/.local/bin/blood-os" || install -Dm755 bin/blood-os "$HOME/.local/bin/blood-os"
bin/blood-login --graphical
bin/blood-login --status
systemctl is-active getty@tty2.service
```

Check that `--status` reports the graphical configuration, greeter files and tty2 recovery as present. Verify that `systemctl` prints `active` and that you can sign in on **Ctrl+Alt+F2** before leaving your current session. Return to tty1 with **Ctrl+Alt+F1**. Log out of the tty1 session to start the greeter. See [recovery](#authentication-and-recovery) if the display stays blank.

The installer verifies tty2 first and leaves the current tty1 session running. It installs root-owned copies of the greeter, session launcher and font under `/usr/local/lib/blood-login`. The file `/etc/blood-login/account` contains the initially selected username. The tty1 override `80-blood-graphical.conf` runs the greeter when the service starts again. The existing `60-blood-login.conf` provides the text configuration. Both inherit the vendor getty unit’s VT settings.

### Touch ID

On Aurora with a working Apple fingerprint reader, build the greeter and installer above. Run `bin/blood-login --graphical --touch-id` as the regular desktop user, then check `bin/blood-login --status`. This stages the change for the next tty1 login. Keep tty2 available for recovery.

The optional `/etc/pam.d/blood-touch-id` service accepts a fingerprint as an alternative to password authentication. It checks the shell, nologin and faillock restrictions and includes the usual `login` account and session rules. If you require additional authentication such as MFA in the `login` auth stack, leave this option disabled. The installer leaves the existing PAM files alone.

1. At the greeter, select **Set up** (**Ctrl+E**) for the preselected account. Enter your password and press **Enter**. Setup requires a fresh password and returns to sign-in when finished.
2. Rest the indicated index finger on the sensor. Lift and touch again at slightly different angles until the greeter confirms enrollment. Setup uses the right index finger first, then the left if the right is already enrolled. Press **Esc** to cancel. Existing fingerprints are shared with other fprintd applications.
3. Select **Touch ID** (**Ctrl+T**) and touch the sensor. A scan lasts up to ten seconds. If the scan fails, enter your password. Aurora normally requires the password once after reboot and after a lockout.

Run `bin/blood-login --no-touch-id` to remove the managed fingerprint policy. The controls disappear when the greeter restarts. This preserves enrolled prints. Reinstalling with plain `--graphical` keeps the current Touch ID setting.

### Check the display handoff

The greeter starts as soon as tty1 and an active panel are available. On quiet boots, the kernel may defer connecting the framebuffer console until its first output. Blood requests that handoff and retries startup for up to six seconds. After authentication, Blood OS retries opening the display for up to two seconds. If only the GPU renderer fails, the desktop uses its CPU wallpaper. If the desktop cannot acquire the display, use text sign-in at the greeter or tty2.

To check which path ran on the current boot, run these commands. The display messages record startup stages without input or account details.

```console
journalctl -b -u getty@tty1.service --grep='Blood Login:'
journalctl -b _COMM=blood-os --grep='Blood OS:'
```

### Authentication and recovery

The graphical greeter runs as a system process on tty1. Password sign-in uses the existing `login` PAM service for authentication, account checks, credentials and session management. It handles one standard password prompt. Additional challenges, password changes, unsupported shells and graphics startup failures return to the standard login prompt. Graphical sessions support regular local Bash accounts on this system. The launcher runs with the signed-in account’s uid, gid and supplementary groups.

Press **Ctrl+Alt+Esc** at the sign-in screen for a text login. Press **Ctrl+Alt+F2** for the independent recovery console. The Apple function row may also require **Fn**. From tty2 or a remote terminal, run the following command to restore text sign-in for the next tty1 start.

```console
blood-login --text
```

This removes only the graphical override. If the command is unavailable, remove only `/etc/systemd/system/getty@tty1.service.d/80-blood-graphical.conf` with sudo and run `sudo systemctl daemon-reload`. Keep tty2 available. To inspect startup diagnostics, use `journalctl -b -u getty@tty1.service`.

## Text sign-in

The stock `agetty`, `login` and PAM stack handle authentication here. This path works without a graphical greeter or a Wayland session.

### Try it

```console
blood-login --preview
blood-login --status
systemctl --user is-active rex.socket rex.service
```

The preview prints the text banner and exits without reading input. The status command reports the configured mode and checks for the tty2 recovery link.

### Install

Build from the Blood OS workspace after the [build and test](#build-and-test) steps. The optional text login hook starts the full-screen client.

```console
blood build --release blood_login.main -o bin/blood-login
blood build --release blood_rex.main -o bin/blood-rex
blood test --release login --timeout 180
blood check login
blood lint login
install -Dm755 bin/blood-login "$HOME/.local/bin/blood-login"
install -Dm755 bin/blood-rex "$HOME/.local/bin/blood-rex"
install -Dm644 login/profile.bash "$HOME/.config/blood-os/tty1.bash"
```

The end of the user's Bash login profile should source the hook once, after setting up the shell environment.

```bash
if [[ -r "$HOME/.config/blood-os/tty1.bash" ]]; then
    source "$HOME/.config/blood-os/tty1.bash"
fi
```

Run `blood-login --install` as the login user. Authenticate directly with sudo. This command adds a boot dependency for the stock tty2 getty, starts it, and verifies its service is active before writing the tty1 files. It installs a root-owned static banner in `/etc/blood-login/tty1.issue` and a tty1-only override in `/etc/systemd/system/getty@tty1.service.d/60-blood-login.conf`. It reloads systemd and leaves the active tty1 login alone. No development binary is run as root by the getty.

Check `systemctl is-active getty@tty2.service` and `blood-login --status`. Use **Alt+F2** to check the ordinary console, then **Alt+F1** to return. Log out of the existing tty1 shell when ready. The next login picks up the new configuration. On an Apple keyboard, the function row may require Fn.

## Session behavior

The text hook requires an interactive shell started by `login` with both input and output on tty1. It skips SSH, Rex, other virtual consoles and nested shells. It runs `blood-login --session` via `exec` to open full-screen Blood Rex. Graphical sign-in invokes `/usr/local/lib/blood-login/session --desktop` after authentication to open `~/.local/bin/blood-os`. The launcher waits up to two seconds for the user Rex socket. If the socket is absent it adds `--standalone`, which provides local shells without a hosts and sessions list. The launcher checks `/run/user/<uid>` if PAM omits the runtime directory.

**Ctrl+]** detaches from a server session. This ends a full-screen Rex login or returns to the desktop picker in graphical mode. Use **Super+0** to toggle the tab numbers. On a later graphical login, select the session again to resume it. Session survival after the last logout depends on the user manager's lifetime. This setup leaves lingering unchanged.

## Disable the text login hook

From tty2 or a remote terminal, disable the user handoff before the next login.

```console
touch "$HOME/.config/blood-os/disable-login"
```

Remove that marker to re-enable it. To remove the welcome screen, run `blood-login --remove`. It leaves tty2 enabled. To restore normal on-demand tty2 activation after confirming tty1 works, remove only the additional symlink if this installer created it and reload systemd.

```console
sudo rm /etc/systemd/system/getty.target.wants/getty@tty2.service
sudo systemctl daemon-reload
```

Remove the profile hook to permanently disable automatic launch. Keep any unrelated profile changes.
