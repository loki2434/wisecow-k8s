#!/bin/bash

URL=$1
RETRIES=${RETRIES:-3}
TIMEOUT=${TIMEOUT:-5}
LOG_FILE=${LOG_FILE:-app_health.log}

if [ -z "$URL" ]; then
    echo "Usage: $0 <URL>" >&2
    exit 2
fi

log() {
    echo "$(date '+%F %T') $*" | tee -a "$LOG_FILE"
}

for attempt in $(seq 1 "$RETRIES"); do
    # -L follows redirects; curl prints 000 if there is no HTTP response
    code=$(curl -s -L -o /dev/null -w '%{http_code}' --max-time "$TIMEOUT" "$URL")

    if [[ $code =~ ^2[0-9][0-9]$ ]]; then
        log "UP: $URL returned HTTP $code"
        exit 0
    fi

    log "Attempt $attempt/$RETRIES failed: HTTP $code"
    [ "$attempt" -lt "$RETRIES" ] && sleep 2
done

log "DOWN: $URL is not responding correctly (last HTTP code $code)"
exit 1
