import Quickshell
import Quickshell.Wayland
import QtQuick
import "services" as Services

// Volume / mic / brightness OSD (+ text mode: label / detail line).
// One seamless track/fill bar, 100ms width animation. Top-right,
// below the bar.
PanelWindow {
    id: win

    anchors {
        top: true
        right: true
    }
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    visible: Services.Osd.shown
    implicitWidth: Theme.osdWidth + 12
    implicitHeight: Theme.osdHeight + 12

    Rectangle {
        anchors.fill: parent
        anchors.margins: 6
        color: Theme.bg
        border.width: 1
        border.color: Theme.focused

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            Text {
                text: Services.Osd.mode === "text" || Services.Osd.muted
                    ? Services.Osd.label
                    : Services.Osd.label + "  " + Services.Osd.pct + "%"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.notifSummarySize
                font.bold: true
            }

            // muted -> red "muted" text where the bar would be
            Text {
                visible: Services.Osd.mode === "text"
                text: Services.Osd.detail
                color: Services.Osd.detailColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.notifBodySize
                font.bold: true
            }

            Text {
                visible: Services.Osd.mode === "level" && Services.Osd.muted
                text: "muted"
                color: Theme.muteRed
                font.family: Theme.fontFamily
                font.pixelSize: Theme.notifBodySize
            }

            Rectangle {
                id: track
                visible: Services.Osd.mode === "level" && !Services.Osd.muted
                width: parent.width
                height: 6
                color: Theme.barEmpty

                Rectangle {
                    height: parent.height
                    width: parent.width * Services.Osd.pct / 100
                    color: Theme.focused

                    Behavior on width {
                        NumberAnimation {
                            duration: 100
                            easing.type: Easing.OutQuad
                        }
                    }
                }
            }
        }
    }
}
