import Quickshell
import Quickshell.Wayland
import QtQuick
import "modules" as M
import "services" as Services

// Floating notification popups: top-right, overlay layer. exclusiveZone 0 -> positioned below
// the bar's reserved zone without reserving space itself. Slides
// below the OSD when both are visible.
PanelWindow {
    id: win

    anchors {
        top: true
        right: true
    }
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    visible: Services.Notifs.popups.length > 0
    implicitWidth: Theme.notifWidth + 12
    implicitHeight: Math.max(1, col.implicitHeight + 12)
    margins.top: Services.Osd.shown ? Theme.osdHeight + 8 : 0

    Column {
        id: col
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 6
        spacing: 6

        Repeater {
            model: Services.Notifs.popups

            M.NotificationCard {
                id: popupCard
                required property var modelData
                wrapper: modelData

                // Hover pauses expiry; critical (interval 0) never expires.
                readonly property int timeoutMs:
                    Services.Notifs.popupTimeout(modelData.n)

                MouseArea {
                    id: hoverProbe
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                }

                Timer {
                    interval: popupCard.timeoutMs > 0 ? popupCard.timeoutMs : 1
                    running: popupCard.timeoutMs > 0
                             && !hoverProbe.containsMouse
                    onTriggered:
                        Services.Notifs.hidePopup(popupCard.modelData.key)
                }
            }
        }
    }
}
