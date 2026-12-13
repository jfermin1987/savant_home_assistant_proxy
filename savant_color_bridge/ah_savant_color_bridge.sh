#!/bin/bash
# AH Savant Color Bridge v1.1 — Automatic Homes
# Watches the macOS unified log for the DimmerSet service events that the Savant
# app sends to the Home Assistant component (bleColor = {red, green, blue,
# white, kelvin}) and forwards them to the Savant HA proxy add-on as:
#   acb,dimmer_set,<id>,<level>,<r>,<g>,<b>,<w>,<kelvin>,<curve>
# One short TCP connection per event, so add-on restarts never drop a color.
HA_HOST="${HA_HOST:-192.168.1.98}"   # Home Assistant IP (Savant proxy add-on)
HA_PORT="${HA_PORT:-8080}"
COMP="${COMP:-HaaS}"                 # Blueprint component name of the HA profile
DIR="$(cd "$(dirname "$0")" && pwd)"

PRED='process == "svc" AND eventMessage CONTAINS "SVC_ENV_LIGHTING-DimmerSet"'

send() {
  # -G 2: connect timeout; -w 2: close after sending
  printf '%s\n' "$1" | /usr/bin/nc -G 2 -w 2 "$HA_HOST" "$HA_PORT" > /dev/null 2>&1 \
    || echo "$(date '+%F %T') could not reach $HA_HOST:$HA_PORT: $1" >&2
}

while true; do
  /usr/bin/log stream --style compact --predicate "$PRED" 2>/dev/null \
  | /usr/bin/awk -v comp="$COMP" -f "$DIR/ah_color_parse.awk" \
  | while IFS= read -r line; do
      [ -n "$line" ] && send "$line" &
    done
  sleep 2
done
