---
name: blood-os-host
description: Orient an agent working on a Blood OS machine, even outside its source tree. Use for local desktop or terminal bugs, finding the user's latest screenshot or recording, locating the source behind a running app, and checking bsh, embedded Blood Rex, Blood Vitals or M1 ANE activity.
---

# Working on a Blood OS host

The user may be looking at a Blood OS desktop while the agent runs in a background Bash process. On the M1 development machine, Blood OS is the desktop on Arch Linux ARM. Check which machine and session the request concerns before applying these local defaults to a remote host.

## Find what the user saw

| Request | First place to look |
| --- | --- |
| Latest screenshot | `~/Pictures/Screenshots/` for PNG files |
| Latest screen recording | `~/Videos/Recordings/` for MOV files |
| Desktop errors around an event | `journalctl --user -t blood-os -n 80 -o cat` or narrow the time range with `--since` |

For an existing capture, list regular files of the requested type by modification time. For example, run `ls -lt "$HOME/Pictures/Screenshots"` or `ls -lt "$HOME/Videos/Recordings"`. Open the newest matching file with the image viewer or video-understanding tool. Check that a movie has finished writing. If timestamps differ, compare modification times and the desktop's local clock before matching logs. Keep unrelated windows, logs and private data out of reports and commits.

## Trace the symptom to its source

Start at `~/Developer/blood-os` for the desktop. Paths below are relative to that checkout unless marked otherwise. Read the target checkout's instructions before editing. If the checkout is elsewhere, resolve the executable with `command -v` and `readlink -f`, or locate the repository with `bfd -t d -d 2 blood "$HOME/Developer"`.

| What the user is looking at | Where to investigate |
| --- | --- |
| Rex sidebar, tabs, panes, session list or input inside the desktop | Blood OS embeds the Blood Rex client. Start with `rex/CLIENT.md` and `rex/app/`. Follow presentation and font issues into `compositor/` and `platform/kitty/`. |
| Separate full-screen `blood-rex` in a terminal or VT | Check the actual executable and build origin. The OS tree includes the client. A separate `~/Developer/blood-rex` checkout may also exist. |
| Shell prompt, Tab, history, ghost text | `bsh` is Blood Shell. See `shell/README.md`, `shell/editor.blood`, `shell/completion.blood`, `shell/predict.blood` and `shell/tools/`. Reproduce interactive behavior in a fresh bsh PTY. |
| Desktop shortcuts, windows, screenshots or recording | `GUIDE.md`, `compositor/wayland_input.blood`, `compositor/screenshot.blood`, `compositor/movie.blood` and `wayland/`. |
| Blood Vitals dashboard | Run `vitals once` for a snapshot, `vitals ps NAME` for processes or `vitals ane` for accelerator counters. Source lives in `~/Developer/blood-vitals/src/`. |
| M1 Neural Engine jobs | `~/Developer/blood-ane/pkg/ane/` is the userspace driver package. See its repository's `GUIDE.md` and check the consuming project's `package.lock` for the pinned revision. |
| Blood compiler or standard library | Check `blood --version`, `blood guide` and `blood guide std`. The local source checkout is usually `~/Developer/blood`. |

## Check the live environment

- For Rex session operations use the installed `rex` CLI and Rex skill. A background agent may serve several panes. Inspect `rex ls --json`, match the requested target and pass explicit session and block IDs with `-s` and `-b`. Treat `REX_BLOCK` and `rex whoami` as hints only. Resolve ambiguity before sending input.
- For a discrepancy between code and screen, inspect `readlink /proc/PID/exe` for the relevant process and compare with the installed binary. A suffix of `(deleted)` means the process still has an older executable open. Existing panes keep their running shell. Prefer a fresh test shell or the nested desktop workflow in `GUIDE.md` over disrupting the user's live desktop.
- Run `bsh --predict-stats` for aggregate learning feedback. The private journal at `$XDG_STATE_HOME/bsh/learning` (default `~/.local/state/bsh/learning`) is separate from plaintext shell history. For test commands use an isolated state directory. `BSH_HISTORY=off` also disables learning.
- ANE detection alone does not establish execution. Compare `vitals ane` or `/sys/class/accel/accel0/device/ane_stats` before and after a controlled test. A short job can register even when utilization rounds to zero. Counters are device-wide. In bsh, scoring happens at prompts with feedback. Use `env BSH_PREDICT=cpu bsh` for a CPU comparison.
