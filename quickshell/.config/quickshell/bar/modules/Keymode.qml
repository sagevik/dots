import QtQuick
import ".." as Root
import "../services" as S

BarText {
    text: S.Mango.keymode
    visible: S.Mango.keymode !== ""
    baseColor: Root.Theme.focused
    hoverable: false
}
