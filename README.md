# Posture Scan

A gentle reminder to run a quick posture scan. Every **15 minutes**
(:00/:15/:30/:45), a small frosted card fades in at the top-right of the screen
with a paired cue — one body/posture nudge + one attention/breath/gaze reset
(e.g. *"Lengthen the back of your neck. Find the farthest thing you can see."*),
then fades out on its own after ~11s. Click it to dismiss early. Reading it and
following it *is* the scan.

The 15 cues are release- and notice-based by design (Alexander "non-doing",
physiotherapy forward-head/scapular targets, longer-exhale breathing, the
20-20-20 / panoramic gaze, Gendlin Focusing, vipassana body scan) and are drawn
from a shuffle bag — all 15 appear before any repeats. Edit them in `notify.sh`.

It draws its **own floating window** rather than a Notification Center banner,
so it appears **over fullscreen apps** and **ignores Focus / Do Not Disturb** —
the reasons a normal notification never showed up. It never steals focus or
switches Spaces, so it won't pull you out of what you're doing.

## How it works

```
launchd (:00/:15/:30/:45)  →  notify.sh  →  open PostureScan.app  →  floating overlay
                                  │
                                  └─ reads state file (on/off/snooze/sound)
```

- **`overlay.swift`** — a borderless, non-activating panel at screen-saver
  window level that joins all Spaces. Built into `PostureScan.app` by the
  installer. Launching it via `open` (not directly) is what gives it a real GUI
  session — a bare binary run by launchd gets no WindowServer connection and
  draws nothing.
- **`notify.sh`** — picks a random cue, writes it to `cue.txt`, plays the chime,
  and opens the app. Honors the state file (quiet when off/snoozed). Falls back
  to a Notification Center banner if the app couldn't be built.
- **`ctl.sh`** — turn it on/off, snooze, change the chime, check status.
- **`install.sh` / `uninstall.sh`** — set up / tear down the LaunchAgent.

## Controls

```bash
bash ctl.sh status         # what's the current state?
bash ctl.sh off            # stop reminders (stays off until you turn on)
bash ctl.sh on             # resume
bash ctl.sh snooze 90      # pause 90 min (default 60)
bash ctl.sh sound Glass    # any macOS sound name, or "none" for silent
bash ctl.sh test           # fire one right now
```

State lives in `~/Library/Application Support/PostureScan/state`. Each fire also
appends a line to `overlay.log` there, handy if a reminder ever doesn't appear.

## Install / change / remove

```bash
bash install.sh            # install (or re-install after editing notify.sh)
bash uninstall.sh          # remove completely
```

> The repo lives in `~/Documents`, which macOS sandboxes (TCC) — launchd can't
> execute scripts from there. `install.sh` copies the runtime to
> `~/Library/Application Support/PostureScan` and points the LaunchAgent at that
> copy. Your `state` (on/off/sound prefs) is preserved across re-installs.

## Change the interval

Edit the `StartCalendarInterval` block in `install.sh` and re-run it. The four
`<dict>` entries (`Minute 0/15/30/45`) are the trigger times — drop two of them
to go back to every 30 min. Adjust the on-screen duration via `DURATION` in
`notify.sh` (seconds).

## The chess version (`chess/`)

The earlier, more involved concept — a Lichess-style chess puzzle you solve to
dismiss — is parked in [`chess/`](chess/). It's a self-contained `scan.html`
backed by real puzzles from the CC0 [Lichess puzzle database]
(https://database.lichess.org/#puzzles) and the Cburnett piece set
(CC BY-SA 3.0). It's intentionally **not** wired into the scheduler — it pulls
too much focus for deep work. Open `chess/scan.html` directly any time you
actually want an active break, or rebuild it with
`cd chess && bash fetch_assets.sh && python3 build_scan.py`.
