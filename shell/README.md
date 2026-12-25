# Blood Shell on Blood OS

Run `bsh` in a terminal. Type `help` for examples and `exit` or Ctrl+D to leave. Only the current terminal changes. The same binary accepts `bsh -c 'command'`, commands on standard input, and `bsh FILE.blood [args...]`.

## Try it

From the Blood OS repository, start `bin/bsh` and enter these lines one at a time.

```text
pwd
export GREETING='hello blood'
echo "$GREETING" | tr a-z A-Z
= 6i64 * 7
: for i in 1..4 { say(i) }
run examples/hello.blood "Blood OS"
run examples/desktop.blood
cd /tmp
cd -
exit
```

The pipeline prints `HELLO BLOOD`. Blood evaluates the expression to `42` and the loop prints 1, 2 and 3. The [example program](../examples/hello.blood) reads its arguments with `std.os.args()`. Run it from Bash with `bsh examples/hello.blood "Blood OS"`.

The [desktop report](../examples/desktop.blood) demonstrates a real shell task in Blood. It checks the Wayland environment and tool paths, launches version checks with an argument vector and a timeout, and handles exit status. A socket path alone does not establish that a compositor is accepting connections.

### Which language runs where?

- **Commands** use the [Blood parser](parse.blood) and [Linux process code](process.blood). They pass an argument vector directly to the executable. There is no implicit Bash evaluation. Pipes stream concurrently. The last stage supplies the status. Use `echo $?` to see it.
- **Shell state** lives in the parent process. Use `cd`, `cd -`, `export NAME=value`, `unset NAME` and `exit [status]` on their own. Children inherit the directory and environment. Changes from children cannot update the parent.
- **Blood code** starts with `=` for an expression or `:` for statements. The [driver](main.blood) wraps the line in a standalone program with `std.sys.Host` and a `say` helper, uses a private temporary directory, and calls `blood run`. Each line compiles independently. Use type suffixes such as `i64` when Blood has no context for an integer literal. Store reusable functions, multi-line code and state in a file. Use `run FILE.blood [args...]` for files, including in pipelines. Code runs with your user privileges.
- **Interactive editing** uses Blood's `terminal` decoder, `tui.TextInputState` and `ui.tokens` cell widths. The [prompt](prompt.blood) hands the terminal back to foreground programs, including any input queued after Enter. The [editor](editor.blood) keeps the last 500 commands in memory. A leading space skips history. It does not read GNU Readline's `.inputrc`.

| Keys | Action |
| --- | --- |
| Up, Down or Ctrl+P, Ctrl+N | Browse history and return to the original draft |
| Ctrl+R | Search backward. Repeat to find an older match. Enter runs it and Esc or Ctrl+G cancels |
| Tab | [Complete](completion.blood) a command, subcommand, path or variable name. Repeat to show matches and cycle forward |
| Shift+Tab | Preview the previous match, starting from the last one |
| Esc or Ctrl+G | Dismiss the menu and discard the preview |
| Left, Right, Home, End | Move by grapheme or jump to either end of the line |
| Ctrl+A, Ctrl+E, Ctrl+W, Ctrl+U, Ctrl+K | Move to either end, delete a word, or clear text before or after the cursor |
| Ctrl+C, Ctrl+D | Cancel the line or exit on an empty line |
| Ctrl+L | Clear the screen and redraw the prompt |

Bracketed paste inserts text as one edit. Line breaks become spaces, so a pasted newline cannot submit the command. Long lines scroll horizontally.

### Colors and completion

The prompt turns red after a failed command and shows its exit status. As you type, the shell highlights commands, options, quoted words, variables, pipes, redirects and comments. Colors indicate syntax only. Run `export NO_COLOR=1` to turn them off or `unset NO_COLOR` to restore them. A terminal with `TERM=dumb` also gets plain text.

Try typing `git stat` and pressing Tab to get `git status`. At the start of a command or after a pipe, Tab searches built-ins and executables on your current `PATH`. The first argument of `git`, `blood` and `rex` offers common subcommands from a built-in list. For paths, try `cd ~/De` or `cat shell/e`. Directories get a trailing slash, `cd` suggests only directories, and hidden names require a leading dot. Type `echo $HO` and press Tab to complete a variable name without revealing its value in the menu.

Tab inserts the shared prefix first. When the menu appears, Tab and Shift+Tab preview choices on the command line. Keep typing to accept the preview, or press Enter to run the displayed line. Esc cancels the preview and keeps the shared prefix.

Quote arguments containing spaces. Single quotes suppress expansion. Double quotes allow `$NAME` and `$?`. Expanded values stay one word and cannot introduce new pipes or redirects. Use `<`, `>` and `>>` for standard input and output. Bash features such as globs, command substitution, descriptor redirects, aliases, command lists, background jobs and startup files are outside this grammar. Use `bash` for a subshell or `bash -c '...'` for an existing Bash command.

### How fast is a prompt calculation?

