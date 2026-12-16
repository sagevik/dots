# quickshell-bar

Quickshell desktop shell for MangoWM: top bar, notification daemon
and center, volume/mic/brightness OSD, and reminders. One process,
one config (`qs -c bar`).

## Requirements

- `quickshell` 0.3.x
- MangoWM with its IPC socket (`$MANGO_INSTANCE_SIGNATURE`) and `mmsg`
- Qt 6.5+ with `QtQuick.Effects` and the Qt SVG image plugin
  (`qt6-svg`): every icon is an SVG in `assets/icons/`, listed in
  `Icons.qml`. No icon font is needed; any text font works (set in
  `Theme.qml`, default Hack: `ttf-hack`).

External commands used by individual widgets (a missing one only
breaks that widget's action):

| Command                                   | Used by                            |
|-------------------------------------------|------------------------------------|
| `arch-setup-update` (arch-setup)         | update counter (`--check`), falls back to `checkupdates` |
| `foot`, `arch-setup-update`, `arch-setup-snapshots`, `btop` | update / snapshot / CPU click actions |
| `pavucontrol`                             | audio middle-click                 |
| `blueman-manager`, `nm-connection-editor` | BT headphone click, tray overrides |
| `powerprofilesctl`                        | power profile widget               |
| `brightnessctl`                           | brightness OSD                     |
| `pw-play`                                 | reminder alarm sound               |
| `hyprlock`, `systemctl`                   | power menu                         |
| `fuzzel`                                  | `scripts/setbrightness.sh`         |
| `wl-copy` (wl-clipboard)                  | notification copy button           |

## Install and run

```sh
mkdir -p ~/.config/quickshell
cp -r bar ~/.config/quickshell/bar
qs -c bar                 # foreground: QML errors + [mango] logs on stderr
```

MangoWM autostart:

```sh
setsid -f qs -c bar
```

Hot reload is automatic: save any `.qml` and the shell updates live.
`qs -c bar` must inherit `MANGO_INSTANCE_SIGNATURE`, which it does when
started from mango autostart or a terminal inside the session.

No other notification daemon may run -- the shell owns
`org.freedesktop.Notifications`. If popups never appear, check the
owner with `busctl --user status org.freedesktop.Notifications`.

## Layout

One bar per output (follows hotplug). Notification popups, the
notification center and the OSD follow the mango-focused output.

```
left:   keymode | tags | layout | window title
center: [reminder] clock
right:  media | updates | BT headphones | output | input | cpu |
        battery | power profile | notifications | tray | power menu
```

| Widget         | Shows                                                     | Interaction |
|----------------|-----------------------------------------------------------|-------------|
| Keymode        | current mango keymode (hidden for `default`)              | -- |
| Tags           | occupied/active/urgent tags; active orange, urgent red; OVERVIEW label when all tags are active | left: view tag, right: toggle tag |
| Layout         | `[symbol]`, full name on hover                            | click: layout menu (enters keymode `LAYOUT`, restored on any close) |
| Window title   | focused client title, elided                              | -- |
| Reminder       | alarm icon + countdown, only while reminders exist        | left: prompt, middle: +5 min to next, right: cancel next |
| Clock          | `HH:mm`; hover shows month calendar                       | left: reminder prompt, right: toggle `yyyy-MM-dd HH:mm`, scroll on calendar: change month |
| Media (MPRIS)  | most recently active Playing player, else Paused; hidden when stopped | click: play/pause |
| Updates        | icon when repo/AUR updates are pending (red: kernel updated, reboot needed); counts + last update on hover | left: `arch-setup-update` in foot, right: snapshot list, middle: re-check |
| BT headphones  | icon while the default output is a bluetooth device       | click: blueman-manager |
| Output / Input | default sink/source volume (capped at 100%), dimmed + crossed-out icon when muted | left: mute, middle: pavucontrol, right: device menu, scroll: +-2% |
| CPU            | usage, 10 s interval                                      | click: btop in foot |
| Battery        | level icon, charging/plugged state, blinks at <=10% while discharging | hover: percent + status |
| Power profile  | icon per profile                                          | click: profile menu |
| Notifications  | bell (see Notifications)                                  | click: DND / center menu |
| Tray           | SNI items                                                 | left: menu if the item has one, else activate; right: menu; middle: secondary activate |
| Power menu     | power icon                                                | click: Lock / Suspend / Logout / Reboot / Shutdown |

Tray left-click overrides: blueman-applet opens `blueman-manager`,
nm-applet opens `nm-connection-editor` (`modules/Tray.qml ::
leftClickOverrides`).

Present in `modules/` but not placed in `Bar.qml`: `MainMenuWidget`
(launcher dropdown), `DiskWidget` (df usage), `BluetoothWidget` (any
connected BT device).

## Files

```
shell.qml                 root: bars per output, popups, center, OSD,
                          reminder windows, bar + reminder IPC
Bar.qml                   module layout
Theme.qml                 colors, font, sizes, timeouts
Icons.qml                 every icon: SVG paths + size factors
Reminder.qml              reminder state, parsing, persistence, sound
NotificationPopups.qml    popup stack (top-right, overlay layer)
NotificationCenter.qml    center window
OsdPopup.qml              volume / mic / brightness / text OSD
modules/                  bar widgets, notification card, reminder UI
services/                 Mango, Notifs, Osd, CpuStat, Disk, Updates,
                          PowerProfiles singletons
scripts/setbrightness.sh  fuzzel prompt -> brightness OSD
assets/icons/             SVG icons (white, tinted by modules/BarIcon.qml)
assets/icons/alt/         unused alternative icons (calmer CPU variants)
```

## IPC reference

`qs -c bar ipc show` lists everything live.

| Target         | Function                          | Effect |
|----------------|-----------------------------------|--------|
| `bar`          | `toggle` / `show` / `hide`        | map/unmap all bars (exclusive zones released; notifications, OSD, reminders keep running) |
| `notifs`       | `toggleCenter`                    | toggle notification center |
|                | `showCenter` / `hideCenter`       | open / close center (idempotent) |
|                | `isCenterOpen`                    | prints `true` / `false` |
|                | `toggleDnd`                       | toggle Do Not Disturb (silent) |
|                | `setDnd <true\|false>`            | set DND (idempotent, silent) |
|                | `showDnd`                         | OSD with current DND state, no change |
|                | `isDnd`                           | prints `true` / `false` |
|                | `status`                          | JSON: `dnd`, `count`, `urgentUnseen`, `centerOpen` |
|                | `clear`                           | dismiss all notifications |
|                | `copyLatest`                      | copy newest notification (summary + body) to the clipboard |
| `osd`          | `brightnessUp` / `brightnessDown` | +-5% and show OSD |
|                | `brightnessSet <0-100>`           | set and show OSD |
|                | `brightness`                      | show OSD only |
| `reminder`     | `open`                            | open the reminder prompt |
|                | `set <spec> <label>`              | add a reminder (`""` for no label), default heads-up |
|                | `setLead <spec> <label> <lead>`   | add with heads-up `<lead>` (`10m`, `1h`, `off`) |
|                | `extend <duration>`               | extend the firing or soonest reminder |
|                | `cancel`                          | clear all reminders |
|                | `status`                          | human-readable list, or `idle` |
| `pacman`       | `refresh`                         | re-run the update check now (`arch-setup-update` calls it when done) |
| `powerprofile` | `refresh`                         | re-read the active profile |
| `mango`        | `refresh`                         | full monitor/tag resync |
| `keymode`      | `set <mode>`                      | override the displayed keymode (normally not needed) |

Volume and mic need no IPC: any change to the default sink/source
(`wpctl` keybinds, bar scroll, headset buttons) shows the OSD.

```sh
wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%+
wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-
wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
```

Brightness is push-based over IPC because sysfs backlight attributes
do not deliver reliable inotify events; the shell runs `brightnessctl`
itself and shows the result.

## Mango integration

State is read straight from mango's Unix socket
(`$MANGO_INSTANCE_SIGNATURE`): one plain-text command per line out,
one JSON object per line back -- the same mechanism Noctalia's mango
backend uses.

- persistent `watch all-monitors`: tags (`index`, `is_active`,
  `is_urgent`, `client_count`), `layout_symbol`, active client title,
  per monitor -- drives the whole left side
- persistent `watch keymode`: instant keymode display, no polling
- one-shot connections: `get all-monitors` (startup snapshot),
  `dispatch viewcrossmon,<n>,<output>` (tag click),
  `dispatch toggleview,<n>` (tag right-click)
- dropped watch sockets reconnect every 2 s (mango restart)

Actions outside the socket client use `mmsg` (the layout menu sets
keymode `LAYOUT` / `default` with it). Scripts do the same; the bar
picks up the result through its watch streams, so no signal or
follow-up query is needed. The bar exposes no mango dispatch IPC of
its own.

Keymode pattern for a wmenu script launched from a keybind, reset on
every exit path (selection, Esc, error, signal):

```sh
trap 'mmsg dispatch setkeymode,default' EXIT
trap 'exit 1' INT TERM HUP
mmsg dispatch setkeymode,NOTIFICATIONS
```

## Notifications

Backend: `services/Notifs.qml` (native `NotificationServer` with
actions, images and body; markup is not advertised and is stripped if
sent anyway).

Model:

- A notification stays tracked until closed. Popup timeout only hides
  the popup; it remains in the center. Closing (card X, Clear All, the
  sending app) removes it everywhere.
- Transient notifications skip the center and expire with their popup.
- Timeouts: app-supplied, else low 5 s, normal 10 s, critical never.
  Hovering a popup pauses its timer.
- Critical cards: red border, dark red background.
- `x-canonical-private-synchronous` replaces same-tag notifications.
- Clicking a card invokes its default action (or dismisses a popup);
  action buttons invoke and dismiss unless the notification is
  resident.
- Copy button (below the card's X, popups and center): copies
  `summary` + newline + `body`, markup stripped, via `wl-copy`. The
  button shows a check mark for 1.2 s on success; a failure (e.g.
  `wl-copy` missing) shows an OSD. The card is not dismissed. Hidden
  when the notification has no text. Keybind:
  `qs -c bar ipc call notifs copyLatest`.

Center (`NotificationCenter.qml`): header with DND, Clear All and close
(X) buttons, list with relative timestamps, Esc closes. Clear All
dismisses everything and closes the center 2 s later
(`clearCloseDelay`); closing it earlier cancels that. The DND button
is orange with black text while DND is on.

Do Not Disturb suppresses all popups, critical included; everything
still lands in the center.

Bar widget (`modules/NotificationWidget.qml`):

| Icon color         | Meaning |
|--------------------|---------|
| fg                 | normal |
| orange (`focused`) | DND on (bell-off icon) |
| red                | critical notification(s) arrived during DND and are not acknowledged |

Acknowledge = open the center (clears all) or close the notification.
Red persists after DND is turned off until acknowledged. A critical
arriving while the center is already open is not flagged. Hover shows
count, DND state and unseen urgent count. Click opens a menu: toggle
DND, show/hide center.

State changes over IPC are silent by design; `showDnd` is the separate
feedback step. It uses the OSD because a notification would be
suppressed by DND itself. Keybind with feedback:

```sh
sh -c 'qs -c bar ipc call notifs toggleDnd && qs -c bar ipc call notifs showDnd'
```

Script use:

```sh
state=$(qs -c bar ipc call notifs isDnd 2>/dev/null) || exit 1   # bar not running
[ "$state" = "true" ] && echo "DND on"
```

## OSD

`services/Osd.qml` + `OsdPopup.qml`: top-right on the focused output,
2 s timeout, restarted on every update. Modes:

- level: label + percent + track/fill bar (volume, mic, brightness);
  muted shows a red "muted" line instead of the bar
- text: label + colored detail line (DND status)

Notification popups shift down while the OSD is visible.

## Reminders

Up to 5 concurrent reminders (`Theme.maxReminders`). State is persisted
to `Quickshell.statePath("reminders.json")` (usually
`~/.local/state/quickshell/by-shell/<shell-id>/reminders.json`), so
reminders survive shell restarts and reboots. Deadlines are wall-clock
based and stay correct across suspend. A reminder whose time passed
while the shell was down fires on startup, marked
"missed - was due <time>". The old location
(`$XDG_RUNTIME_DIR/qs-reminder.json`) is imported once if the new file
is empty. `persist: false` in `Reminder.qml` disables persistence.

Time specs (prompt and IPC):

- duration, unit required: `30m`, `45s`, `1h10m`, `2h 30m`, `1d`
- clock time, next occurrence: `9`, `10` (on the hour), `930`,
  `1430`, `10:00`, `10.00`, optional `at` prefix

Prompt (`ipc call reminder open`, widget left-click, or clock
left-click): active list (label first, elided if too long - hover
shows it in full; then set time and time left, right-aligned; cancel),
optional label, time field, heads-up selector, quick chips
5/10/15/25/45/60 min. Return adds and closes; the add button and chips
add and keep the prompt open; Esc closes.

Heads-up (pre-reminder): a second, earlier alert so there is
preparation time. Set with the square button right of the time field,
which shows the current value and opens a dropdown
`off 1m 2m 5m 10m 15m 30m 1h` (Esc or a click outside closes it).
Default `5m` (`defaultLeadMin`), reset on every prompt open; Up/Down
in either text field steps it. Applies to the time field and the quick chips.
If the lead is >= the time remaining (e.g. 5m heads-up on a 3m
reminder) the heads-up is skipped; the preview line says so.

The main alarm is independent of the heads-up and always fires at the
set time. Heads-up alert (bell sound, `preSoundFile`): "ok" / Esc /
Return acknowledges it, snooze chips re-show the heads-up later (only
steps that land before the deadline are offered), "cancel reminder"
drops the whole reminder. Extending an armed reminder re-arms its
heads-up against the new deadline; snoozing a fired alarm does not.

Alert (modal, plays the freedesktop alarm sound via `pw-play`):
snooze chips 5/10/15/30/60 min (keys `1`-`5`), "custom" opens the
prompt, Esc/Return dismiss. A firing alarm takes priority over a
pending heads-up.

```sh
qs -c bar ipc call reminder set 20m "tea"                 # default heads-up
qs -c bar ipc call reminder set 1430 ""
qs -c bar ipc call reminder setLead 1430 "standup" 10m    # custom heads-up
qs -c bar ipc call reminder setLead 25m "pasta" off       # no heads-up
qs -c bar ipc call reminder extend 10m
qs -c bar ipc call reminder status
```

Config (sound files, `playSound`, `playPreSound`, `persist`, chip
steps, `leadSteps`, `defaultLeadMin`) is at the top of `Reminder.qml`.
Set `defaultLeadMin: 0` to make "no heads-up" the default.

## Scripts

`scripts/setbrightness.sh`: fuzzel prompt for a 0-100 value, sets it
via `ipc call osd brightnessSet`.

## Tuning

- Colors, font, bar height, widths, notification/OSD sizes and
  timeouts: `Theme.qml`. Module spacing comes from
  `Theme.leftPadding` / `Theme.rightPadding`; every module pads itself.
- Icons: all in `Icons.qml`. SVG icons are `Icons.svg.*`, resolved
  against `Icons.svgDir` (move the assets folder -> change one line).
- SVG icons: draw in white in a 14x14 viewBox with the ink filling
  y 1..13, vertically centered (the shared ink box, so equal size
  factors give equal heights), put the file in `assets/icons/`, add it
  to `Icons.svg` and a size factor to `Icons.svgSize`, and show it with
  `BarIcon { source: Root.Icons.svg.<name>; factor: Root.Icons.svgSize.<name>; color: root.color }`.
  Rendered size = `Theme.iconSize * factor`, so icons follow
  `Theme.fontSize`. Gap to the text: `Theme.iconGap`.
- Tray spacing: `Theme.trayGapLeft` / `Theme.trayGapRight` (total gap
  to the neighboring modules), `Theme.traySpacing` between tray icons.
- Module order: `Bar.qml`.
- Layout menu entries: `modules/LayoutBox.qml :: layouts`.
- Power menu commands: `modules/PowerMenuWidget.qml :: actions`.
- Power profile order: `services/PowerProfiles.qml`; icons: `Icons.qml`.
- Update check interval (1 h): `services/Updates.qml`.

## Quickshell 0.3.x API sensitivity

Places most likely to need adjustment after a Quickshell update:

- Tray menus (`modelData.display()` in `modules/Tray.qml`)
- `Notification` signal names (`closed`, `summaryChanged`,
  `bodyChanged`) in `services/Notifs.qml :: ingest` -- check stderr on
  the first notification if nothing shows
- `WlrLayershell.keyboardFocus` on the center (Esc-to-close only)
- `SystemClock.enabled` (center timestamps)
- UPower percentage scale (normalized for both 0..1 and 0..100 in
  `BatteryWidget.qml`)
- MPRIS artist field (`trackArtist` / `trackArtists` both handled)
