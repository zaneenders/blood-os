#!/usr/bin/bash
# Preserve the PID and inherited systemd socket through exec. The Serve
# listener requires an authenticated LocalAPI status response at startup.
set -eu
run="$XDG_RUNTIME_DIR/blood-rex"
rex="$HOME/.local/bin/rex"
if [[ -d $run ]]; then
    deadline=$((SECONDS + 65))
    while (( SECONDS < deadline )); do
        if [[ -S $run/api.sock ]] && curl --disable --silent --fail --max-time 2 --noproxy '*' \
            --unix-socket "$run/api.sock" 'http://localhost/localapi/v0/status?peers=false' >/dev/null; then
            exec "$rex" server run --log-format text --no-fs \
                --extra-listen "tailnet-serve://$XDG_RUNTIME_DIR/rex/blood-serve/https.sock" \
                --tailscaled-socket "$run/api.sock"
        fi
        sleep .25
    done
    echo 'Blood identity unavailable. Starting local Rex only. Restart Rex after saving work to enable HTTPS.' >&2
fi
exec "$rex" server run --log-format text --no-fs
