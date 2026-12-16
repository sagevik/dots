import QtQuick
import ".." as Root
import "../services" as S

// Mango tags from the socket watch stream:
// hide-empty (occupied || active || urgent), active -> Theme.focused,
// urgent -> Theme.red, hover invert, click activate, right-click toggle.
// Overview mode (all tags active) renders the OVERVIEW label.
Row {
    id: root

    required property string screenName
    readonly property var st: S.Mango.st(screenName)
    readonly property var tags: st.tags
    readonly property bool overview: tags.length > 0
        && tags.every(t => t.active)

    spacing: 0
    // Row provides the module-level padding; children pad 0.
    leftPadding: Root.Theme.leftPadding
    rightPadding: Root.Theme.rightPadding

    BarText {
        visible: root.overview
        text: "OVERVIEW"
        baseColor: Root.Theme.focused
        hoverable: false
        leftPadding: 0
        rightPadding: 0
        height: root.height
    }

    Repeater {
        model: root.overview ? [] : root.tags

        Rectangle {
            id: pill
            required property var modelData

            visible: modelData.occupied || modelData.active || modelData.urgent
            width: label.implicitWidth + 8
            height: root.height
            radius: 2
            color: ma.containsMouse ? Root.Theme.focused : "transparent"

            Text {
                id: label
                anchors.centerIn: parent
                text: pill.modelData.index
                font.family: Root.Theme.fontFamily
                font.pixelSize: Root.Theme.fontSize
                font.bold: true
                color: ma.containsMouse ? Root.Theme.bg
                     : pill.modelData.urgent ? Root.Theme.red
                     : pill.modelData.active ? Root.Theme.focused
                     : Root.Theme.fg
            }

            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: mouse => {
                    if (mouse.button === Qt.LeftButton)
                        S.Mango.viewTag(root.screenName, pill.modelData.index);
                    else
                        S.Mango.toggleTag(root.screenName, pill.modelData.index);
                }
            }
        }
    }
}
