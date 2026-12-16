import QtQuick
import Quickshell
import ".." as Root
// Clock: HH:MM, right-click toggles "yyyy-MM-dd HH:mm", hover shows a
// month calendar, scroll on the popup or the clock changes month, today
// in Theme.focused. Left-click opens the reminder prompt (the only bar
// entry point while no reminders exist, since ReminderWidget is hidden
// then).
// No modifier+click bindings: a layer surface without keyboard focus
// never receives wl_keyboard.modifiers, so mouse.modifiers is always 0.
BarText {
    id: root
    property bool alt: false
    readonly property var clockDate: clock.date
    text: Qt.formatDateTime(clockDate, alt ? "yyyy-MM-dd HH:mm" : "HH:mm")
    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton) {
            calOpen = false;
            Root.Reminder.promptOpen = true;
        } else if (mouse.button === Qt.RightButton) {
            alt = !alt;
        }
    }
    onScrolled: delta => {
        if (calOpen)
            shiftMonth(delta);
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    // ----- calendar popup -----
    // The popup is a separate surface below a gap, so the pointer is
    // briefly over neither the clock nor the popup while moving between
    // them. calOpen is latched and only cleared by hideTimer, which is
    // cancelled when the pointer reaches either one.
    property date shownMonth: new Date()
    property bool calOpen: false
    onHoveredChanged: {
        if (hovered) {
            hideTimer.stop();
            calOpen = true;
        } else if (!popupHover.containsMouse) {
            hideTimer.restart();
        }
    }
    onCalOpenChanged: {
        scrollAcc = 0;
        if (calOpen)
            shownMonth = new Date();
        else
            hideTimer.stop();
    }
    Timer {
        id: hideTimer
        interval: 300
        onTriggered: root.calOpen = false
    }
    // One month per 120 units (one wheel notch); touchpads send many
    // small deltas and would otherwise skip a month per event.
    property int scrollAcc: 0
    function shiftMonth(delta) {
        if (delta === 0)
            return;
        if ((delta < 0) !== (scrollAcc < 0))
            scrollAcc = 0;               // direction reversed
        scrollAcc += delta;
        const steps = Math.trunc(scrollAcc / 120);
        if (steps === 0)
            return;
        scrollAcc -= steps * 120;
        const m = new Date(shownMonth);
        m.setDate(1);
        m.setMonth(m.getMonth() - steps); // scroll down -> later month
        shownMonth = m;
    }
    PopupWindow {
        id: popup
        anchor.item: root
        anchor.rect.x: (root.width - popup.implicitWidth) / 2
        anchor.rect.y: root.height + Root.Theme.widgetDropdownOffset
        implicitWidth: cal.implicitWidth + 20
        implicitHeight: cal.implicitHeight + 16
        visible: root.calOpen
        color: Root.Theme.bg
        MouseArea {
            id: popupHover
            anchors.fill: parent
            hoverEnabled: true
            onContainsMouseChanged: {
                if (containsMouse)
                    hideTimer.stop();
                else if (!root.hovered)
                    hideTimer.restart();
            }
            onWheel: wheel => root.shiftMonth(wheel.angleDelta.y)
        }
        Column {
            id: cal
            anchors.centerIn: parent
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.shownMonth, "MMMM yyyy")
                color: Root.Theme.fg
                font.family: Root.Theme.fontFamily
                font.pixelSize: Root.Theme.fontSize
                font.bold: true
            }
            Grid {
                columns: 7
                columnSpacing: 6
                rowSpacing: 2
                Repeater {
                    model: root.calendarCells()
                    Text {
                        required property var modelData
                        text: modelData.label
                        horizontalAlignment: Text.AlignRight
                        width: 20
                        color: modelData.today ? Root.Theme.focused
                             : modelData.header ? Root.Theme.fgd
                             : modelData.pad ? Root.Theme.hid
                             : Root.Theme.fg
                        font.family: Root.Theme.fontFamily
                        font.pixelSize: Root.Theme.fontSize
                        font.bold: modelData.today || modelData.header
                    }
                }
            }
        }
    }
    function calendarCells() {
        const cells = [];
        for (const d of ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"])
            cells.push({ label: d, header: true, today: false, pad: false });
        const y = shownMonth.getFullYear();
        const m = shownMonth.getMonth();
        const first = new Date(y, m, 1);
        const days = new Date(y, m + 1, 0).getDate();
        const lead = (first.getDay() + 6) % 7; // Monday-first
        const now = new Date();
        const isThisMonth = now.getFullYear() === y && now.getMonth() === m;
        for (let i = 0; i < lead; i++)
            cells.push({ label: "", header: false, today: false, pad: true });
        for (let d = 1; d <= days; d++)
            cells.push({
                label: String(d),
                header: false,
                today: isThisMonth && now.getDate() === d,
                pad: false
            });
        return cells;
    }
}
