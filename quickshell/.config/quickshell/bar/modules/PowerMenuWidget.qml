import QtQuick
import Quickshell
import ".." as Root
// import "root:/" as Root

// Power menu: click icon -> dropdown with Lock / Logout / Reboot / Shutdown / Suspend.
// Same mechanics as LayoutBox/PowerProfiles menus: PopupWindow below widget,
// closeTimer armed on open, cancelled while hovered, orange hover on black.
Item {
    id: root

    property bool menuOpen: false

    // label, SVG icon + size factor, command (same as scripts/powermenu.sh).
    // Lock goes through logind: hypridle's lock_cmd starts hyprlock (once).
    // Suspend: hypridle's before_sleep_cmd locks before the system sleeps.
    // Logout ends the logind session, back to the tty1 login prompt.
    readonly property var actions: [
        {
            label: "Lock",
            icon: Root.Icons.svg.lock,
            iconFactor: Root.Icons.svgSize.lock,
            exec: ["loginctl", "lock-session"]
        },
        {
            label: "Logout",
            icon: Root.Icons.svg.logout,
            iconFactor: Root.Icons.svgSize.logout,
            exec: ["sh", "-c", "loginctl terminate-session \"${XDG_SESSION_ID:-self}\""]
        },
        {
            label: "Reboot",
            icon: Root.Icons.svg.reboot,
            iconFactor: Root.Icons.svgSize.reboot,
            exec: ["systemctl", "reboot"]
        },
        {
            label: "Shutdown",
            icon: Root.Icons.svg.power,
            iconFactor: Root.Icons.svgSize.power,
            exec: ["systemctl", "poweroff"]
        },
        {
            label: "Suspend",
            icon: Root.Icons.svg.suspend,
            iconFactor: Root.Icons.svgSize.suspend,
            exec: ["systemctl", "suspend"]
        }
    ]

    implicitWidth: buttonIcon.width
        + Root.Theme.leftPadding + Root.Theme.rightPadding
    implicitHeight: Root.Theme.barHeight

    BarIcon {
        id: buttonIcon
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Root.Theme.leftPadding
        source: Root.Icons.svg.power
        factor: Root.Icons.svgSize.power
        color: buttonArea.containsMouse || root.menuOpen
            ? Root.Theme.focused : Root.Theme.fg
    }

    MouseArea {
        id: buttonArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.menuOpen = !root.menuOpen
    }

    Timer {
        id: closeTimer
        interval: 1500
        onTriggered: root.menuOpen = false
    }

    onMenuOpenChanged: menuOpen ? closeTimer.restart() : closeTimer.stop()

    PopupWindow {
        visible: root.menuOpen
        anchor.item: root
        anchor.rect.y: root.height + Root.Theme.widgetDropdownOffset
        // Right-align under the widget so the menu doesn't run off the
        // screen edge (this sits at the far right of the bar). If placement
        // misbehaves, delete these two lines to get the default left-align
        // the other menus use.
        anchor.edges: Edges.Top | Edges.Right
        anchor.gravity: Edges.Bottom | Edges.Left

        implicitWidth: col.implicitWidth
        implicitHeight: col.implicitHeight
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: "black"

            HoverHandler {
                onHoveredChanged: hovered
                    ? closeTimer.stop()
                    : closeTimer.restart()
            }

            Column {
                id: col
                Repeater {
                    model: root.actions
                    delegate: Item {
                        id: entry
                        required property var modelData
                        readonly property color fgColor:
                            entryArea.containsMouse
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
                            // Fixed-width slot: icons with different size
                            // factors stay centered and labels line up.
                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Root.Theme.iconSize
                                height: Root.Theme.iconSize
                                BarIcon {
                                    anchors.centerIn: parent
                                    source: entry.modelData.icon
                                    factor: entry.modelData.iconFactor
                                    color: entry.fgColor
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.label
                                color: entry.fgColor
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Root.Theme.fontSize
                            }
                        }
                        MouseArea {
                            id: entryArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.menuOpen = false;
                                Quickshell.execDetached(entry.modelData.exec);
                            }
                        }
                    }
                }
            }
        }
    }
}
