pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Active power profile via powerprofilesctl get/set. Refresh via IPC:
//   qs -c bar ipc call powerprofile refresh
Singleton {
    id: root
    property string profile: ""
    readonly property var order: ["power-saver", "balanced", "performance"]
    // Icons per profile: Icons.qml :: powerProfile() (SVGs in Icons.svg).
    function set(name) {
        if (name === profile)
            return;
        profile = name;   // optimistic; verified after setProc exits
        setProc.command = ["powerprofilesctl", "set", name];
        setProc.running = true;
    }
    function cycle() {
        const i = order.indexOf(profile);
        set(order[(i + 1) % order.length]);
    }
    Process {
        id: getProc
        command: ["powerprofilesctl", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.profile = text.trim()
        }
    }
    Process {
        id: setProc
        onExited: verifyTimer.restart()
    }
    // Re-read shortly after a set, in case the daemon rejected it
    // or applied something else.
    Timer {
        id: verifyTimer
        interval: 400
        onTriggered: getProc.running = true
    }
    // Sanity poll for out-of-band changes (udev rules, other tools).
    Timer {
        interval: 30 * 1000
        running: true
        repeat: true
        onTriggered: getProc.running = true
    }
    IpcHandler {
        target: "powerprofile"
        function refresh(): void {
            getProc.running = true;
        }
    }
}
