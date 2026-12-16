import QtQuick
import Quickshell
import ".." as Root

// Tooltip: Theme.bg background, Theme.fg text, no border.
PopupWindow {
    id: root

    required property Item anchorItem
    property alias text: label.text
    property int gap: 6

    // Anchor relative to the item itself; Quickshell maps to window
    // space and tracks layout changes. No manual mapToItem.
    anchor.item: anchorItem
    anchor.rect.x: (anchorItem.width - root.implicitWidth) / 2
    anchor.rect.y: anchorItem.height + root.gap

    implicitWidth: label.implicitWidth + 12
    implicitHeight: label.implicitHeight + 8
    color: Root.Theme.bg

    Text {
        id: label
        anchors.centerIn: parent
        color: Root.Theme.fg
        font.family: Root.Theme.fontFamily
        font.pixelSize: Root.Theme.fontSize
        font.bold: true
    }
}
