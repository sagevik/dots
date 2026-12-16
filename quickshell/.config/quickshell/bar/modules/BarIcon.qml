import QtQuick
import QtQuick.Effects
import ".." as Root

// Monochrome SVG icon, the image counterpart of a font glyph.
//
// The SVG must be drawn in white: MultiEffect multiplies each pixel's
// brightness by `color`, so white comes out as exactly `color` and
// transparent stays transparent. Bind `color` to the owning module's
// text color (e.g. `color: root.color` inside a BarText) and the icon
// follows hover and per-module colors like a glyph would.
//
// Paths live in Icons.qml (Icons.svg.*), per-icon size factors next to
// them (Icons.svgSize.*). Size = Theme.iconSize * factor, so icons
// scale with Theme.fontSize. Draw icons on a 14x14 grid (iconSize at
// fontSize 12); factor 1.0 keeps their edges on whole pixels there.
//
//   BarIcon {
//       source: Root.Icons.svg.cpu
//       factor: Root.Icons.svgSize.cpu
//       color: root.color
//   }
//
// Set `size` directly instead for icons outside the bar (e.g. the
// reminder alert); `factor` is then ignored.
Image {
    id: root

    property color color: Root.Theme.fg
    property real factor: 1.0
    property int size: Math.round(Root.Theme.iconSize * factor)

    width: size
    height: size
    // Rasterize the SVG at display size; scaled as a bitmap it blurs.
    sourceSize: Qt.size(size, size)
    fillMode: Image.PreserveAspectFit

    layer.enabled: true
    layer.effect: MultiEffect {
        colorization: 1.0
        colorizationColor: root.color
    }
}
