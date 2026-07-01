#!/bin/bash
# Installs the posture-scan reminder.
#
# macOS protects ~/Documents (TCC), so launchd cannot execute scripts from
# the repo directly. We copy the runtime (notify.sh + ctl.sh) into
# ~/Library/Application Support/PostureScan and point a LaunchAgent at it.
# Re-run this any time you edit notify.sh in the repo.
set -e

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="$HOME/Library/Application Support/PostureScan"
STATE="$APP/state"
PLIST="$HOME/Library/LaunchAgents/com.boleslav.posture-scan.plist"
LABEL="com.boleslav.posture-scan"

echo "→ Installing runtime to: $APP"
mkdir -p "$APP"
cp "$SRC/notify.sh" "$APP/notify.sh"
cp "$SRC/ctl.sh"    "$APP/ctl.sh"
chmod +x "$APP/notify.sh" "$APP/ctl.sh"
rm -f "$APP/scan.html"   # legacy: the puzzle page is no longer launched

echo "→ Building floating overlay app (shows over fullscreen / ignores Focus)"
BUNDLE="$APP/PostureScan.app"
rm -rf "$BUNDLE" "$APP/overlay"
mkdir -p "$BUNDLE/Contents/MacOS"
if swiftc -O "$SRC/overlay.swift" -o "$BUNDLE/Contents/MacOS/PostureScan" 2>/dev/null; then
  cat > "$BUNDLE/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>PostureScan</string>
  <key>CFBundleIdentifier</key><string>com.boleslav.posture-scan.overlay</string>
  <key>CFBundleName</key><string>Posture Scan</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>LSUIElement</key><true/>
  <key>LSBackgroundOnly</key><false/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PL
  echo "  overlay app built"
else
  echo "  ⚠ swiftc unavailable — falling back to Notification Center banners"
  rm -rf "$BUNDLE"
fi

# seed state on first install only — don't clobber your on/off/sound prefs
if [ ! -f "$STATE" ]; then
  printf 'ENABLED=1\nSNOOZE_UNTIL=0\nSOUND=Tink\n' > "$STATE"
fi

echo "→ Writing LaunchAgent: $PLIST"
cat > "$PLIST" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$APP/notify.sh</string>
    </array>
    <key>StartCalendarInterval</key>
    <array>
        <dict><key>Minute</key><integer>0</integer></dict>
        <dict><key>Minute</key><integer>15</integer></dict>
        <dict><key>Minute</key><integer>30</integer></dict>
        <dict><key>Minute</key><integer>45</integer></dict>
    </array>
    <key>RunAtLoad</key>
    <false/>
    <key>StandardErrorPath</key>
    <string>/tmp/posture-scan.err.log</string>
    <key>StandardOutPath</key>
    <string>/tmp/posture-scan.out.log</string>
</dict>
</plist>
PLISTEOF

echo "→ Loading agent"
launchctl unload "$PLIST" 2>/dev/null || true
launchctl load -w "$PLIST"

echo "✓ Installed. A gentle overlay appears every 15 min (:00/:15/:30/:45)."
echo "  Test it now:  bash \"$SRC/ctl.sh\" test"
echo "  Turn off:     bash \"$SRC/ctl.sh\" off"
echo "  Snooze 1h:    bash \"$SRC/ctl.sh\" snooze 60"
echo "  Uninstall:    bash \"$SRC/uninstall.sh\""
