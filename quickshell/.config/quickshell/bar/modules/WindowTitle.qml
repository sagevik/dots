import QtQuick
import ".." as Root
import "../services" as S

// Focused client title from the mango monitors stream
// (active_client.title), elided at ~100 chars.
BarText {
    required property string screenName
    text: S.Mango.st(screenName).title
    hoverable: false
    elide: Text.ElideRight
    width: Math.min(Math.ceil(implicitWidth), Root.Theme.titleMaxWidth)
}
