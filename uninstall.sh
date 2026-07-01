#!/bin/bash
# Removes the posture-scan reminder.
PLIST="$HOME/Library/LaunchAgents/com.boleslav.posture-scan.plist"
APP="$HOME/Library/Application Support/PostureScan"

launchctl unload "$PLIST" 2>/dev/null || true
rm -f "$PLIST"
rm -rf "$APP"
echo "✓ Posture-scan reminder removed."
