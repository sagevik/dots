import QtQuick
import Quickshell
import "../services" as S
import ".." as Root
// Power profile: SVG icon per profile, click opens selector menu.
// Icon-only BarText (icon in the left padding); an unknown profile
// has no icon and is shown by name instead.
BarText {
    id: root

    readonly property url iconSource:
        Root.Icons.powerProfile(S.PowerProfiles.profile)
    readonly property bool hasIcon: iconSource.toString() !== ""

    visible: S.PowerProfiles.profile !== ""
    leftPadding: Root.Theme.leftPadding + (hasIcon ? icon.width : 0)
    text: hasIcon ? "" : S.PowerProfiles.profile

    BarIcon {
        id: icon
        visible: root.hasIcon
        source: root.iconSource
        factor: Root.Icons.svgSize.powerProfile
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    property bool menuOpen: false

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            root.menuOpen = !root.menuOpen;
    }

    ToolTipText {
        visible: root.hovered && !root.menuOpen
        text: S.PowerProfiles.profile
        anchorItem: root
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

        // Grace period so crossing the bar->menu gap doesn't dismiss.
        Timer {
            id: closeTimer
            interval: 400
            onTriggered: root.menuOpen = false
        }

        Item {
            anchors.fill: parent

            // Composes with the entry MouseAreas instead of fighting
            // them for hover - tracks the pointer over the whole menu.
            HoverHandler {
                onHoveredChanged: hovered
                    ? closeTimer.stop()
                    : closeTimer.restart()
            }

            Column {
                id: col
                Repeater {
                    model: S.PowerProfiles.order
                    delegate: Item {
                        id: entry
                        required property string modelData
                        readonly property bool active:
                            modelData === S.PowerProfiles.profile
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
                            BarIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                source: Root.Icons.powerProfile(entry.modelData)
                                factor: Root.Icons.svgSize.powerProfile
                                color: entry.fgColor
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData
                                    + (entry.active ? "  " + Root.Icons.check : "")
                                color: entry.fgColor
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Root.Theme.fontSize
                                font.bold: entry.active
                            }
                        }
                        MouseArea {
                            id: entryArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                S.PowerProfiles.set(entry.modelData);
                                root.menuOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
