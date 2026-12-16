pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Pending updates for the arch-setup install (snapper + snap-pac):
//   arch-setup-update --check -> "repo=N aur=N reboot=0|1 last=YYYY-MM-DD"
// Checked hourly and after every update (arch-setup-update calls refresh):
//   qs -c bar ipc call pacman refresh
// Without arch-setup-update it falls back to plain checkupdates.
Singleton {
    id: root

    property int repo: 0
    property int aur: 0
    property bool reboot: false
    property string lastUpdate: ""
    readonly property int count: repo + aur

    function refresh(): void {
        check.running = true;
    }

    Process {
        id: check
        command: ["sh", "-c",
            "if command -v arch-setup-update >/dev/null; then exec arch-setup-update --check; fi; "
            + "n=$(command -v checkupdates >/dev/null && checkupdates 2>/dev/null | wc -l || echo 0); "
            + "r=0; [ -d /usr/lib/modules/$(uname -r) ] || r=1; "
            + "echo \"repo=$n aur=0 reboot=$r last=-\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const f of text.trim().split(/\s+/)) {
                    const i = f.indexOf("=");
                    if (i > 0)
                        kv[f.slice(0, i)] = f.slice(i + 1);
                }
                root.repo = parseInt(kv.repo) || 0;
                root.aur = parseInt(kv.aur) || 0;
                root.reboot = kv.reboot === "1";
                root.lastUpdate = (kv.last && kv.last !== "-") ? kv.last : "";
            }
        }
    }

    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: check.running = true
    }

    IpcHandler {
        target: "pacman"
        function refresh(): void {
            root.refresh();
        }
    }
}
