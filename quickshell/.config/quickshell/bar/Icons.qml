pragma Singleton
import QtQuick

// Every icon used by the shell, in one place; modules reference these
// properties by name.
//
// SVG icons (Icons.svg.*) are rendered with modules/BarIcon.qml. They
// must be drawn in white; BarIcon tints them to the module color.
// All SVGs share one ink box: drawn within y 1..13 of the 14x14
// viewBox, vertically centered, so equal size factors give equal
// heights. Icons.svgSize.* fine-tunes each one's size relative to
// Theme.iconSize, so it still scales when Theme.fontSize changes.
//
// The only text symbols left (check, close) are plain Unicode, present
// in any text font; no icon font is needed.
QtObject {
    id: root

    // svg icons
    // All SVG assets live in this folder; if it moves, change only this.
    readonly property url svgDir: Qt.resolvedUrl("assets/icons/")
    readonly property QtObject svg: QtObject {
        readonly property url cpu:     root.svgDir + "cpu.svg"
        readonly property url alarm:   root.svgDir + "alarm.svg"
        readonly property url updates: root.svgDir + "updates.svg"
        // notifications (bell / bell with slash = DND on)
        readonly property url bell:    root.svgDir + "bell.svg"
        readonly property url bellOff: root.svgDir + "bell-off.svg"
        // power menu (power = bar button + Shutdown entry)
        readonly property url power:   root.svgDir + "power.svg"
        readonly property url lock:    root.svgDir + "lock.svg"
        readonly property url suspend: root.svgDir + "suspend.svg"
        readonly property url logout:  root.svgDir + "logout.svg"
        readonly property url reboot:  root.svgDir + "reboot.svg"
        // battery: outline + fill (clipped to the level by BatteryWidget),
        // charging, and plug (on AC, fully charged)
        readonly property url battery:         root.svgDir + "battery.svg"
        readonly property url batteryFill:     root.svgDir + "battery-fill.svg"
        readonly property url batteryCharging: root.svgDir + "battery-charging.svg"
        readonly property url plug:            root.svgDir + "plug.svg"
        // disk, bluetooth, media state
        readonly property url disk:      root.svgDir + "disk.svg"
        readonly property url bluetooth: root.svgDir + "bluetooth.svg"
        readonly property url play:      root.svgDir + "play.svg"
        readonly property url pause:     root.svgDir + "pause.svg"
        // audio: speaker on / muted (x); microphone / muted (slash);
        // headphones. The volume level is shown as text, not in the icon.
        readonly property url volumeHigh:    root.svgDir + "volume-high.svg"
        readonly property url volumeOff:     root.svgDir + "volume-off.svg"
        readonly property url microphone:    root.svgDir + "microphone.svg"
        readonly property url microphoneOff: root.svgDir + "microphone-off.svg"
        readonly property url headphones:    root.svgDir + "headphones.svg"
        // power profiles (one speedometer, needle position per profile)
        readonly property url powerSaver:  root.svgDir + "profile-power-saver.svg"
        readonly property url balanced:    root.svgDir + "profile-balanced.svg"
        readonly property url performance: root.svgDir + "profile-performance.svg"
        // notification card: copy summary + body to the clipboard
        readonly property url copy: root.svgDir + "copy.svg"
    }
    // Size factor per SVG icon: rendered size = Theme.iconSize * factor.
    // Keep them equal for equal icon heights (the SVGs share one ink
    // box); change one only to deliberately set an icon apart.
    readonly property QtObject svgSize: QtObject {
        readonly property real cpu:          0.85
        readonly property real alarm:        0.85
        readonly property real updates:      0.85
        readonly property real bell:         0.85   // bell + bellOff
        readonly property real power:        0.85
        readonly property real lock:         0.85
        readonly property real suspend:      0.85
        readonly property real logout:       0.85
        readonly property real reboot:       0.85
        readonly property real powerProfile: 0.85   // all three profiles
        readonly property real battery:      0.85   // all battery icons
        readonly property real volume:       0.85   // speaker on + muted
        readonly property real microphone:   0.85   // microphone + muted
        readonly property real headphones:   0.85
        readonly property real disk:         0.85
        readonly property real bluetooth:    0.85
        readonly property real media:        0.85   // play + pause
        readonly property real copy:         0.85   // notification card
    }

    // Speaker icon for the output mute state.
    function volume(muted) {
        return muted ? svg.volumeOff : svg.volumeHigh;
    }

    // power profiles
    // SVG per powerprofilesctl profile name; "" for an unknown profile
    // (the widget then shows the name as text).
    function powerProfile(name) {
        switch (name) {
        case "power-saver": return svg.powerSaver;
        case "balanced":    return svg.balanced;
        case "performance": return svg.performance;
        default:            return "";
        }
    }

    // plain Unicode (present in any text font)
    readonly property string check: "\u2713"   // ✓
    readonly property string close: "\u00d7"   // ×
}
