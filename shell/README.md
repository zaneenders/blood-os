# Blood Shell on Blood OS

Run `bsh` in a terminal. Type `help` for examples and `exit` or Ctrl+D to leave. Only the current terminal changes. The same binary accepts `bsh -c 'command'`, commands on standard input, and `bsh FILE.blood [args...]`.

## Interactive shortcuts

From `~/Developer/blood-os`, type `..` to reach `~/Developer`, then
`blood-vitals/` to enter that project. Try `la` to see dotfiles and `-` to
go back. These defaults apply to interactive terminals. Commands read from
stdin, `bsh -c` and command substitutions keep their normal script behavior.

| Type | Result |
|---|---|
| `..`, `...`, `....`, `.....`, `......` | Move up one through five levels |
| `DIR`, `DIR/`, `~/Developer`, `'two words'` | Enter a directory. An alias, built-in or executable wins a name collision. Add `/` to specify the directory |
| `-` | Go back with `cd -` |
| `d` or `dirs` | List the current directory at 0 and up to nine previous directories in this terminal |
| `1` through `9` | Jump to that entry, equivalent to `cd -1` through `cd -9`. The directory you left becomes 1 |
| `md path`, `rd path` | Create parents with `mkdir -p`, or remove an empty directory with `rmdir` |
| `la`, `ll` | `ls -lAh` (includes hidden entries except `.` and `..`) or `ls -lh` |
| `l`, `lsa` | `ls -lah` |
| `gs`, `ga`, `gd`, `gco` | Git status, add, diff and checkout |
| `glog` | `git log --oneline --graph --decorate` |
| `bcheck`, `bbuild`, `btest`, `brun`, `blint` | Blood check, build, test, run and lint |

Run `alias` for the current definitions. Override one with `alias la='ls -A'`,
remove one with `unalias gs`, or bypass it once with `\gs`. The directory
stack keeps each path once. Other tabs can contribute to `z` matches without
changing these numbers. Automatic directory changes require a single foreground
argument with no redirects, wildcard patterns or command-local environment.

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
- **Blood code** starts with `=` for an expression or `:` for statements. The [driver](main.blood) wraps the line in a standalone program with `std.sys.Host` and a `say` helper, uses a private temporary directory, and calls `blood run`. Each line compiles independently. Start a statement with `: let n = 7i64` or `: fn inc(n: i64) -> i64 { n + 1 }` to keep a binding or function in this shell. Try `: n = inc(n)` and `= n`. Use `:reset` to forget both. Bindings must support JSON round trips. Give collections and nondefault numeric types an explicit type. Declare one binding per line. Use `run FILE.blood [args...]` for files, including in pipelines. Code runs with your user privileges.
- **Interactive editing** uses Blood's `terminal` decoder, `tui.TextInputState` and `ui.tokens` cell widths. The [prompt](prompt.blood) hands the terminal back to foreground programs, including any input queued after Enter. The [editor](editor.blood) shares the last 500 distinct commands across interactive shells on this host. A leading space skips history and directory tracking for that command. It does not read GNU Readline's `.inputrc`.

| Keys | Action |
| --- | --- |
| Up, Down | Search older and newer commands starting with the text before the cursor. An empty prefix matches everything. Down past the newest match restores the draft and cursor. |
| Ctrl+R | Fuzzy history search. Repeat or press Up to go older, Down to go newer, Tab to edit, Enter to run, Esc to cancel |
| Ctrl+T | Search commands, aliases and recent directories. Enter inserts the selection for editing |
| Alt+Enter or Shift+Enter | Add an editable continuation row when the terminal sends the modifier. Up and Down move between rows. Enter joins rows with spaces and submits |
| Ctrl+Z in a foreground program | Suspend the foreground job |
| Tab | Accept a gray history suggestion for editing. Otherwise [complete](completion.blood) a command, subcommand, path or variable name. Repeat to show matches and cycle forward |
| Shift+Tab | Preview the previous match, starting from the last one |
| Esc or Ctrl+G | Dismiss the menu and discard the preview |
| Right, Alt+Right | At the end of a line with a visible suggestion, accept the full suffix or one shell word. Quoted and escaped spaces stay with the word |
| Left, Right, Home, End | Otherwise move by grapheme or jump to either end of the line |
| Ctrl+A, Ctrl+E, Ctrl+W, Ctrl+U, Ctrl+K | Move to either end, delete a word, or clear text before or after the cursor |
| Ctrl+C, Ctrl+D | Cancel the line or exit on an empty line |
| Ctrl+L | Clear the screen and redraw the prompt |

