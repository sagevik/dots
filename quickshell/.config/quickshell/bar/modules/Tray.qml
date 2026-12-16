import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".." as Root
// System tray (SNI). Icon size/spacing and the gaps to the neighboring
// modules from Theme.tray*. Hidden when there are no tray items.
// Menu handling: items whose whole UI is a menu (onlyMenu, e.g.
// nm-applet) open the menu on left click; others activate on left,
// menu on right, secondaryActivate on middle. modelData.display()
// lets Quickshell position and open the DBusMenu itself, which is
// more reliable than a hand-anchored QsMenuAnchor.
//
// leftClickOverrides remaps left-click for tray items whose activate()
// is a no-op but which expose a useful primary action inside the
// DBusMenu:
//   blueman-applet -> "Devices"          == blueman-manager
//   nm-applet      -> "Edit Connections" == nm-connection-editor
// Matched case-insensitively against the item's id + title. Right- and
// middle-click behaviour is unchanged for every item.
Row {
    id: root
    spacing: Root.Theme.traySpacing
    // Total gap = neighbor's padding + ours, so ours = gap - neighbor's
    // (may be negative: the icons then sit in the neighbor's padding).
    leftPadding: Root.Theme.trayGapLeft - Root.Theme.rightPadding
    rightPadding: Root.Theme.trayGapRight - Root.Theme.leftPadding
    // An empty tray would otherwise leave a (possibly negative) gap.
    visible: trayItems.count > 0

    readonly property var leftClickOverrides: [
        {
            matches: ["blueman"],
            command: ["blueman-manager"]
        },
        {
            matches: ["nm-applet", "networkmanager"],
            command: ["nm-connection-editor"]
        }
    ]

    function commandFor(item) {
        const key = ((item.id || "") + " " + (item.title || "")).toLowerCase();
        for (let i = 0; i < root.leftClickOverrides.length; i++) {
            const o = root.leftClickOverrides[i];
            for (let j = 0; j < o.matches.length; j++) {
                if (key.includes(o.matches[j]))
                    return o.command;
            }
        }
        return null;
    }

    Repeater {
        id: trayItems
        model: SystemTray.items
        Item {
            id: trayItem
            required property var modelData
            width: Root.Theme.trayIconSize
            height: root.height
            IconImage {
                anchors.centerIn: parent
                implicitSize: Root.Theme.trayIconSize
                source: trayItem.modelData.icon
            }
            function openMenu() {
                if (!trayItem.modelData.hasMenu)
                    return;
                const win = trayItem.QsWindow.window;
                if (!win)
                    return;
                // display() positions relative to the window, so map the
                // icon's bottom-centre into window coordinates.
                const p = trayItem.mapToItem(win.contentItem,
                                             trayItem.width / 2, trayItem.height);
                trayItem.modelData.display(win, p.x, p.y);
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: mouse => {
                    const item = trayItem.modelData;
                    if (mouse.button === Qt.LeftButton) {
                        const cmd = root.commandFor(item);
                        if (cmd) {
                            Quickshell.execDetached(cmd);
                            return;
                        }
                        // Items whose entire UI is a menu: activate() does
                        // nothing, so open the menu instead. Activation is
                        // only preferred when the item has no menu at all.
                        if (item.onlyMenu || item.hasMenu)
                            trayItem.openMenu();
                        else
                            item.activate();
                    } else if (mouse.button === Qt.RightButton) {
                        trayItem.openMenu();
                    } else if (mouse.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    }
                }
            }
        }
    }
}
