#!/bin/bash
# AH Savant Color Bridge v1.1 installer — run ON THE SAVANT HOST (user RPM)
# Usage: bash install.sh <Home_Assistant_IP> [Blueprint_component_name]
set -e
HA_HOST="${1:?Usage: bash install.sh <HA_IP> [Component]}"
COMP="${2:-HaaS}"
SRC="$(cd "$(dirname "$0")" && pwd)"
DST="/Users/RPM/ah_color_bridge"
PL="$HOME/Library/LaunchAgents/com.automatichomes.savantcolor.plist"
mkdir -p "$DST" "$HOME/Library/LaunchAgents"
if [ "$SRC" != "$DST" ]; then cp "$SRC/ah_savant_color_bridge.sh" "$SRC/ah_color_parse.awk" "$SRC/uninstall.sh" "$DST/"; fi
chmod +x "$DST/ah_savant_color_bridge.sh"
sed -e "s/__HA_HOST__/$HA_HOST/" -e "s/__COMP__/$COMP/" "$SRC/com.automatichomes.savantcolor.plist" > "$PL"
launchctl unload "$PL" 2>/dev/null || true
launchctl load "$PL"
sleep 2
if pgrep -f ah_savant_color_bridge.sh >/dev/null; then
  echo "OK: AH Savant Color Bridge running -> $HA_HOST:8080 (component $COMP)"
else
  echo "ERROR: bridge did not start. Check $DST/bridge.err"
fi