Bracketed paste inserts text as one edit. Line breaks become spaces, so a pasted newline cannot submit the command. Long lines scroll horizontally.

### Colors and completion

Tab and Right accept the full history suggestion, even when only part of it fits on screen. Enter alone runs only what you typed. Shift+Tab skips the suggestion and goes straight to completion. Ctrl+C clears any suggestion or preview before showing the canceled input.

After a failed command such as `gti status` or `git sttaus`, look for **Tab to edit**. Tab puts the corrected line into the editor with your arguments intact. Review it and press Enter to run it. Esc or typing something else dismisses the offer. The check runs after failure so existing commands and custom subcommands get to run normally. It skips compound lines, redirections, substitutions and private input.

Tab at the start of a command also finds directories in the working directory. Alias arguments use the expanded command for completion. Try `gs --shor`, `gco` followed by a branch prefix, or `btest shell/t`. The alias stays in the editor.

Completion ignores ASCII letter case and inserts the spelling of the match. For example, `cd ~/dev` followed by Tab completes to `cd ~/Developer/` when that directory is the only match. If several names match, use Tab or Shift+Tab to cycle through them and Esc to cancel.

The [bsh_tools package](tools/) formats the prompt, suggests history entries and matches fuzzy queries. The prompt abbreviates home to `~` and keeps the 🩸 marker. In a Git checkout, `· main +3` means three changed entries on branch main. Git status has a 100 ms timeout. Commands lasting at least two seconds show their duration. Text colors distinguish the host, path, Git branch, duration and exit status. The entire prompt uses the terminal background. As you type, the shell highlights commands, options, quoted words, variables, pipes, redirects and comments. An unresolved literal command at the start of the line appears in red. Run `export NO_COLOR=1` to turn them off or `unset NO_COLOR` to restore them. A terminal with `TERM=dumb` also gets plain text.

Try typing `git stat` and pressing Tab to get `git status`. At the start of a command or after a pipe, Tab searches built-ins and executables on your current `PATH`. The first argument of `git`, `blood` and `rex` offers common subcommands. Try `git switch` for local branches, `git status --` for flags, `rex -S` for hosts, and `rex run -s` for local sessions. At the workspace root, `blood build` suggests declared entry points or a conventional `main` in `main.blood`, and `blood test` suggests workspace members. For paths, try `cd ~/De` or `cat shell/e`. Directories get a trailing slash, `cd` suggests only directories, and hidden names require a leading dot. Type `echo $HO` and press Tab to complete a variable name without revealing its value in the menu.

Tab inserts the shared prefix first. When the menu appears, Tab and Shift+Tab preview choices on the command line. Keep typing to accept the preview, or press Enter to run the displayed line. Esc cancels the preview and keeps the shared prefix.

Quote arguments containing spaces. Single quotes suppress expansion. Double quotes allow `$NAME` and `$?`. Expanded values stay one word and cannot introduce new pipes or redirects. Use `<`, `>` and `>>` for standard input and output. Use `bash -c '...'` for Bash-specific scripts.

### Commands and jobs

- Use `blood check shell && blood test shell` to run the second command after success, `false || echo failed` to recover, and `pwd; ls` to run both.
- Try `ls shell/*.blood`. Unquoted `*`, `?` and bracket ranges expand by path component. Unmatched patterns stay literal. Quote wildcard characters to preserve them.
- `echo "$(pwd)"` captures stdout from a separate bsh process and strips trailing newlines. Expansion produces a single argument, even without quotes.
- `DEBUG=1 printenv DEBUG` sets a variable for one stage. Use `2>errors`, `2>>errors` and `2>&1` for stderr. The order of stdout and stderr redirects matters.
- Use `sleep 30 &`, `jobs`, `fg %1`, Ctrl+Z and `bg %1` to manage a pipeline. A bare `fg` picks the latest job and `bg` picks the latest stopped job. Notifications appear on return to the prompt or when listing jobs. Exiting an interactive shell sends SIGHUP and SIGCONT to its remaining job groups.
- `alias gs='git status'` expands a literal command name once. List aliases with `alias` and remove one with `unalias gs`. Parent built-ins run alone in the foreground without redirects.
- `history` lists recent commands. `z blood` jumps to a previously visited directory by matching the path and weighting frequent, recent visits.

