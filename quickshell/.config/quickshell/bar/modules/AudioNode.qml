import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import ".." as Root
// Output / input volume via the native PipeWire service: live volume,
// mute -> Theme.fgd + muted icon, scroll adjusts +-2%.
// Icon: SVG in the left padding; speaker / microphone, crossed out
// when muted (the level is the text).
// Volume is capped at maxVolume (100%): scrolling stops there, and a
// change from anywhere else (keys, pavucontrol) above it is pulled back.
// Left-click: toggle mute.
// Middle-click: pavucontrol. Follows the *default* node. 
// Right-click: device selector menu. 
BarText {
    id: root
    // "sink" or "source"
    required property string nodeType
    readonly property var node: nodeType === "sink"
        ? Pipewire.defaultAudioSink
        : Pipewire.defaultAudioSource
    readonly property bool muted: node !== null && node.audio.muted
    readonly property int volumePct: node !== null
        ? Math.round(node.audio.volume * 100) : 0
    readonly property int pavuTab: nodeType === "sink" ? 3 : 4
    readonly property url iconSource: nodeType === "sink"
        ? Root.Icons.volume(muted)
        : (muted ? Root.Icons.svg.microphoneOff : Root.Icons.svg.microphone)
    readonly property real iconFactor: nodeType === "sink"
        ? Root.Icons.svgSize.volume : Root.Icons.svgSize.microphone

    property bool menuOpen: false
    onMenuOpenChanged: {
        // Arm dismissal immediately; first hover on the menu cancels
        // it. Without this the menu lives forever if never entered.
        if (menuOpen)
            closeTimer.restart();
        else
            closeTimer.stop();
    }

    function displayName(n) {
        if (n === null)
            return "";
        return n.nickname || n.description || n.name;
    }

    // Hardware devices of this widget's direction. Routing/persistence
    // nodes named "<x> (virtual)" are excluded from the selector.
    readonly property var devices: Pipewire.nodes.values.filter(n =>
        n.isSink === (nodeType === "sink")
        && !n.isStream
        && n.audio !== null
        && !root.displayName(n).toLowerCase().includes("(virtual)"))

    PwObjectTracker {
        objects: root.node !== null ? [root.node] : []
    }

    // Cap, see header. The write is deferred (callLater) so it doesn't
    // happen inside the change notification itself; the small margin
    // keeps a read-back of 1.000001 from re-triggering it.
    property real maxVolume: 1.0
    readonly property real rawVolume: node !== null ? node.audio.volume : 0
    function capVolume() {
        if (node !== null && node.audio.volume > maxVolume + 0.005)
            node.audio.volume = maxVolume;
    }
    onRawVolumeChanged: Qt.callLater(capVolume)
    Component.onCompleted: Qt.callLater(capVolume)

    visible: node !== null
    leftPadding: Root.Theme.leftPadding + icon.width + Root.Theme.iconGap
    text: volumePct + "%"
    baseColor: muted ? Root.Theme.fgd : Root.Theme.fg

    BarIcon {
        id: icon
        source: root.iconSource
        factor: root.iconFactor
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }

    onPressed: mouse => {
        if (node === null)
            return;
        if (mouse.button === Qt.LeftButton)
            node.audio.muted = !node.audio.muted;
        else if (mouse.button === Qt.MiddleButton)
            Quickshell.execDetached(["pavucontrol", "--tab=" + pavuTab]);
        else if (mouse.button === Qt.RightButton)
            root.menuOpen = !root.menuOpen;
    }
    onScrolled: delta => {
        if (node === null)
            return;
        const v = node.audio.volume + (delta > 0 ? 0.02 : -0.02);
        node.audio.volume = Math.max(0, Math.min(root.maxVolume, v));
    }

    ToolTipText {
        visible: root.hovered && !root.menuOpen
        text: root.displayName(root.node)
        anchorItem: root
    }

    PopupWindow {
        id: menu
        visible: root.menuOpen

        anchor.item: root
        anchor.rect.x: (root.width - menu.implicitWidth) / 2
        anchor.rect.y: root.height + Root.Theme.widgetDropdownOffset

        implicitWidth: col.implicitWidth
        implicitHeight: col.implicitHeight
        color: Root.Theme.bg

        // Bind listed nodes only while the menu is open so their
        // metadata is populated.
        PwObjectTracker {
            objects: root.menuOpen ? root.devices : []
        }

        Timer {
            id: closeTimer
            interval: 1000
            onTriggered: root.menuOpen = false
        }

        Item {
            anchors.fill: parent

            HoverHandler {
                onHoveredChanged: hovered
                    ? closeTimer.stop()
                    : closeTimer.restart()
            }

            Column {
                id: col
                Repeater {
                    model: root.devices
                    delegate: Item {
                        id: entry
                        required property var modelData
                        readonly property bool active:
                            modelData === root.node
                        width: Math.max(col.implicitWidth,
                                        entryText.implicitWidth + 24)
                        height: entryText.implicitHeight + 12
                        Text {
                            id: entryText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: root.displayName(entry.modelData)
                                + (entry.active ? "  " + Root.Icons.check : "")
                            color: entryArea.containsMouse
                                ? Root.Theme.focused : Root.Theme.fg
                            font.family: Root.Theme.fontFamily
                            font.pixelSize: Root.Theme.fontSize
                            font.bold: entry.active
                        }
                        MouseArea {
                            id: entryArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (root.nodeType === "sink")
                                    Pipewire.preferredDefaultAudioSink
                                        = entry.modelData;
                                else
                                    Pipewire.preferredDefaultAudioSource
                                        = entry.modelData;
                                root.menuOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
