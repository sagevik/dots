import Quickshell
import QtQuick
import "modules" as M

// Module layout:
// left:   keymode | tags | [layout] | title
// center: clock
// right:  mpris | pacman | bt | out | in | cpu | battery |
//         powerprofile | notifications | tray | powermenu
// Spacing: every module pads itself from Theme.left/rightPadding,
// no separator items.
PanelWindow {
    id: bar

    readonly property string screenName: screen ? screen.name : ""

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.bg

    Row {
        id: left
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: 0

        // M.MainMenuWidget {}
        M.Keymode { height: parent.height }
        M.Tags { screenName: bar.screenName; height: parent.height }
        M.LayoutBox { screenName: bar.screenName; height: parent.height }
        M.WindowTitle { screenName: bar.screenName; height: parent.height }
    }

    M.ClockWidget {
        id: clock
        anchors.centerIn: parent
        height: parent.height
    }

    Loader {
        id: reminderLoader
        active: Reminder.active
        visible: active
        anchors.right: clock.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        sourceComponent: M.ReminderWidget {}
    }

    Row {
        id: right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: 0

        M.MprisWidget { height: parent.height }
        M.Pacman { height: parent.height }
        M.HeadphoneWidget { height: parent.height }
        M.AudioNode { nodeType: "sink"; height: parent.height }
        M.AudioNode { nodeType: "source"; height: parent.height }
        M.Cpu { height: parent.height }
        // M.DiskWidget { height: parent.height }
        M.BatteryWidget { height: parent.height }
        M.PowerProfileWidget { height: parent.height }
        M.NotificationWidget { height: parent.height }
        M.Tray { height: parent.height }
        M.PowerMenuWidget { height: parent.height }
    }
}