### History and startup

Interactive shells save commands and the most recent 256 directory visits as plain text under `$XDG_STATE_HOME/bsh` or `~/.local/state/bsh`. The directory is private (0700) and files are 0600. If secure storage is unavailable, bsh uses memory. Prefix sensitive commands with a space, or set `BSH_HISTORY=off` before startup for memory-only history. Up and Ctrl+R refresh the history at the start of a search.

The optional `$XDG_CONFIG_HOME/bsh/config.blood` (default `~/.config/bsh/config.blood`) runs with your privileges at interactive startup. Use a trusted Blood program that prints one `alias`, `unalias` or `export` directive per line. Set `BSH_CONFIG=off` before launch to bypass it.

```blood
namespace config
pub fn main() {
    provide { std.sys.Host } {
        let _ = try std.sys.Stdio.write_out("export BSH_ACCENT=rose\nunalias gs\nalias gst='git status'\n")
    }
}
```

| Setting | Behavior |
|---|---|
| `BSH_ACCENT` | rose (default), cyan, blue, green or violet |
| `BSH_HOST` | auto (SSH), on or off |
| `BSH_GIT=off` | Skip Git status |
| `BSH_ALIASES=off` | Skip the default aliases at startup. Custom aliases still apply |
| `BSH_AUTO_CD=off` | Disable bare directory navigation and its command-name completions. Explicit aliases such as `..` still work |
| `BSH_RIGHT=off` | Keep arrow keys for movement. Tab still accepts hints |
| `BSH_CORRECT=off` | Disable spelling suggestions on Tab and after failure |
| `BSH_SUGGEST=off` | Hide inline suggestions. Plain terminals also omit them |
| `BSH_PREDICT` | `auto` (default, M1 ANE with CPU fallback), `ane` (same as auto), `cpu`, or `off` (original completions) |
| `BSH_ANE_BIN` | Optional absolute directory of trusted Aurora tools. Overrides automatic discovery. |
| `BSH_SEARCH_KEY`, `BSH_PALETTE_KEY` | Lowercase Ctrl key letters (defaults r and t), or off |

### Learning from commands

The shell ranks history once per prompt. Successful repetitions, the current
directory, the previous command and accepting a suggestion raise a command's score.
Failures and choosing another command lower it. Older feedback gradually loses
weight. Up and Ctrl+R keep their chronological order. Ctrl+T promotes
available commands and collapses duplicate visits. Tab menus promote matching
candidates after computing the common prefix. If ordinary completion finds
nothing, try Tab on `gti` or `git sttaus`. Press Tab again to preview a correction
or Esc to dismiss it.

Run `bsh --predict-stats` to see how many submitted lines showed a hint, how
many kept an accepted hint unchanged, and how many characters the shell filled
in with Tab, Right and Alt+Right. Use `predict-stats` inside a terminal to also
see this shell's completed ANE results, cache hits and rankings that used a
matching result. A result can arrive too late for a particular line.
The last 10,000 eligible submissions are shared across shells in the private
`learning` file next to `history`. It contains numeric command and directory
identifiers, outcomes and feedback. These identifiers can be guessed. The
ordinary history file still contains plain text. Learning skips common secret
patterns on a best-effort basis. Start sensitive commands with a space.
`BSH_HISTORY=off` disables learning as well as disk history. Set
`BSH_PREDICT=off` to keep ordinary history without learning.

