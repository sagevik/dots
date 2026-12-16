import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import ".." as Root
import "../services" as Services

// One notification card:
// black bg, 1px Theme.focused border (#ff5555 + dark red bg for critical),
// summary 14 bold, body 12, square corners. Used by both the popup
// stack and the center.
//
// Interactions:
//   click body   -> invoke "default" action if present, else dismiss
//   close button -> dismiss (removes everywhere)
//   copy button  -> summary + body to the clipboard (wl-copy); shows a
//                   check mark for copiedFlashMs, does not dismiss
//   action btns  -> invoke; auto-dismiss unless resident
Rectangle {
    id: card

    required property var wrapper
    property bool inCenter: false
    // Center passes a ticking date for relative timestamps.
    property var now: new Date()

    readonly property var n: wrapper.n
    readonly property bool critical:
        n !== null && n.urgency === NotificationUrgency.Critical
    readonly property bool hasText:
        n !== null && Services.Notifs.copyPayload(n) !== ""

    readonly property int copiedFlashMs: 1200
    property bool copied: false

    width: Root.Theme.notifWidth
    implicitHeight: content.implicitHeight + 20
    color: critical ? Root.Theme.critBg : Root.Theme.bg
    border.width: 1
    border.color: critical ? Root.Theme.critBorder : Root.Theme.focused

    function stripMarkup(s) {
        return Services.Notifs.stripMarkup(s);
    }

    // Keyed by wrapper, so the popup and the center card of the same
    // notification both flash; a copy from IPC flashes visible cards.
    Connections {
        target: Services.Notifs
        function onCopyFinished(key, ok) {
            if (ok && key === card.wrapper.key) {
                card.copied = true;
                copiedTimer.restart();
            }
        }
    }

    Timer {
        id: copiedTimer
        interval: card.copiedFlashMs
        onTriggered: card.copied = false
    }

    // Ordered icon candidates. The Image below walks this list on
    // load errors and hides itself if nothing resolves -- never the
    // magenta/black "missing texture" square.
    function iconCandidates() {
        const out = [];
        const push = u => { if (u !== undefined && u !== null && u !== "")
                                out.push(u); };
        const themed = name => push(Quickshell.iconPath(name, true));
        const pixmaps = name => {
            // Older apps (timeshift et al.) ship icons only in
            // /usr/share/pixmaps, outside the icon theme search path.
            push("file:///usr/share/pixmaps/" + name + ".png");
            push("file:///usr/share/pixmaps/" + name + ".svg");
        };

        if (n === null)
            return out;

        push(n.image);

        const ic = String(n.appIcon ?? "");
        if (ic.startsWith("file://")) {
            push(ic);
        } else if (ic.startsWith("/")) {
            push("file://" + ic);
        } else if (ic !== "") {
            themed(ic);
            pixmaps(ic);
        }

        // Last resort: derive from appName ("Timeshift" -> timeshift)
        const an = String(n.appName ?? "").toLowerCase();
        if (an !== "") {
            const hy = an.replace(/\s+/g, "-");
            themed(an);
            if (hy !== an)
                themed(hy);
            pixmaps(an);
            if (hy !== an)
                pixmaps(hy);
        }
        return out;
    }

    function defaultAction() {
        if (n === null)
            return null;
        const a = n.actions;
        for (let i = 0; i < a.length; i++)
            if (a[i].identifier === "default")
                return a[i];
        return null;
    }

    function otherActions() {
        const out = [];
        if (n === null)
            return out;
        const a = n.actions;
        for (let i = 0; i < a.length; i++)
            if (a[i].identifier !== "default")
                out.push(a[i]);
        return out;
    }

    function relTime() {
        const s = Math.max(0, Math.round((now - wrapper.time) / 1000));
        if (s < 60)    return "now";
        if (s < 3600)  return Math.floor(s / 60) + " min ago";
        if (s < 86400) return Math.floor(s / 3600) + " h ago";
        return Qt.formatDateTime(wrapper.time, "MM-dd HH:mm");
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (card.n === null)
                return;
            const def = card.defaultAction();
            if (def !== null) {
                def.invoke();
                if (!card.n.resident)
                    card.n.dismiss();
            } else if (!card.inCenter) {
                card.n.dismiss();
            }
        }
    }

    Row {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 10

        Image {
            id: icon
            readonly property var candidates: card.iconCandidates()
            property int idx: 0
            onCandidatesChanged: idx = 0

            width: 32
            height: 32
            sourceSize.width: 64
            sourceSize.height: 64
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            anchors.verticalCenter: parent.verticalCenter

            source: idx < candidates.length ? candidates[idx] : ""
            // Only occupy layout space once something actually loaded;
            // broken sources are skipped instead of rendered.
            visible: status === Image.Ready
            onStatusChanged: {
                if (status === Image.Error && idx < candidates.length)
                    idx++;
            }
        }

        Column {
            width: parent.width - (icon.visible ? icon.width + 10 : 0)
                   - buttons.width - 10
            spacing: 4

            Row {
                width: parent.width
                spacing: 6

                Text {
                    id: summary
                    width: parent.width - (time.visible ? time.width + 6 : 0)
                    text: card.n !== null ? card.stripMarkup(card.n.summary) : ""
                    color: Root.Theme.fg
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Root.Theme.notifSummarySize
                    font.bold: true
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                }

                Text {
                    id: time
                    visible: card.inCenter
                    text: card.relTime()
                    color: Root.Theme.timeFg
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Root.Theme.notifTimeSize
                    anchors.top: parent.top
                }
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: card.n !== null ? card.stripMarkup(card.n.body) : ""
                color: Root.Theme.fg
                font.family: Root.Theme.fontFamily
                font.pixelSize: Root.Theme.notifBodySize
                wrapMode: Text.Wrap
                maximumLineCount: 5
                elide: Text.ElideRight
            }

            // Action buttons (skip the implicit "default" action)
            Row {
                spacing: 4
                visible: actionRepeater.count > 0

                Repeater {
                    id: actionRepeater
                    model: card.otherActions()

                    Rectangle {
                        required property var modelData
                        width: actionText.implicitWidth + 20
                        height: actionText.implicitHeight + 12
                        color: actionMa.containsMouse
                            ? Root.Theme.btnHover : Root.Theme.btnBg

                        Text {
                            id: actionText
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            color: Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: Root.Theme.notifBodySize
                        }

                        MouseArea {
                            id: actionMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                parent.modelData.invoke();
                                if (card.n !== null && !card.n.resident)
                                    card.n.dismiss();
                            }
                        }
                    }
                }
            }
        }

        // close on top, copy below; stacked so the text keeps its width
        Column {
            id: buttons
            spacing: 4

            Rectangle {
                id: closeBtn
                width: 20
                height: 20
                color: closeMa.containsMouse
                    ? Root.Theme.btnHover : Root.Theme.btnBg

                Text {
                    anchors.centerIn: parent
                    text: Root.Icons.close
                    color: Root.Theme.fg
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Root.Theme.notifBodySize
                    font.bold: true
                }

                MouseArea {
                    id: closeMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (card.n !== null)
                            card.n.dismiss();
                    }
                }
            }

            Rectangle {
                id: copyBtn
                visible: card.hasText
                width: 20
                height: 20
                color: copyMa.containsMouse
                    ? Root.Theme.btnHover : Root.Theme.btnBg

                BarIcon {
                    anchors.centerIn: parent
                    visible: !card.copied
                    source: Root.Icons.svg.copy
                    factor: Root.Icons.svgSize.copy
                    color: copyMa.containsMouse
                        ? Root.Theme.focused : Root.Theme.fg
                }

                Text {
                    anchors.centerIn: parent
                    visible: card.copied
                    text: Root.Icons.check
                    color: Root.Theme.focused
                    font.family: Root.Theme.fontFamily
                    font.pixelSize: Root.Theme.notifBodySize
                    font.bold: true
                }

                MouseArea {
                    id: copyMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Services.Notifs.copy(card.wrapper)
                }
            }
        }
    }
}
