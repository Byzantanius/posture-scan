#!/bin/bash
# Gentle posture-scan reminder. Triggered by launchd at :00 and :30.
# Shows a quiet, local macOS notification — no browser, nothing to engage with.
# The banner itself carries the cue; reading it IS the scan.
#
# Respects the state file (see ctl.sh): skips when turned off or snoozed.

APP="$HOME/Library/Application Support/PostureScan"
STATE="$APP/state"

# defaults, overridden by the state file if present
ENABLED=1
SNOOZE_UNTIL=0
SOUND="Tink"
[ -f "$STATE" ] && . "$STATE"

now=$(date +%s)
[ "$ENABLED" = "1" ] || exit 0
[ "$now" -lt "$SNOOZE_UNTIL" ] && exit 0

# Paired cues: one body/posture cue + one attention/breath/gaze cue.
# Phrasing is release- and notice-based on purpose (Alexander "non-doing",
# physiotherapy forward-head/scapular-depression targets, longer-exhale
# breathing, 20-20-20 / panoramic gaze, Gendlin Focusing, vipassana scan).
cues=(
  "Lengthen the back of your neck. Find the farthest thing you can see."
  "Let your crown float up. One slow breath, longer on the exhale."
  "Drop your shoulders from your ears. Soften your gaze across the whole room."
  "Stack your ribs over your hips. Ask your body how it is — and wait."
  "Ease your chin back a touch. Rest your eyes on something far away."
  "Let your shoulder blades melt down. Sigh it out, slow."
  "Stop propping yourself up — just stop slumping. Notice where you grip."
  "Feet flat, press down and grow tall. One long, quiet exhale."
  "Lift your sternum gently. Set down what you carry for one breath."
  "Float your head back over your shoulders. Look up and out the window."
  "Find your sit bones, tip your pelvis forward. Unclench your jaw."
  "Roll your shoulders once, slowly, resettle. Widen your gaze."
  "Grow an inch taller without stiffening. Breathe out longer than in."
  "Lengthen your spine under a floating head. Soften your eyes and jaw."
  "Whatever position you're in, change it. Find the farthest point you see."
)

# Shuffle bag: draw without repeats until all 15 are used, then reshuffle.
bag="$APP/cuebag"
[ -s "$bag" ] || printf '%s\n' "${!cues[@]}" | sort -R > "$bag"
idx=$(head -n1 "$bag")
tail -n +2 "$bag" > "$bag.tmp" 2>/dev/null && mv "$bag.tmp" "$bag"
[ -n "$idx" ] || idx=$(( RANDOM % ${#cues[@]} ))
MSG="${cues[$idx]}"
TITLE="Posture scan"
SUBTITLE="A moment to recalibrate"
DUR="${DURATION:-11}"

# Preferred: our own floating overlay, packaged as a .app and launched via
# `open` so LaunchServices gives it a real GUI session (a bare binary launched
# by launchd gets no WindowServer connection and silently draws nothing).
# It floats over fullscreen apps and ignores Focus / Do Not Disturb.
# `-g` keeps it in the background so it never pulls you out of your current app.
if [ -d "$APP/PostureScan.app" ]; then
  printf '%s\n%s\n' "$MSG" "$DUR" > "$APP/cue.txt"
  [ "$SOUND" != "none" ] && afplay "/System/Library/Sounds/${SOUND}.aiff" >/dev/null 2>&1 &
  open -g -n "$APP/PostureScan.app"
  exit 0
fi

# Fallbacks (Notification Center — may be suppressed by Focus/fullscreen).
if command -v terminal-notifier >/dev/null 2>&1; then
  args=(-title "$TITLE" -subtitle "$SUBTITLE" -message "$MSG" -group posture-scan)
  [ "$SOUND" != "none" ] && args+=(-sound "$SOUND")
  terminal-notifier "${args[@]}"
elif [ "$SOUND" != "none" ]; then
  osascript -e "display notification \"$MSG\" with title \"$TITLE\" subtitle \"$SUBTITLE\" sound name \"$SOUND\""
else
  osascript -e "display notification \"$MSG\" with title \"$TITLE\" subtitle \"$SUBTITLE\""
fi
