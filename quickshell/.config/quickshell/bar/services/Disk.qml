pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string mountPoint: "/"
    property int pollInterval: 60000

    // bytes
    property real total: 0
    property real used:  0
    property real free:  0

    readonly property bool ready: total > 0
    // matches df's Use%: reserved blocks are excluded from the denominator
    readonly property real usedPercent: (used + free) > 0 ? used / (used + free) * 100 : 0
    readonly property real freePercent: (used + free) > 0 ? free / (used + free) * 100 : 0

    function refresh() {
        if (!df.running)
            df.running = true;
    }

    function humanize(b) {
        if (!(b > 0))
            return "0B";
        const units = ["B", "K", "M", "G", "T", "P"];
        let v = b, i = 0;
        while (v >= 1024 && i < units.length - 1) {
            v /= 1024;
            i++;
        }
        return (i === 0 || v >= 100 ? Math.round(v) : v.toFixed(1)) + units[i];
    }

    Process {
        id: df
        // -l: local filesystems only, avoids blocking on a dead NFS/SSHFS mount
        command: ["df", "-lB1", "--output=size,used,avail", root.mountPoint]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length < 2)
                    return;
                const f = lines[lines.length - 1].trim().split(/\s+/);
                if (f.length < 3)
                    return;
                root.total = Number(f[0]);
                root.used  = Number(f[1]);
                root.free  = Number(f[2]);
            }
        }

        onExited: code => {
            if (code !== 0) {
                console.warn("Disk: df exited", code, "for", root.mountPoint);
                root.total = 0;   // drives `ready` false, widget shows placeholder
            }
        }
    }

    Timer {
        interval: root.pollInterval
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
