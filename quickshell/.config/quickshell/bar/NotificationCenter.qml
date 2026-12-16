import Quickshell
import Quickshell.Wayland
import QtQuick
import "modules" as M
import "services" as Services

// Notification center: title + DND / Clear All / close buttons,
// notification list, empty text. Esc closes. Clear All closes the
// center after clearCloseDelay (cancelled if it is closed earlier).
// Toggle: qs -c bar ipc call notifs toggleCenter
PanelWindow {
    id: win

    anchors {
        top: true
        right: true
    }
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Top       // below the overlay popups
    WlrLayershell.keyboardFocus: visible
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    visible: Services.Notifs.centerOpen
    implicitWidth: Theme.centerWidth
    implicitHeight: Theme.centerHeight

    readonly property int clearCloseDelay: 2000   // ms

    Timer {
        id: clearCloseTimer
        interval: win.clearCloseDelay
        onTriggered: Services.Notifs.centerOpen = false
    }

    // Closed by any other path (X, Esc, IPC, bar menu) before the timer
    // fires: drop it, so a quick reopen isn't closed by a stale timer.
    onVisibleChanged: if (!visible) clearCloseTimer.stop()

    // Ticks only while open; drives relative timestamps.
    SystemClock {
        id: clock
        enabled: win.visible
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        border.width: 1
        border.color: Theme.border
        focus: true

        Keys.onEscapePressed: Services.Notifs.centerOpen = false

        // header: title | clear all | dnd
        Rectangle {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 40
            color: Theme.bg

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "Notifications"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.bold: true
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                // DND toggle
                Rectangle {
                    width: dndText.implicitWidth + 20
                    height: dndText.implicitHeight + 10
                    // DND on: focus-orange fill, black label.
                    color: Services.Notifs.dnd ? Theme.focused
                         : dndMa.containsMouse ? Theme.btnHover
                         : Theme.btnBg

                    Text {
                        id: dndText
                        anchors.centerIn: parent
                        text: "DND"
                        color: Services.Notifs.dnd ? Theme.bg : Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: Services.Notifs.dnd
                    }
                    MouseArea {
                        id: dndMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Services.Notifs.toggleDnd()
                    }
                }

                Rectangle {
                    width: clearText.implicitWidth + 20
                    height: clearText.implicitHeight + 10
                    color: clearMa.containsMouse ? Theme.btnHover : Theme.btnBg

                    Text {
                        id: clearText
                        anchors.centerIn: parent
                        text: "Clear All"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                    }
                    MouseArea {
                        id: clearMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            Services.Notifs.clearAll();
                            clearCloseTimer.restart();
                        }
                    }
                }

                // Close center. Square, same height as the buttons.
                Rectangle {
                    width: height
                    height: clearText.implicitHeight + 10
                    color: closeMa.containsMouse ? Theme.btnHover : Theme.btnBg

                    Text {
                        anchors.centerIn: parent
                        text: Icons.close
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 4
                        font.bold: true
                    }
                    MouseArea {
                        id: closeMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Services.Notifs.centerOpen = false
                    }
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.border
            }
        }

        // notification list
        ListView {
            id: list
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            clip: true
            spacing: 6
            model: Services.Notifs.history

            delegate: Item {
                id: row
                required property var modelData
                width: list.width
                implicitHeight: centerCard.implicitHeight

                M.NotificationCard {
                    id: centerCard
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(list.width, Theme.centerWidth - 32)
                    wrapper: row.modelData
                    inCenter: true
                    now: clock.date
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: Services.Notifs.history.length === 0
            text: "No Notifications"
            color: Theme.timeFg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.italic: true
        }
    }
}
