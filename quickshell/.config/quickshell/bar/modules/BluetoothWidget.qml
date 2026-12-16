import QtQuick
import Quickshell
import Quickshell.Bluetooth
import ".." as Root

// Bluetooth via the native BlueZ service: icon visible when a device
// is connected. Event-driven D-Bus state, no polling.
BarText {
    id: root

    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)

    visible: connected.length > 0
    // Icon-only BarText: the SVG sits in the left padding.
    leftPadding: Root.Theme.leftPadding + icon.width
    text: ""

    BarIcon {
        id: icon
        source: Root.Icons.svg.bluetooth
        factor: Root.Icons.svgSize.bluetooth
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
        text: root.connected.map(d => d.name).join(", ")
        anchorItem: root
    }
}
