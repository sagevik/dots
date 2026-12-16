import QtQuick
import Quickshell
import ".." as Root
import "../services" as S

// Updates: icon when updates are pending or a reboot is needed after a
// kernel update (red). Tooltip: repo/AUR counts, last update, reboot hint.
//   left click:   arch-setup-update in foot (snap-pac snapshots every run)
//   right click:  snapshot list (arch-setup-snapshots)
//   middle click: re-check now
BarText {
    id: root

    visible: S.Updates.count > 0 || S.Updates.reboot
    leftPadding: Root.Theme.leftPadding + icon.width
    text: ""
    baseColor: S.Updates.reboot ? Root.Theme.red : Root.Theme.fgd

    BarIcon {
        id: icon
        source: Root.Icons.svg.updates
        factor: Root.Icons.svgSize.updates
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    ToolTipText {
        visible: root.hovered
        anchorItem: root
        text: {
            const u = S.Updates;
            const lines = [];
            if (u.count > 0)
                lines.push(u.repo + " repo" + (u.aur > 0 ? " + " + u.aur + " AUR" : "") + " updates");
            if (u.reboot)
                lines.push("Kernel updated: reboot needed");
            lines.push("Last update: " + (u.lastUpdate !== "" ? u.lastUpdate : "unknown"));
            return lines.join("\n");
        }
    }

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            Quickshell.execDetached([
                "foot", "--app-id=archupdate", "--title=System update",
                "sh", "-c", "command -v arch-setup-update >/dev/null && exec arch-setup-update || exec archupdate"
            ]);
        else if (mouse.button === Qt.RightButton)
            Quickshell.execDetached([
                "foot", "--app-id=archupdate", "--title=Snapshots",
                "sh", "-c", "arch-setup-snapshots; printf '\\nPress Enter to close. '; read -r _"
            ]);
        else if (mouse.button === Qt.MiddleButton)
            S.Updates.refresh();
    }
}
