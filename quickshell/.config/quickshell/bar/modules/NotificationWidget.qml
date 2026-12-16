import QtQuick
import Quickshell
import "../services" as S
import ".." as Root

// Notification status. Icon color:
//   fg       normal
//   focused  DND on
//   red      unacknowledged critical notification(s) arrived under DND
//            (cleared by opening the center or closing them)
// Click -> dropdown: toggle DND / toggle notification center.
// Icon-only BarText: the SVG bell sits in the left padding.
BarText {
    id: root

    property bool menuOpen: false

    readonly property bool dnd: S.Notifs.dnd
    readonly property bool urgent: S.Notifs.urgentPending
    readonly property int count: S.Notifs.history.length

    leftPadding: Root.Theme.leftPadding + icon.width
    text: ""
    baseColor: urgent ? Root.Theme.red
             : dnd || menuOpen ? Root.Theme.focused
             : Root.Theme.fg
    // Keep red visible on hover; otherwise the usual orange hover.
    hoverColor: urgent ? Root.Theme.red : Root.Theme.focused

    BarIcon {
        id: icon
        source: root.dnd ? Root.Icons.svg.bellOff : Root.Icons.svg.bell
        factor: Root.Icons.svgSize.bell
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            root.menuOpen = !root.menuOpen;
    }

    ToolTipText {
        visible: root.hovered && !root.menuOpen
        anchorItem: root
        text: {
            const parts = [root.count + (root.count === 1
                ? " notification" : " notifications")];
            if (root.dnd)
                parts.push("DND on");
            const u = S.Notifs.unseenUrgent.length;
            if (u > 0)
                parts.push(u + " urgent unseen");
            return parts.join(" · ");
        }
    }

    Timer {
        id: closeTimer
        interval: 1500
        onTriggered: root.menuOpen = false
    }

    onMenuOpenChanged: menuOpen ? closeTimer.restart() : closeTimer.stop()

    readonly property var entries: [
        {
            id: "dnd",
            icon: Root.Icons.svg.bellOff,
            label: "Do Not Disturb",
            checked: root.dnd
        },
        {
            id: "center",
            icon: Root.Icons.svg.bell,
            label: S.Notifs.centerOpen ? "Hide notification center"
                                       : "Show notification center",
            checked: false
        }
    ]

    function activate(id) {
        root.menuOpen = false;
        if (id === "dnd")
            S.Notifs.toggleDnd();
        else if (id === "center")
            S.Notifs.toggleCenter();
    }

    PopupWindow {
        id: menu
        visible: root.menuOpen

        anchor.item: root
        anchor.rect.x: (root.width - menu.implicitWidth) / 2
        anchor.rect.y: root.height + Root.Theme.widgetDropdownOffset

        implicitWidth: col.implicitWidth
        implicitHeight: col.implicitHeight
        color: Root.Theme.bg

        Item {
            anchors.fill: parent

            HoverHandler {
                onHoveredChanged: hovered
                    ? closeTimer.stop()
                    : closeTimer.restart()
            }

            Column {
                id: col
                Repeater {
                    model: root.entries
                    delegate: Item {
                        id: entry
                        required property var modelData
                        readonly property color fgColor:
                            entryArea.containsMouse || modelData.checked
                                ? Root.Theme.focused : Root.Theme.fg
                        width: Math.max(col.implicitWidth,
                                        entryRow.implicitWidth + 24)
                        height: entryRow.implicitHeight + 12
                        Row {
                            id: entryRow
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            spacing: Root.Theme.iconGap
                            BarIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                source: entry.modelData.icon
                                factor: Root.Icons.svgSize.bell
                                color: entry.fgColor
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.label
                                    + (entry.modelData.checked
                                        ? "  " + Root.Icons.check : "")
                                color: entry.fgColor
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Root.Theme.fontSize
                                font.bold: entry.modelData.checked
                            }
                        }
                        MouseArea {
                            id: entryArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.activate(entry.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
