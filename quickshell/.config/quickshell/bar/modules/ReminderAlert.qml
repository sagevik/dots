import QtQuick
import Quickshell
import Quickshell.Wayland
import ".." as Root

PanelWindow {
    id: win

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "qs-reminder-alert"

    readonly property int fs: Root.Theme.reminderFontSize
    readonly property color borderIdle: Qt.rgba(Root.Theme.fg.r, Root.Theme.fg.g,
                                                Root.Theme.fg.b, 0.35)

    // The item this card is showing. Reassigns to the next one on dismiss.
    // Main alarms take priority; a heads-up shows when none is firing.
    readonly property var item: Root.Reminder.alertItem
    readonly property bool isPre: Root.Reminder.alertIsPre
    readonly property int pending: Root.Reminder.alertCount

    // Heads-up snoozes must land before the deadline, so offer only those.
    readonly property var steps: {
        if (!isPre || !item) return Root.Reminder.snoozeSteps;
        const left = item.deadline - Root.Reminder.now;
        return Root.Reminder.snoozeSteps.filter(m => m * 60000 < left);
    }

    // Heads-up: acknowledge only, the main reminder still fires on time.
    function dismiss() {
        if (!item) return;
        if (isPre) Root.Reminder.dismissPre(item.id);
        else Root.Reminder.remove(item.id);
    }

    function snooze(minutes) {
        if (!item) return;
        if (isPre) Root.Reminder.snoozePre(item.id, minutes * 60000);
        else Root.Reminder.extend(item.id, minutes * 60000);
    }

    Rectangle {
        anchors.fill: parent
        color: "#88000000"
        MouseArea { anchors.fill: parent }   // modal: no click-through dismissal
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.dismiss()
        Keys.onReturnPressed: win.dismiss()
        Keys.onPressed: (e) => {
            // 1..N select snooze chips
            const idx = e.key - Qt.Key_1;
            if (idx >= 0 && idx < win.steps.length) {
                win.snooze(win.steps[idx]);
                e.accepted = true;
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.round(win.fs * 28)
            implicitHeight: col.implicitHeight + 2 * col.pad
            clip: true   // hard guard: nothing draws outside the card
            radius: 0
            color: Root.Theme.bg
            border.width: 2
            border.color: win.isPre ? Root.Theme.fg : Root.Theme.focused

            Column {
                id: col
                property int pad: Math.round(win.fs * 1.4)
                anchors { left: parent.left; right: parent.right; top: parent.top
                          margins: pad }
                spacing: Math.round(win.fs * 0.9)

                Row {
                    spacing: Math.round(win.fs * 0.6)
                    BarIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        source: Root.Icons.svg.alarm
                        color: win.isPre ? Root.Theme.fg : Root.Theme.focused
                        size: Math.round(win.fs * 1.6)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.isPre ? "heads-up" : "time's up"
                        color: Root.Theme.fg
                        font.family: Root.Theme.fontFamily
                        font.pixelSize: Math.round(win.fs * 1.3)
                        font.bold: true
                    }
                }

                Text {
                    width: parent.width
                    visible: win.item && win.item.label !== ""
                    text: win.item ? win.item.label : ""
                    color: Root.Theme.fg
                    // Wrap: word boundaries first, mid-word if a single
                    // word is wider than the card. Capped so a huge label
                    // can't push the card off-screen.
                    wrapMode: Text.Wrap
                    maximumLineCount: 6
                    elide: Text.ElideRight
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: win.fs
                }

                // Fired while the shell was down (reboot / restart).
                Text {
                    width: parent.width
                    visible: !win.isPre && win.item !== null && win.item.missed === true
                    text: win.item ? "missed - was due " + Root.Reminder.fmtDue(win.item.deadline) : ""
                    color: Root.Theme.red
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: win.fs
                }

                Text {
                    width: parent.width
                    visible: win.isPre && win.item !== null
                    text: win.item
                          ? "at " + Root.Reminder.fmtClock(win.item.deadline) + "  (in "
                            + Root.Reminder.fmtRemaining(win.item.deadline - Root.Reminder.now) + ")"
                          : ""
                    color: Root.Theme.focused
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: win.fs
                }

                Text {
                    width: parent.width
                    visible: win.pending > 1
                    text: win.pending + " alerts pending"
                    color: Root.Theme.focused
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Math.round(win.fs * 0.85)
                }

                Flow {
                    width: parent.width
                    spacing: Math.round(win.fs * 0.5)
                    visible: win.steps.length > 0
                    Repeater {
                        model: win.steps
                        Rectangle {
                            required property int modelData
                            width: t.implicitWidth + win.fs * 1.2
                            height: Math.round(win.fs * 1.9)
                            radius: 0
                            color: ma.containsMouse ? Root.Theme.focused : "transparent"
                            border.width: 1
                            border.color: win.borderIdle
                            Text {
                                id: t
                                anchors.centerIn: parent
                                text: "+" + (parent.modelData >= 60
                                             ? (parent.modelData / 60) + "h"
                                             : parent.modelData + "m")
                                color: ma.containsMouse ? Root.Theme.bg : Root.Theme.fg
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Math.round(win.fs * 0.9)
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: win.snooze(parent.modelData)
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: Math.round(win.fs * 2.0)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (win.steps.length > 0 ? "1-" + win.steps.length + " snooze   " : "")
                              + "esc " + (win.isPre ? "ok" : "dismiss")
                        color: win.borderIdle
                        font.family: Root.Theme.fontFamily
                        font.pixelSize: Math.round(win.fs * 0.8)
                    }
                    Row {
                        anchors.right: parent.right
                        spacing: Math.round(win.fs * 0.5)
                        Rectangle {
                            visible: win.isPre
                            width: x2.implicitWidth + win.fs * 1.4
                            height: Math.round(win.fs * 2.0)
                            radius: 0
                            color: xma.containsMouse ? Root.Theme.red : "transparent"
                            border.width: 1
                            border.color: win.borderIdle
                            Text {
                                id: x2
                                anchors.centerIn: parent
                                text: "cancel reminder"
                                color: xma.containsMouse ? Root.Theme.bg : Root.Theme.fg
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Math.round(win.fs * 0.9)
                            }
                            MouseArea {
                                id: xma
                                anchors.fill: parent
                                hoverEnabled: true
                                // Drops heads-up AND main reminder (event called off).
                                onClicked: if (win.item) Root.Reminder.remove(win.item.id)
                            }
                        }
                        Rectangle {
                            visible: !win.isPre
                            width: c.implicitWidth + win.fs * 1.4
                            height: Math.round(win.fs * 2.0)
                            radius: 0
                            color: cma.containsMouse ? Root.Theme.focused : "transparent"
                            border.width: 1
                            border.color: win.borderIdle
                            Text {
                                id: c
                                anchors.centerIn: parent
                                text: "custom"
                                color: cma.containsMouse ? Root.Theme.bg : Root.Theme.fg
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Math.round(win.fs * 0.9)
                            }
                            MouseArea {
                                id: cma
                                anchors.fill: parent
                                hoverEnabled: true
                                // Dismiss this one, then open the prompt to schedule anew.
                                onClicked: {
                                    win.dismiss();
                                    Root.Reminder.promptOpen = true;
                                }
                            }
                        }
                        Rectangle {
                            width: d.implicitWidth + win.fs * 1.4
                            height: Math.round(win.fs * 2.0)
                            radius: 0
                            color: dma.containsMouse ? Root.Theme.focused : "transparent"
                            border.width: 1
                            border.color: Root.Theme.focused
                            Text {
                                id: d
                                anchors.centerIn: parent
                                text: win.isPre ? "ok" : "dismiss"
                                color: dma.containsMouse ? Root.Theme.bg : Root.Theme.focused
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Math.round(win.fs * 0.9)
                            }
                            MouseArea {
                                id: dma
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: win.dismiss()
                            }
                        }
                    }
                }
            }
        }
    }
}
