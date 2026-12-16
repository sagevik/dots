import QtQuick
import Quickshell
import "../services" as S
import ".." as Root
// Mango layout: "[symbol]" with the layout_symbol from the
// monitors stream (e.g. [S], [T]). Hover: full layout name.
// Click: keymode LAYOUT + selector menu; selection sets the layout
// and restores keymode default. Any dismissal restores keymode.
BarText {
    id: root
    required property string screenName
    readonly property string sym: S.Mango.st(screenName).layout

    text: "[" + sym + "]"
    visible: sym !== ""

    property bool menuOpen: false
    onMenuOpenChanged: {
        if (menuOpen) {
            Quickshell.execDetached(
                ["mmsg", "dispatch", "setkeymode,LAYOUT"]);
            closeTimer.restart();
        } else {
            // Runs on every close path (selection, timer, re-click),
            // so keymode can never stay latched in LAYOUT.
            Quickshell.execDetached(
                ["mmsg", "dispatch", "setkeymode,default"]);
            closeTimer.stop();
        }
    }

    // Dispatch names, exactly as mango wants them (lowercase, _).
    readonly property var layouts: [
        "tile", "scroller", "monocle", "grid", "deck",
        "center_tile", "vertical_tile", "right_tile",
        "vertical_scroller", "vertical_grid", "vertical_deck",
        "dwindle", "fair", "vertical_fair"
    ]

    // Symbol -> dispatch name. Machine identity, keep lowercase.
    readonly property var symNames: ({
        "T":  "tile",
        "S":  "scroller",
        "M":  "monocle",
        "G":  "grid",
        "K":  "deck",
        "CT": "center_tile",
        "VT": "vertical_tile",
        "RT": "right_tile",
        "VS": "vertical_scroller",
        "VG": "vertical_grid",
        "VK": "vertical_deck",
        "DW": "dwindle",
        "F":  "fair",
        "VF": "vertical_fair"
    })

    function fullName(s) {
        return symNames[s] ?? s;
    }

    // Display formatting only: "center_tile" -> "Center Tile".
    function pretty(name) {
        return name.split("_")
            .map(w => w.charAt(0).toUpperCase() + w.slice(1))
            .join(" ");
    }

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            root.menuOpen = !root.menuOpen;
    }

    ToolTipText {
        visible: root.hovered && !root.menuOpen
        text: root.pretty(root.fullName(root.sym))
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

        Timer {
            id: closeTimer
            interval: 1000
            onTriggered: root.menuOpen = false
        }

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
                    model: root.layouts
                    delegate: Item {
                        id: entry
                        required property string modelData
                        readonly property bool active:
                            root.fullName(root.sym) === modelData
                        width: Math.max(col.implicitWidth,
                                        entryText.implicitWidth + 24)
                        height: entryText.implicitHeight + 12
                        Text {
                            id: entryText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: root.pretty(entry.modelData)
                                + (entry.active ? "  " + Root.Icons.check : "")
                            color: entryArea.containsMouse
                                ? Root.Theme.focused : Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: Root.Theme.fontSize
                            font.bold: entry.active
                        }
                        MouseArea {
                            id: entryArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                Quickshell.execDetached(
                                    ["mmsg", "dispatch",
                                     "setlayout," + entry.modelData]);
                                root.menuOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
