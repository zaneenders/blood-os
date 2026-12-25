# Blood Login. Only the initial local login shell on tty1 may hand off.
if [[ $- == *i* && -t 0 && -t 1 &&
      /proc/$$/fd/0 -ef /dev/tty1 && /proc/$$/fd/1 -ef /dev/tty1 &&
      -z ${SSH_CONNECTION-} && -z ${REX_BLOCK-} && -z ${BLOOD_REX_WINDOW-} &&
      ! -e "$HOME/.config/blood-os/disable-login" &&
      -x "$HOME/.local/bin/blood-login" && -x "$HOME/.local/bin/blood-rex" &&
      -r /proc/$PPID/comm && $(<"/proc/$PPID/comm") == login ]]; then
    exec "$HOME/.local/bin/blood-login" --session
fi