On the base M1, bsh automatically uses [blood-ane](https://github.com/zaneenders/blood-ane)
when it detects the device and both Aurora tools. It checks `/usr/bin` and then
`$HOME/.local/lib/blood-ane/bin` for `mil-hwxc` and `omarchy-ane-run`.
`bsh --predict-stats` reports detection. For a CPU-only session, run
`env BSH_PREDICT=cpu bsh`.

ANE mode uses a 512 × 512 FP16 matrix. Each row scores a history candidate
using the directory, previous command, their combination and the previous
program across argument variants. For example, different `git checkout`
commands can contribute to the same prediction.

When there is feedback, a background process compiles and runs the model.
It gets two numeric IDs per request over a local socket and returns scores.
Each shell caches up to 32 results for the current model. A new directory or
previous command can trigger inference. The editor uses the matching result
if available when editing starts. Otherwise it uses CPU ranking for the line.
Typing never starts a separate inference for each key or changes an existing
preview. After a compiler or runner failure the shell retries after 32
eligible local submissions.

The worker refreshes its model after 32 eligible local observations, or
sooner as a small history grows by four distinct entries. Each new shell
rebuilds its own model from shared history and feedback.
The 10,000 observations help rank the 500 distinct commands still in history.
Repeated uses count separately, and the oldest observation drops out when
a new one arrives at capacity.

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

Keep the system interpreter and login configuration intact. A future login version needs a trusted installation path, a reviewed greeter allowlist, startup and noninteractive command compatibility, and an independently tested recovery VT. Interactive Linux job control requires a controlling terminal.

## Ladybird

Run `ladybird https://example.org` in a fresh local shell on Blood OS. **Ctrl+L** edits the URL and **Ctrl+Q** closes the browser. The standard command uses the normal browser profile. Add `--temporary-profile` if you want a disposable profile.

The desktop starts its [Wayland server](../wayland/README.md) before creating new local terminals. A previously running shell keeps its old environment. Use `blood-os --wayland-info` to test the connection. For a nested desktop with Blood Shell, run `BLOOD_REX_SHELL="$HOME/.local/bin/bsh" blood-os --nested --standalone` in a Kitty graphics terminal.

For Ladybird's terminal mode, run `blood-bird https://example.org`. For text only, use `ladybird --headless=text https://example.org`.

The installed Ladybird 2026.52.0 provides a terminal renderer. [Blood Rex](../rex/app/main.blood) launches it in a dedicated PTY with `--headless=terminal --temporary-profile`, accepts Kitty temporary image transfers under `/tmp`, and sends inline images to the outer terminal. Ordinary file and shared-memory transfers remain disabled. This avoids enabling broad local image access across the desktop. A terminal without Kitty graphics may only show the status line.

## Build and test

Install the build dependencies in the [desktop guide](../GUIDE.md#build-and-verify). The shell and its [PTY backend](../platform/README.md) build from Blood sources with the host libc. The live browser command needs the `ladybird` executable on PATH with terminal mode support.

```console
blood pkg fetch
blood build --release blood_shell.main -o bin/bsh
blood build --release blood_rex.main -o bin/blood-rex
blood build --release desktop.main -o bin/blood-os
blood test --release platform/pty platform/kitty shell rex/app --timeout 180
blood check shell rex/app compositor
blood lint shell rex/app
```

The shell integration tests use `bin/bsh`. To install the two optional commands when their names are free, create these links from the workspace root. The browser command selects the same entry as `bin/blood-rex --ladybird [URL]`.

```console
ln -s "$PWD/bin/bsh" "$HOME/.local/bin/bsh"
ln -s "$PWD/bin/blood-rex" "$HOME/.local/bin/blood-bird"
```

Remove just these links to uninstall. Rebuild the linked binaries after moving or updating the workspace.

### Check prediction performance

The hardware check requires an available M1 ANE and the two tools described
above. It checks an actual ranking change and cache reuse. The optional PTY
measurement uses a temporary history, runs 40 commands and reports startup,
first-key and prompt round-trip times in microseconds. Run these from Bash
at the workspace root. Add `BSH_MEASURE_FULL=1` to seed 10,000 observations.

```console
BLOOD_NO_VERDICT_CACHE=1 BLOOD_SHELL_TEST_ANE=1 blood test --release shell/accelerator_tests.blood
BLOOD_NO_VERDICT_CACHE=1 BSH_MEASURE=cpu blood test --release shell/latency_tests.blood --show-output
BLOOD_NO_VERDICT_CACHE=1 BSH_MEASURE=ane blood test --release shell/latency_tests.blood --show-output
```
