import QtQuick
import Quickshell
import ".." as Root

Item {
    id: root

    implicitWidth: icon.width + Root.Theme.leftPadding + Root.Theme.rightPadding
    implicitHeight: Root.Theme.barHeight

    readonly property bool hot: hover.hovered || Root.Reminder.anyAlert

    property bool blinkOn: true
    opacity: Root.Reminder.anyFiring && !blinkOn ? 0.35 : 1.0
    Behavior on opacity { NumberAnimation { duration: 120 } }

    Timer {
        interval: 500
        repeat: true
        running: Root.Reminder.anyFiring
        onTriggered: root.blinkOn = !root.blinkOn
        onRunningChanged: if (!running) root.blinkOn = true
    }

    BarIcon {
        id: icon
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Root.Theme.leftPadding
        source: Root.Icons.svg.alarm
        factor: Root.Icons.svgSize.alarm
        color: root.hot ? Root.Theme.focused : Root.Theme.fg
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: (e) => {
            if (e.button === Qt.LeftButton)
                Root.Reminder.promptOpen = true;
            else if (e.button === Qt.MiddleButton && Root.Reminder.nextItem)
                Root.Reminder.extend(Root.Reminder.nextItem.id, 5 * 60000);
            else if (e.button === Qt.RightButton && Root.Reminder.nextItem)
                Root.Reminder.remove(Root.Reminder.nextItem.id);
        }
    }

    Timer {
        id: tipDelay
        interval: 300
        onTriggered: tip.visible = true
    }

    Connections {
        target: hover
        function onHoveredChanged() {
            if (hover.hovered) tipDelay.restart();
            else { tipDelay.stop(); tip.visible = false; }
        }
    }

    PopupWindow {
        id: tip
        visible: false
        color: "transparent"

        anchor.item: root
        anchor.rect.x: Math.round((root.width - tip.width) / 2)
        anchor.rect.y: Root.Theme.barHeight + Root.Theme.widgetDropdownOffset

        implicitWidth: card.implicitWidth
        implicitHeight: card.implicitHeight

        Rectangle {
            id: card
            implicitWidth: label.implicitWidth + Math.round(Root.Theme.fontSize * 1.4)
            implicitHeight: label.implicitHeight + Math.round(Root.Theme.fontSize * 0.9)
            radius: Math.round(Root.Theme.fontSize * 0.35)
            color: Root.Theme.bg
            border.width: 1
            border.color: Root.Theme.bg

            Text {
                id: label
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignLeft
                font.family: Root.Theme.fontFamily
                font.pixelSize: Root.Theme.fontSize
                color: Root.Theme.fg
                text: Root.Reminder.count === 0
                      ? "no reminders"
                      : Root.Reminder.sorted.map(Root.Reminder.describe).join("\n")
            }
        }
    }
}
