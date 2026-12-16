import QtQuick
import Quickshell
import ".." as Root
import "../services" as S

// CPU: icon + "{usage}%", 10s interval, click opens btop in foot.
// The SVG icon sits in the left padding of the BarText, so hover,
// clicks and spacing work as for the other modules; it is tinted
// with root.color and follows hover like the text.
BarText {
    id: root

    leftPadding: Root.Theme.leftPadding + icon.width + Root.Theme.iconGap
    text: S.CpuStat.usage + "%"

    BarIcon {
        id: icon
        source: Root.Icons.svg.cpu
        factor: Root.Icons.svgSize.cpu
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            Quickshell.execDetached([
                "foot", "--app-id=systemutilization", "--title=btop", "-e", "btop"
            ]);
    }
}
