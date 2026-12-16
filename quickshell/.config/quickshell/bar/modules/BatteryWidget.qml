import QtQuick
import Quickshell.Services.UPower
import ".." as Root

// Battery: SVG outline with a continuous level fill, bolt while
// charging, plug when full on AC; blink on critical (<=10%, not charging).
// The level is battery-fill.svg clipped from the top to the charge,
// snapped to whole pixels.
BarText {
    id: root

    readonly property var dev: UPower.displayDevice

    // Normalize: quickshell exposes 0..1
    readonly property int pct: dev !== null
        ? Math.round((dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage))
        : 0
    readonly property bool charging: dev !== null
        && (dev.state === UPowerDeviceState.Charging
            || dev.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: dev !== null
        && dev.state === UPowerDeviceState.FullyCharged
    readonly property bool critical: pct <= 10 && !charging && !full

    readonly property string statusText: {
        if (dev === null)
            return "";
        switch (dev.state) {
        case UPowerDeviceState.Charging:         return "Charging";
        case UPowerDeviceState.PendingCharge:    return "Pending charge";
        case UPowerDeviceState.Discharging:      return "Discharging";
        case UPowerDeviceState.PendingDischarge: return "Pending discharge";
        case UPowerDeviceState.FullyCharged:     return "Fully charged";
        case UPowerDeviceState.Empty:            return "Empty";
        default:                                 return "Unknown";
        }
    }

    visible: dev !== null && dev.isLaptopBattery

    leftPadding: Root.Theme.leftPadding + icon.width + Root.Theme.iconGap
    text: pct + "%"

    Item {
        id: icon
        readonly property int size:
            Math.round(Root.Theme.iconSize * Root.Icons.svgSize.battery)
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
        width: size
        height: size

        BarIcon {
            source: root.charging ? Root.Icons.svg.batteryCharging
                  : root.full ? Root.Icons.svg.plug
                  : Root.Icons.svg.battery
            size: icon.size
            color: root.color
        }

        // Level fill. battery-fill.svg covers grid rows 4..11 of the
        // 14-unit icon grid (inside battery.svg); this clip shows its
        // bottom `pct` part. Keep fillTop/fillBottom in sync with the SVG.
        Item {
            id: level
            readonly property real fillTop: 4
            readonly property real fillBottom: 11
            readonly property real unit: icon.size / 14
            // Top edge of the visible fill, on a whole pixel; any charge
            // above 0 shows at least one pixel row.
            readonly property int edgeY: Math.min(
                Math.round((fillBottom - (fillBottom - fillTop) * root.pct / 100) * unit),
                Math.round(fillBottom * unit) - (root.pct > 0 ? 1 : 0))

            visible: !root.charging && !root.full
            y: edgeY
            width: icon.size
            height: icon.size - edgeY
            clip: true

            BarIcon {
                y: -level.y
                source: Root.Icons.svg.batteryFill
                size: icon.size
                color: root.color
            }
        }
    }

    property bool blinkOn: false
    Timer {
        running: root.critical
        interval: 250
        repeat: true
        onTriggered: root.blinkOn = !root.blinkOn
    }
    baseColor: critical
        ? (blinkOn ? Root.Theme.red : Root.Theme.focused)
        : Root.Theme.fg
    hoverable: !critical

    ToolTipText {
        visible: root.hovered && root.dev !== null
        text: root.pct + "% - " + root.statusText
        anchorItem: root
        anchor.rect.y: Root.Theme.barHeight + Root.Theme.widgetDropdownOffset
    }
}
