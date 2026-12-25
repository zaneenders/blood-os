# Only the interactive login shell Rex starts for a blank local block.
# Leave explicit commands, SSH, nested shells and tty login alone.
if [[ $- == *i* && $0 == -bash && -t 0 && -t 1 &&
      ${TERM_PROGRAM-} == rex && ${REX_BLOCK-} == block:* &&
      -z ${BASH_EXECUTION_STRING+x} && -z ${SSH_CONNECTION-} && -z ${SSH_TTY-} &&
      -z ${BLOOD_REX_SHELL-} && -x "$HOME/.local/bin/bsh" &&
      -r /proc/$PPID/comm && $(<"/proc/$PPID/comm") == rex ]]; then
    SHELL="$HOME/.local/bin/bsh" exec "$HOME/.local/bin/bsh" -i
fi
