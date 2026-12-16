import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import ".." as Root

// Bluetooth-audio indicator: visible only while the *default output*
// is a bluetooth device (blueman-applet in the tray covers general
// BT state). PipeWire exposes bluez devices as nodes named
// "bluez_output.<mac>.<profile>", so the check is on the default
// sink's node name -- event-driven, follows every output switch.
BarText {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool btOut:
        sink !== null && String(sink.name ?? "").startsWith("bluez")

    PwObjectTracker {
        objects: root.sink !== null ? [root.sink] : []
    }

    visible: btOut
    // Icon-only BarText: the SVG sits in the left padding.
    leftPadding: Root.Theme.leftPadding + icon.width
    text: ""
    // Deviation: visually paired with the sink AudioNode to its
    // right, so only a small gap between them.
    rightPadding: Math.round(Root.Theme.iconGap / 2)

    BarIcon {
        id: icon
        source: Root.Icons.svg.headphones
        factor: Root.Icons.svgSize.headphones
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            Quickshell.execDetached(["blueman-manager"]);
    }

    ToolTipText {
        visible: root.hovered
        // Human-readable device name of the active BT output.
        text: root.sink !== null
            ? String(root.sink.description ?? root.sink.name ?? "")
            : ""
        anchorItem: root
    }
}
