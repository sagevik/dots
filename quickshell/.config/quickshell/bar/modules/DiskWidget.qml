import QtQuick
import ".." as Root
import "../services" as Services

BarText {
    id: root

    property bool showUsed: false
    readonly property string label: showUsed ? "Used" : "Free"
    readonly property real bytes: showUsed ? Services.Disk.used : Services.Disk.free
    readonly property real pct:   showUsed ? Services.Disk.usedPercent : Services.Disk.freePercent

    leftPadding: Root.Theme.leftPadding + icon.width + Root.Theme.iconGap
    text: Services.Disk.ready ? Services.Disk.humanize(bytes) : "--"

    baseColor: Root.Theme.fg
    hoverable: true

    BarIcon {
        id: icon
        source: Root.Icons.svg.disk
        factor: Root.Icons.svgSize.disk
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: false
        acceptedButtons: Qt.LeftButton
        onClicked: {
            root.showUsed = !root.showUsed;
            Services.Disk.refresh();
        }
    }

    ToolTipText {
        visible: root.hovered && Services.Disk.ready
        anchorItem: root
        anchor.rect.y: Root.Theme.barHeight + Root.Theme.widgetDropdownOffset
        text: `${Services.Disk.mountPoint}  ${root.label}: `
            + `${Services.Disk.humanize(root.bytes)} | `
            + `${Services.Disk.humanize(Services.Disk.total)} `
            + `(${root.pct.toFixed(0)}%)`
    }
}
