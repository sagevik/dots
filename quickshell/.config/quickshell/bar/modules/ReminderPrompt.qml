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
    WlrLayershell.namespace: "qs-reminder-prompt"

    readonly property int fs: Root.Theme.reminderFontSize
    readonly property color borderIdle: Qt.rgba(Root.Theme.fg.r, Root.Theme.fg.g,
                                                Root.Theme.fg.b, 0.35)

    // Heads-up lead for reminders added from this prompt (ms, 0 = off).
    // Resets to the default every time the prompt opens.
    property int leadMs: Root.Reminder.defaultLeadMin * 60000

    // Up/Down in either field steps through leadSteps.
    function stepLead(dir) {
        const steps = Root.Reminder.leadSteps;
        let idx = steps.indexOf(Math.round(leadMs / 60000));
        if (idx < 0) idx = 0;
        idx = Math.max(0, Math.min(steps.length - 1, idx + dir));
        leadMs = steps[idx] * 60000;
    }

    function openLeadMenu() {
        const p = leadBtn.mapToItem(scope, 0, 0);
        leadMenu.x = Math.round(p.x + leadBtn.width - leadMenu.width);
        const below = p.y + leadBtn.height - 1;
        // Flip above the button if it would run off the bottom of the screen.
        leadMenu.y = Math.round(below + leadMenu.height > scope.height
                                ? p.y - leadMenu.height + 1 : below);
        leadMenu.visible = true;
    }

    function closeLeadMenu() {
        leadMenu.visible = false;
        specField.forceActiveFocus();
    }

    // Full-label tooltip for list rows whose label is elided.
    property int tipId: -1
    property Item tipAnchor: null

    function showRowTip(id, anchorItem) {
        tipId = id;
        tipAnchor = anchorItem;
        const p = anchorItem.mapToItem(scope, 0, anchorItem.height);
        rowTip.x = Math.round(p.x);
        rowTip.y = Math.round(p.y + win.fs * 0.3);
        tipDelay.restart();
    }

    function hideRowTip(id) {
        if (tipId !== id) return;
        tipDelay.stop();
        rowTip.shown = false;
        tipId = -1;
        tipAnchor = null;
    }

    Timer {
        id: tipDelay
        interval: 250
        onTriggered: rowTip.shown = true
    }

    function close() { Root.Reminder.promptOpen = false }

    // closeAfter: Return commits and closes; the add button and chips stay open.
    function submit(closeAfter) {
        if (Root.Reminder.full) return;
        const r = Root.Reminder.parseSpec(specField.text);
        if (!r) { specField.bad = true; return; }
        Root.Reminder.add(r.epoch, labelField.text, win.leadMs);
        if (closeAfter) {
            win.close();
        } else {
            labelField.text = "";
            specField.text = "";
            labelField.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        MouseArea { anchors.fill: parent; onClicked: win.close() }
    }

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: true
        // Esc closes the dropdown first, the prompt second.
        Keys.onEscapePressed: leadMenu.visible ? win.closeLeadMenu() : win.close()

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.round(win.fs * 28)
            implicitHeight: col.implicitHeight + 2 * col.pad
            radius: 0
            color: Root.Theme.bg
            border.width: 1
            border.color: Root.Theme.focused

            MouseArea { anchors.fill: parent }

            Column {
                id: col
                property int pad: Math.round(win.fs * 1.2)
                anchors { left: parent.left; right: parent.right; top: parent.top
                          margins: pad }
                spacing: Math.round(win.fs * 0.7)

                Text {
                    text: "Reminders  " + Root.Reminder.count + "/" + Root.Reminder.maxItems
                    color: Root.Theme.fg
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Math.round(win.fs * 1.1)
                    font.bold: true
                }

                // active reminder list
                Column {
                    width: parent.width
                    spacing: Math.round(win.fs * 0.35)

                    Repeater {
                        model: Root.Reminder.sorted

                        // [label (elided)] ... [time  remaining] [cancel]
                        // Time and remaining never elide; a truncated label
                        // shows in full on hover (rowTip).
                        Row {
                            id: row
                            required property var modelData
                            readonly property color stateColor:
                                modelData.firing ? Root.Theme.red
                                : modelData.preFiring ? Root.Theme.fg : Root.Theme.focused
                            readonly property int gap: Math.round(win.fs * 0.8)
                            width: parent.width
                            spacing: win.fs

                            Item {
                                width: parent.width - rowCancel.width - win.fs
                                height: rowInfo.implicitHeight
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: rowLabel
                                    visible: row.modelData.label !== ""
                                    width: Math.min(implicitWidth,
                                                    parent.width - rowInfo.implicitWidth - row.gap)
                                    elide: Text.ElideRight
                                    color: row.modelData.firing ? Root.Theme.red : Root.Theme.fg
                                    font.family: Root.Theme.fontFamily
                                    font.pixelSize: win.fs
                                    font.bold: true
                                    text: row.modelData.label

                                    HoverHandler {
                                        onHoveredChanged: hovered
                                            ? win.showRowTip(row.modelData.id, rowLabel)
                                            : win.hideRowTip(row.modelData.id)
                                    }
                                }

                                Text {
                                    id: rowInfo
                                    // right-aligned: times line up across rows
                                    x: parent.width - implicitWidth
                                    color: row.stateColor
                                    font.family: Root.Theme.fontFamily
                                    font.pixelSize: win.fs
                                    text: Root.Reminder.rowInfo(row.modelData)
                                }
                            }

                            Rectangle {
                                id: rowCancel
                                anchors.verticalCenter: parent.verticalCenter
                                width: rowCancelTxt.implicitWidth + win.fs
                                height: rowCancelTxt.implicitHeight + Math.round(win.fs * 0.5)
                                radius: 0
                                color: rowCancelMa.containsMouse ? Root.Theme.focused : "transparent"
                                border.width: 1
                                border.color: Root.Theme.focused
                                Text {
                                    id: rowCancelTxt
                                    anchors.centerIn: parent
                                    text: "cancel"
                                    color: rowCancelMa.containsMouse ? Root.Theme.bg : Root.Theme.fg
                                    font.family: Root.Theme.fontFamily
                                    font.pixelSize: Math.round(win.fs * 0.85)
                                }
                                MouseArea {
                                    id: rowCancelMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: Root.Reminder.remove(row.modelData.id)
                                }
                            }
                        }
                    }
                }

                // title field
                Item {
                    width: parent.width
                    height: Math.round(win.fs * 2.2)
                    opacity: Root.Reminder.full ? 0.4 : 1.0
                    Rectangle {
                        anchors.fill: parent
                        radius: 0
                        color: "transparent"
                        border.width: 1
                        border.color: labelField.activeFocus ? Root.Theme.hid : win.borderIdle
                    }
                    TextInput {
                        id: labelField
                        // Overflow scrolls inside the box (autoScroll) instead of
                        // drawing past its edges.
                        clip: true
                        anchors.fill: parent
                        anchors.margins: Math.round(win.fs * 0.6)
                        verticalAlignment: TextInput.AlignVCenter
                        color: Root.Theme.fg
                        font.family: Root.Theme.fontFamily
                        font.pixelSize: win.fs
                        selectByMouse: true
                        selectionColor: Root.Theme.fgd
                        enabled: !Root.Reminder.full
                        focus: true
                        KeyNavigation.tab: specField
                        Keys.onUpPressed: win.stepLead(1)
                        Keys.onDownPressed: win.stepLead(-1)
                        onAccepted: specField.forceActiveFocus()
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: labelField.text === "" && !labelField.activeFocus
                            text: "what for (optional)"
                            color: Root.Theme.focused
                            font: labelField.font
                        }
                    }
                }

                // duration / clock field + heads-up dropdown
                // Field + button together span the title field's width.
                Row {
                    id: specRow
                    width: parent.width
                    height: Math.round(win.fs * 2.2)
                    spacing: Math.round(win.fs * 0.5)
                    opacity: Root.Reminder.full ? 0.4 : 1.0

                    Item {
                        width: specRow.width - leadBtn.width - specRow.spacing
                        height: specRow.height
                        Rectangle {
                            anchors.fill: parent
                            radius: 0
                            color: "transparent"
                            border.width: 1
                            border.color: specField.bad ? "#e06c75"
                                        : specField.activeFocus ? Root.Theme.hid : win.borderIdle
                        }
                        TextInput {
                            id: specField
                            // Overflow scrolls inside the box (autoScroll) instead of
                            // drawing past its edges.
                            clip: true
                            property bool bad: false
                            anchors.fill: parent
                            anchors.margins: Math.round(win.fs * 0.6)
                            verticalAlignment: TextInput.AlignVCenter
                            color: Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: win.fs
                            selectByMouse: true
                            selectionColor: Root.Theme.fgd
                            enabled: !Root.Reminder.full
                            KeyNavigation.backtab: labelField
                            Keys.onUpPressed: win.stepLead(1)
                            Keys.onDownPressed: win.stepLead(-1)
                            onTextChanged: bad = false
                            onAccepted: win.submit(true)
                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: specField.text === "" && !specField.activeFocus
                                text: "30m  |  1h10m  |  1430"
                                color: Root.Theme.fg
                                font: specField.font
                            }
                        }
                    }

                    // Square heads-up button: shows the current lead, opens leadMenu.
                    Rectangle {
                        id: leadBtn
                        width: specRow.height
                        height: specRow.height
                        radius: 0
                        color: leadMenu.visible ? Root.Theme.focused
                             : leadBtnMa.containsMouse ? Root.Theme.hid : "transparent"
                        border.width: 1
                        border.color: leadMenu.visible ? Root.Theme.focused : win.borderIdle
                        Text {
                            anchors.centerIn: parent
                            text: Root.Reminder.fmtLead(win.leadMs)
                            color: leadMenu.visible ? Root.Theme.bg
                                 : win.leadMs > 0 ? Root.Theme.fg : win.borderIdle
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: Math.round(win.fs * 0.8)
                        }
                        MouseArea {
                            id: leadBtnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !Root.Reminder.full
                            onClicked: leadMenu.visible ? win.closeLeadMenu() : win.openLeadMenu()
                        }
                    }
                }

                // quick chips
                Flow {
                    width: parent.width
                    spacing: Math.round(win.fs * 0.5)
                    opacity: Root.Reminder.full ? 0.4 : 1.0
                    Repeater {
                        model: Root.Reminder.quickSteps
                        Rectangle {
                            required property int modelData
                            width: chipTxt.implicitWidth + win.fs * 1.2
                            height: Math.round(win.fs * 1.9)
                            radius: 0
                            color: chipMa.containsMouse ? Root.Theme.focused : "transparent"
                            border.width: 1
                            border.color: Root.Theme.hid
                            Text {
                                id: chipTxt
                                anchors.centerIn: parent
                                text: parent.modelData >= 60
                                      ? (parent.modelData / 60) + "h" : parent.modelData + "m"
                                color: chipMa.containsMouse ? Root.Theme.bg : Root.Theme.fg
                                font.family: Root.Theme.fontFamily
                                font.pixelSize: Math.round(win.fs * 0.9)
                            }
                            MouseArea {
                                id: chipMa
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !Root.Reminder.full
                                onClicked: {
                                    Root.Reminder.addIn(parent.modelData * 60000, labelField.text,
                                                        win.leadMs);
                                    labelField.text = "";
                                    specField.text = "";
                                    labelField.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                // preview + actions
                Item {
                    width: parent.width
                    height: Math.max(setBtn.height, preview.implicitHeight)
                    Text {
                        id: preview
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        width: parent.width - setBtn.width - Math.round(win.fs * 0.5)
                        wrapMode: Text.WordWrap
                        color: Root.Reminder.full || !valid ? Root.Theme.red : Root.Theme.focused
                        font.family: Root.Theme.fontFamily
                        font.pixelSize: Math.round(win.fs * 0.85)
                        readonly property var parsed: Root.Reminder.parseSpec(specField.text)
                        readonly property bool valid: parsed !== null
                        text: {
                            if (Root.Reminder.full)
                                return "limit reached (" + Root.Reminder.maxItems + ")";
                            if (!parsed) return specField.text === ""
                                                ? "enter a time, or pick a chip" : "unparsed";
                            let t = "fires " + Root.Reminder.fmtClock(parsed.epoch)
                                  + " (in " + Root.Reminder.fmtRemaining(parsed.epoch - Date.now()) + ")";
                            if (win.leadMs > 0) {
                                const pre = Root.Reminder.preTime(parsed.epoch, win.leadMs);
                                t += pre > 0 ? ", heads-up " + Root.Reminder.fmtClock(pre)
                                             : ", no heads-up (too close)";
                            }
                            return t;
                        }
                    }
                    Rectangle {
                        id: setBtn
                        anchors.right: parent.right
                        width: setTxt.implicitWidth + win.fs * 1.6
                        height: Math.round(win.fs * 2.0)
                        radius: 0
                        opacity: Root.Reminder.full ? 0.4 : 1.0
                        color: setMa.containsMouse ? Root.Theme.focused : "transparent"
                        border.width: 1
                        border.color: Root.Theme.focused
                        Text {
                            id: setTxt
                            anchors.centerIn: parent
                            text: "add"
                            color: setMa.containsMouse ? Root.Theme.bg : Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: win.fs
                        }
                        MouseArea {
                            id: setMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !Root.Reminder.full
                            onClicked: win.submit(false)
                        }
                    }
                }
            }
        }

        // Click-catcher: while the menu is open, a click anywhere else
        // closes the menu only (not the prompt).
        MouseArea {
            anchors.fill: parent
            visible: leadMenu.visible
            onClicked: win.closeLeadMenu()
        }

        // full label of a truncated list row, shown on hover
        Rectangle {
            id: rowTip
            property bool shown: false
            readonly property var item: win.tipId >= 0 ? Root.Reminder.get(win.tipId) : null
            visible: shown && item !== null && win.tipAnchor !== null && win.tipAnchor.truncated
            z: 10
            width: Math.min(tipText.implicitWidth, card.width - 2 * col.pad)
                   + Math.round(win.fs * 1.2)
            height: tipText.height + Math.round(win.fs * 0.8)
            color: Root.Theme.bg
            border.width: 1
            border.color: Root.Theme.hid

            Text {
                id: tipText
                anchors.centerIn: parent
                width: Math.min(implicitWidth, card.width - 2 * col.pad)
                wrapMode: Text.Wrap
                color: Root.Theme.fg
                font.family: Root.Theme.fontFamily
                font.pixelSize: Math.round(win.fs * 0.9)
                text: rowTip.item ? rowTip.item.label + "\n" + Root.Reminder.rowInfo(rowTip.item) : ""
            }
        }

        // heads-up dropdown
        // Lives at scope level so it can overhang the card; positioned
        // under leadBtn, right edges aligned, when opened.
        Rectangle {
            id: leadMenu
            visible: false
            width: Math.round(win.fs * 5)
            implicitHeight: leadCol.implicitHeight + 2
            color: Root.Theme.bg
            border.width: 1
            border.color: Root.Theme.focused

            Column {
                id: leadCol
                x: 1; y: 1
                width: parent.width - 2

                Text {
                    width: parent.width
                    height: Math.round(win.fs * 1.7)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "heads-up"
                    color: Root.Theme.focused
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Math.round(win.fs * 0.8)
                }

                Repeater {
                    model: Root.Reminder.leadSteps
                    Rectangle {
                        required property int modelData
                        readonly property bool selected: win.leadMs === modelData * 60000
                        width: leadCol.width
                        height: Math.round(win.fs * 1.7)
                        color: selected ? Root.Theme.focused
                             : optMa.containsMouse ? Root.Theme.hid : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: Root.Reminder.fmtLead(parent.modelData * 60000)
                            color: parent.selected ? Root.Theme.bg : Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: Math.round(win.fs * 0.9)
                        }
                        MouseArea {
                            id: optMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                win.leadMs = parent.modelData * 60000;
                                win.closeLeadMenu();
                            }
                        }
                    }
                }
            }
        }
    }

    Component.onCompleted: labelField.forceActiveFocus()
}
