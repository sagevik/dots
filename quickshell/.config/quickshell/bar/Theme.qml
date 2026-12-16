pragma Singleton
import QtQuick

// Shared palette, font and sizes for the whole shell.
QtObject {
    readonly property color bg:      "#000000"
    readonly property color fg:      "#b3b3b3"
    readonly property color hid:     "#44424d"
    readonly property color fgd:     "#64727d"
    readonly property color red:     "#f7768e"
    readonly property color focused: "#f3b37c"

    // Font: Hack, 12px, bold. Text only; icons are SVGs (Icons.qml).
    readonly property string fontFamily: "Hack"
    readonly property int fontSize: 12
    readonly property bool fontBold: true

    property int iconSize: Math.round(fontSize * 1.2)
    // Gap between an SVG icon (BarIcon) and the module text.
    readonly property int iconGap: Math.round(fontSize * 0.35)

    // Reminders
    readonly property int reminderFontSize: 16
    readonly property int maxReminders: 5
    readonly property int remTipOffset: fontSize + 11

    readonly property int barHeight: fontSize + 8
    // readonly property int barHeight: 20
    // Module spacing. Every bar module pads itself:
    // gap between adjacent modules = rightPadding + leftPadding.
    // Per-module deviation: e.g. rightPadding: Root.Theme.rightPadding + 4.
    readonly property int leftPadding: 1
    readonly property int rightPadding: Math.round(fontSize * 0.6)

    readonly property int widgetDropdownOffset: 3

    // Max text widths (px, ~7px/char at 12px bold)
    readonly property int mprisMaxWidth: 320   // ~45 chars
    readonly property int titleMaxWidth: 700   // ~100 chars

    readonly property int trayIconSize: fontSize + 2
    readonly property int traySpacing: 4
    // Visible gap (px) between the tray and the module to its left
    // (notifications) / right (power menu). The tray subtracts the
    // neighbors' own padding, so these are the total gaps; tune freely
    // (values below the neighbor padding are fine).
    readonly property int trayGapLeft: 4
    readonly property int trayGapRight: 4

    // notifications / OSD
    readonly property color border:    "#333333"   // window borders
    readonly property color btnBg:     "#222222"   // buttons
    readonly property color btnHover:  "#444444"
    readonly property color btnActive: "#555555"
    readonly property color critBg:    "#1a0000"   // critical card background
    readonly property color critBorder:"#ff5555"
    readonly property color muteRed:   "#d8647e"   // OSD "muted" text
    readonly property color barEmpty:  "#444444"   // OSD bar track
    readonly property color timeFg:    "#777777"

    readonly property int notifWidth: 300          // popup card width
    readonly property int notifSummarySize: 14
    readonly property int notifBodySize: 12
    readonly property int notifTimeSize: 11
    readonly property int notifTimeout: 10000      // normal urgency, ms
    readonly property int notifTimeoutLow: 5000    // low urgency, ms
    // critical urgency: never expires

    readonly property int centerWidth: 500         // notification center
    readonly property int centerHeight: 600

    readonly property int osdWidth: 300
    readonly property int osdHeight: 56
    readonly property int osdTimeout: 2000         // ms
}
