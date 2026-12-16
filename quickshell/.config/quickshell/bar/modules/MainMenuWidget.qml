import QtQuick
import Quickshell
import Quickshell.Widgets
import ".." as Root

// Main menu: click logo -> dropdown of launchers.
// Same mechanics as PowerMenuWidget/LayoutBox: PopupWindow below widget,
// closeTimer armed on open, cancelled while hovered, orange hover on black.
// Left-aligned under the widget since this sits at the far left of the bar.
Item {
    id: root

    property bool menuOpen: false

    readonly property int edgePadding: Root.Theme.leftPadding + 1

    // label + exec. exec is an argv array passed to execDetached.
    // For anything needing a shell (pipes, $VARS, ; chains) use the
    // ["sh", "-c", "..."] form as in the Terminal/Files entries below.
    readonly property var entries: [
        {
            label: "Terminal",
            exec: ["foot"]
        },
        {
            label: "Files",
            exec: ["sh", "-c", "foot -e yazi"]
        },
        {
            label: "Browser",
            exec: ["sh", "-c", "exec \"${BROWSER:-librewolf}\""]
        }
    ]

    // implicitWidth: buttonIcon.implicitWidth
    //     + root.edgePadding + Root.Theme.rightPadding
    implicitWidth: buttonIcon.implicitWidth
        + Root.Theme.leftPadding + Root.Theme.rightPadding
    implicitHeight: Root.Theme.barHeight

    Rectangle {
        anchors.fill: buttonIcon
        anchors.margins: -3
        radius: 2
        color: buttonArea.containsMouse || root.menuOpen
            ? Root.Theme.hid : "transparent"
    }

    IconImage {
        id: buttonIcon
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: root.edgePadding
        // anchors.leftMargin: Root.Theme.leftPadding

        implicitSize: Root.Theme.iconSize
        source: "root:/assets/icons/mango-logo.png"
        asynchronous: false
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
                    model: root.entries
                    delegate: Item {
                        id: entry
                        required property var modelData
                        width: Math.max(col.implicitWidth,
                                        entryText.implicitWidth + 24)
                        height: entryText.implicitHeight + 12
                        Text {
                            id: entryText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: entry.modelData.label
                            color: entryArea.containsMouse
                                ? Root.Theme.focused : Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: Root.Theme.fontSize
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
