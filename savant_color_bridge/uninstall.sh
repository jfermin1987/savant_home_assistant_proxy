#!/bin/bash
# Removes the AH Savant Color Bridge from the Savant host.
PL="$HOME/Library/LaunchAgents/com.automatichomes.savantcolor.plist"
launchctl unload "$PL" 2>/dev/null; rm -f "$PL"; rm -rf /Users/RPM/ah_color_bridge
echo "AH Savant Color Bridge removed."
