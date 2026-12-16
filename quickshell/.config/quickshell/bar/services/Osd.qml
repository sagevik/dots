pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".." as Root

// OSD state for volume, mic and brightness (+ text mode).
//
// Volume + mic: bound to the native PipeWire service -- ANY change to
// the default sink/source (keybind wpctl, bar scroll, headset buttons)
// triggers the OSD. Keybinds shrink to bare wpctl calls:
//   wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%+
//   wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-
//   wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle       (source: same)
//
// Brightness: sysfs does not deliver reliable inotify events for
// backlight attributes, so this stays push-based via IPC. Keybinds:
//   qs -c bar ipc call osd brightnessUp
//   qs -c bar ipc call osd brightnessDown
//   qs -c bar ipc call osd brightnessSet <0-100>     (wmenu flow)
//   qs -c bar ipc call osd brightness                (show only)
//
// Text mode (no bar): showText(label, detail, color) -- used by the
// DND status OSD in Notifs.qml.
Singleton {
    id: root

    property bool shown: false
    property string mode: "level"   // "level" (bar) | "text"
    property string label: ""
    property int pct: 0
    property bool muted: false
    property string detail: ""
    property color detailColor: Root.Theme.fg

    function show(label, pct, muted) {
        root.mode = "level";
        root.label = label;
        root.pct = Math.max(0, Math.min(100, pct));
        root.muted = muted;
        root.shown = true;
        hideTimer.restart();
    }

    function showText(label, detail, color) {
        root.mode = "text";
        root.label = label;
        root.detail = detail;
        root.detailColor = color ?? Root.Theme.fg;
        root.shown = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: Root.Theme.osdTimeout
        onTriggered: root.shown = false
    }

    // volume / mic
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null)
    }

    // First event after (re)bind is the initial state, not a user
    // action -- swallow it so the OSD doesn't fire at startup or on
    // default-device switches.
    property real _sinkVol: -1
    property int  _sinkMute: -1
    property real _srcVol: -1
    property int  _srcMute: -1
    onSinkChanged:   { root._sinkVol = -1; root._sinkMute = -1 }
    onSourceChanged: { root._srcVol = -1;  root._srcMute = -1 }

    Connections {
        target: root.sink !== null ? root.sink.audio : null

        function onVolumeChanged() {
            const v = root.sink.audio.volume;
            if (root._sinkVol < 0) { root._sinkVol = v; return; }
            if (Math.abs(v - root._sinkVol) < 0.001) return;
            root._sinkVol = v;
            root.show("Volume", Math.round(v * 100), root.sink.audio.muted);
        }
        function onMutedChanged() {
            const m = root.sink.audio.muted ? 1 : 0;
            if (root._sinkMute < 0) { root._sinkMute = m; return; }
            if (m === root._sinkMute) return;
            root._sinkMute = m;
            root.show("Volume", Math.round(root.sink.audio.volume * 100),
                      m === 1);
        }
    }

    Connections {
        target: root.source !== null ? root.source.audio : null

        function onVolumeChanged() {
            const v = root.source.audio.volume;
            if (root._srcVol < 0) { root._srcVol = v; return; }
            if (Math.abs(v - root._srcVol) < 0.001) return;
            root._srcVol = v;
            root.show("Mic", Math.round(v * 100), root.source.audio.muted);
        }
        function onMutedChanged() {
            const m = root.source.audio.muted ? 1 : 0;
            if (root._srcMute < 0) { root._srcMute = m; return; }
            if (m === root._srcMute) return;
            root._srcMute = m;
            root.show("Mic", Math.round(root.source.audio.volume * 100),
                      m === 1);
        }
    }

    // brightness
    Process {
        id: bri
        stdout: StdioCollector {
            onStreamFinished: {
                // brightnessctl -m: device,class,current,NN%,max
                const parts = text.trim().split(",");
                if (parts.length < 4)
                    return;
                const p = parseInt(parts[3]);
                if (!isNaN(p))
                    root.show("Brightness", p, false);
            }
        }
    }

    function _bri(setArg) {
        bri.running = false;   // kill any in-flight call (rapid repeat)
        bri.command = setArg === ""
            ? ["brightnessctl", "-m"]
            : ["sh", "-c",
               "brightnessctl set '" + setArg + "' >/dev/null; brightnessctl -m"];
        bri.running = true;
    }

    IpcHandler {
        target: "osd"

        function brightnessUp(): void   { root._bri("5%+") }
        function brightnessDown(): void { root._bri("5%-") }
        function brightnessSet(pct: int): void {
            root._bri(Math.max(0, Math.min(100, pct)) + "%");
        }
        function brightness(): void { root._bri("") }
    }
}
