import QtQuick
import QtQml
import Quickshell
import Quickshell.Services.Mpris
import ".." as Root
// Media via the native Mpris service. Player objects are tracked over
// D-Bus ownership, so vanished players vanish here too -- no ghost
// state.
//
// Selection: prefer any Playing player
// (most-recently-touched first), else most-recently-touched Paused,
// else hide. "Touch" = any state or track change. Stopped players are
// never shown. playerctld is ignored (mirrors another player).
BarText {
    id: root
    rightPadding: Root.Theme.rightPadding
    readonly property var players: Mpris.players.values

    // Most-recently-touched first. Reassigned (never mutated) so
    // bindings re-evaluate.
    property var history: []
    function touch(p) {
        if (p.dbusName !== undefined
                && p.dbusName.endsWith(".playerctld"))
            return;
        history = [p, ...history.filter(q => q !== p)];
    }

    // pick(): Playing tier first, then Paused, recency within tier.
    readonly property var player: {
        const live = history.filter(p => players.includes(p));
        for (const want of [MprisPlaybackState.Playing,
                            MprisPlaybackState.Paused])
            for (const p of live)
                if (p.playbackState === want)
                    return p;
        return null;
    }

    // One watcher per player: any activity touches it. Creation counts
    // as a touch (= Go's enumerate+fetch on startup / NameOwnerChanged
    // appear), so every live player is in history from the start.
    Instantiator {
        model: root.players
        delegate: Connections {
            required property var modelData
            target: modelData
            Component.onCompleted: root.touch(modelData)
            function onPlaybackStateChanged() { root.touch(modelData) }
            function onTrackTitleChanged()    { root.touch(modelData) }
        }
    }

    readonly property bool playing: player !== null
        && player.playbackState === MprisPlaybackState.Playing
    visible: player !== null
    // Play / pause state icon in the left padding; the text elides.
    leftPadding: Root.Theme.leftPadding + icon.width + Root.Theme.iconGap
    baseColor: playing ? Root.Theme.fg : Root.Theme.fgd
    text: {
        if (player === null)
            return "";
        const artist = player.trackArtist
            ?? (player.trackArtists !== undefined ? player.trackArtists.join(", ") : "");
        const title = player.trackTitle ?? "";
        return (artist !== "" ? artist + " - " : "") + title;
    }
    elide: Text.ElideRight

    BarIcon {
        id: icon
        source: root.playing ? Root.Icons.svg.play : Root.Icons.svg.pause
        factor: Root.Icons.svgSize.media
        color: root.color
        x: Root.Theme.leftPadding
        anchors.verticalCenter: parent.verticalCenter
    }
    width: Math.min(Math.ceil(implicitWidth), Root.Theme.mprisMaxWidth)
    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton && player !== null && player.canTogglePlaying)
            player.togglePlaying();
    }
}