On the Apple M1 Linux host with Blood 0.0.21, seven distinct integer expressions took a median **566 ms** on first use and **5.5 ms** when repeated immediately. These exploratory measurements include starting bsh, invoking the compiler driver and running the result. They cover one machine with other work in progress. Run `blood run examples/latency.blood` from the repository root to repeat the measurement without clearing any caches. The fourth value of each sorted row is the median in microseconds.

This is why ordinary commands go straight to Linux. Use Blood for calculations and scripts, and build frequently used programs once with `blood build --release`.

## Select Blood Shell in Rex

A new independent session can start the shell directly with the installed Rex CLI.

```console
rex new blood-shell --shell=none -- "$HOME/.local/bin/bsh" -i
```

Blood OS and Blood Rex check for an executable `~/.local/bin/bsh` at startup. When installed, it becomes the default for new local sessions, tabs and splits. Otherwise standalone terminals use Bash and persistent terminals use the Rex server default. Reattached terminals keep their running shell and remote hosts choose their own shell.

Other Rex clients can ask the server to start the account's login shell directly. On Linux with a Bash account, install [rex-login.bash](rex-login.bash) as `~/.config/blood-os/rex-login.bash` and source it at the end of `~/.bash_profile`, after the graphical login hook.

```bash
if [[ -r "$HOME/.config/blood-os/rex-login.bash" ]]; then
    source "$HOME/.config/blood-os/rex-login.bash"
fi
```

This changes new blank interactive login blocks started directly by Rex. It leaves explicit commands, SSH sessions, nested shells, the console login and existing panes alone. To undo the handoff, remove this source block. Use `bash` to open a Bash subshell from Blood Shell.

To override the default, set `BLOOD_REX_SHELL` to an absolute executable path. From Bash, try either command separately.

```console
BLOOD_REX_SHELL=/bin/bash bin/blood-rex --standalone
BLOOD_REX_SHELL="$PWD/bin/bsh" bin/blood-os --nested --standalone
```

Omit the variable to restore automatic selection. Nested mode requires a Kitty graphics terminal.

### Why keep the account shell?

The [graphical account check](../compositor/signin/session.blood) allows only `/bin/bash` and `/usr/bin/bash`. The [session launcher](../login/main.blood) also uses Bash for console recovery. Changing the account to bsh would prevent graphical sign-in. Adding a line to [`/etc/shells`](https://man7.org/linux/man-pages/man5/shells.5.html) alone would leave the greeter restriction in place.

Keep the system interpreter and login configuration intact. A future login version needs a trusted installation path, a reviewed greeter allowlist, startup and noninteractive command compatibility, and an independently tested recovery VT. Foreground pipelines currently share the shell's process group. Full job control needs separate process groups and [terminal foreground handoff](https://man7.org/linux/man-pages/man3/tcsetpgrp.3.html), stopped-job tracking, terminal-mode restoration and resume tests. Ctrl+C works for foreground commands. Ctrl+Z, `fg` and `bg` are unsupported.

## Ladybird

Run `ladybird https://example.org` in a fresh local shell on Blood OS. **Ctrl+L** edits the URL and **Ctrl+Q** closes the browser. The standard command uses the normal browser profile. Add `--temporary-profile` if you want a disposable profile.

The desktop starts its [Wayland server](../wayland/README.md) before creating new local terminals. A previously running shell keeps its old environment. Use `blood-os --wayland-info` to test the connection. For a nested desktop with Blood Shell, run `BLOOD_REX_SHELL="$HOME/.local/bin/bsh" blood-os --nested --standalone` in a Kitty graphics terminal.

For Ladybird's terminal mode, run `blood-bird https://example.org`. For text only, use `ladybird --headless=text https://example.org`.

The installed Ladybird 2026.52.0 provides a terminal renderer. [Blood Rex](../rex/app/main.blood) launches it in a dedicated PTY with `--headless=terminal --temporary-profile`, accepts Kitty temporary image transfers under `/tmp`, and sends inline images to the outer terminal. Ordinary file and shared-memory transfers remain disabled. This avoids enabling broad local image access across the desktop. A terminal without Kitty graphics may only show the status line.

## Build and test

Use the repository bootstrap in the [desktop guide](../GUIDE.md#build-and-verify). The shell and its [PTY backend](../platform/README.md) build from Blood sources with the host libc. The live browser command needs the `ladybird` executable on PATH with terminal mode support.

```console
blood build --release blood_shell.main -o bin/bsh
blood build --release blood_rex.main -o bin/blood-rex
blood build --release desktop.main -o bin/blood-os
blood test --release pkg/pty pkg/ui/terminal pkg/kitty shell rex/app --timeout 180
blood check shell rex/app compositor
blood lint shell rex/app
```

The shell integration tests use `bin/bsh`. To install the two optional commands when their names are free, create these links from the workspace root. The browser command selects the same entry as `bin/blood-rex --ladybird [URL]`.

```console
ln -s "$PWD/bin/bsh" "$HOME/.local/bin/bsh"
ln -s "$PWD/bin/blood-rex" "$HOME/.local/bin/blood-bird"
```

Remove just these links to uninstall. Rebuild the linked binaries after moving or updating the workspace.
