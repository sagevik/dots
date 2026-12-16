pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU usage: /proc/stat delta over a 10s tick. One short-lived `cat`
// per tick.
Singleton {
    id: root

    property int usage: 0

    property real prevTotal: 0
    property real prevIdle: 0

    function compute(text) {
        const line = text.split("\n").find(l => l.startsWith("cpu "));
        if (!line)
            return;
        const f = line.trim().split(/\s+/).slice(1).map(Number);
        // user nice system idle iowait irq softirq steal ...
        const idle = f[3] + (f[4] ?? 0);
        const total = f.reduce((a, b) => a + b, 0);
        if (prevTotal > 0 && total > prevTotal) {
            const dt = total - prevTotal;
            const di = idle - prevIdle;
            usage = Math.round(100 * (dt - di) / dt);
        }
        prevTotal = total;
        prevIdle = idle;
    }

    Process {
        id: read
        command: ["cat", "/proc/stat"]
        stdout: StdioCollector {
            onStreamFinished: root.compute(text)
        }
    }

    Timer {
        interval: 10 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: read.running = true
    }
}
