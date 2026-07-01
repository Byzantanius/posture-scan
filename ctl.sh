#!/bin/bash
# Control the posture-scan reminder.
#
#   bash ctl.sh on            turn reminders on
#   bash ctl.sh off           turn reminders off (stays off until you turn on)
#   bash ctl.sh snooze 90     pause for 90 minutes (default 60)
#   bash ctl.sh sound Tink    set the chime (any macOS sound, or "none")
#   bash ctl.sh status        show current state
#   bash ctl.sh test          fire a reminder right now
#
# State lives in ~/Library/Application Support/PostureScan/state and is read
# by notify.sh on every fire.

APP="$HOME/Library/Application Support/PostureScan"
STATE="$APP/state"
LABEL="com.boleslav.posture-scan"
mkdir -p "$APP"

ENABLED=1; SNOOZE_UNTIL=0; SOUND="Tink"
[ -f "$STATE" ] && . "$STATE"

save(){ printf 'ENABLED=%s\nSNOOZE_UNTIL=%s\nSOUND=%s\n' "$ENABLED" "$SNOOZE_UNTIL" "$SOUND" > "$STATE"; }

case "$1" in
  on)   ENABLED=1; SNOOZE_UNTIL=0; save; echo "✓ Reminders on." ;;
  off)  ENABLED=0; save; echo "✓ Reminders off. Re-enable with: bash ctl.sh on" ;;
  snooze)
        mins="${2:-60}"
        SNOOZE_UNTIL=$(( $(date +%s) + mins * 60 )); save
        echo "✓ Snoozed for ${mins} min (until $(date -r "$SNOOZE_UNTIL" '+%-I:%M %p'))." ;;
  sound) SOUND="${2:-Tink}"; save; echo "✓ Sound set to: $SOUND" ;;
  test) "$APP/notify.sh" 2>/dev/null || bash "$(dirname "$0")/notify.sh"; echo "✓ Fired a test reminder." ;;
  status|"")
        now=$(date +%s)
        echo "Posture scan"
        if [ "$ENABLED" != "1" ]; then echo "  state:   OFF"
        elif [ "$now" -lt "$SNOOZE_UNTIL" ]; then echo "  state:   snoozed until $(date -r "$SNOOZE_UNTIL" '+%-I:%M %p')"
        else echo "  state:   ON (fires every 15 min)"; fi
        echo "  sound:   $SOUND"
        launchctl list 2>/dev/null | grep -q "$LABEL" && echo "  agent:   loaded" || echo "  agent:   NOT loaded (run install.sh)" ;;
  *) echo "usage: bash ctl.sh {on|off|snooze [min]|sound [name]|status|test}"; exit 1 ;;
esac
