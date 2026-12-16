import QtQuick
import ".." as Root

// Base for all text modules: Theme.fg normally, Theme.focused on
// hover. Padding comes from the Theme so
// spacing is uniform across the bar; override per-module only to
// deviate (e.g. rightPadding: Root.Theme.rightPadding + 4).
Text {
    id: root

    leftPadding: Root.Theme.leftPadding
    rightPadding: Root.Theme.rightPadding
    // Whole-pixel width: text widths are fractional, and every module
    // after a fractional one would land between pixels, which blurs
    // the SVG icons (they are bitmaps once rasterized).
    width: Math.ceil(implicitWidth)

    property bool hoverable: true
    property color baseColor: Root.Theme.fg
    property color hoverColor: Root.Theme.focused

    signal pressed(var mouse)
    signal scrolled(int delta)

    readonly property alias hovered: ma.containsMouse

    color: hoverable && ma.containsMouse ? hoverColor : baseColor
    font.family: Root.Theme.fontFamily
    font.pixelSize: Root.Theme.fontSize
    font.bold: Root.Theme.fontBold
    verticalAlignment: Text.AlignVCenter

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: mouse => root.pressed(mouse)
        onWheel: wheel => root.scrolled(wheel.angleDelta.y)
    }
}
