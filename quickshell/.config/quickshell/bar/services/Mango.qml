pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// MangoWM state over the raw IPC socket ($MANGO_INSTANCE_SIGNATURE),
// bypassing the mmsg binary entirely. Protocol (verified against
// Noctalia's mango backend, which this replicates):
//   send:  "<command>\n"          (plain text)
//   recv:  one JSON object per line
// Streams:
//   watch all-monitors -> {"monitors":[{name, active, layout_symbol,
//       active_client:{title,appid},
//       tags:[{index, is_active, is_urgent, client_count}],
//       active_tags:[...]}]}
//   watch keymode      -> {"keymode":"..."}
// Actions: dispatch viewcrossmon,<n>,<output> | dispatch view,<n>
Singleton {
    id: root

    readonly property string socketPath: {
        const p = Quickshell.env("MANGO_INSTANCE_SIGNATURE");
        return p === undefined || p === null ? "" : p;
    }

    property string keymode: ""
    // name -> { active, layout, title, appid,
    //           tags: [{index, active, urgent, occupied}] }
    property var outputs: ({})
    property int rev: 0

    function st(name) {
        void rev; // dependency for reactive bindings
        return outputs[name]
            ?? { active: false, layout: "", title: "", appid: "", tags: [] };
    }

    function setKeymode(m) {
        m = String(m ?? "").trim();
        // default/normal mode -> empty -> keymode widget hidden
        keymode = (m === "" || m === "default" || m === "normal") ? "" : m;
    }

    // monitors payload (watch stream + get snapshot)
    function handleMonitorsJson(j) {
        if (!Array.isArray(j.monitors))
            return;
        const next = {};
        for (const m of j.monitors) {
            if (m === null || typeof m !== "object")
                continue;
            const name = String(m.name ?? "");
            if (name === "")
                continue;
            const o = {
                active: m.active === true,
                layout: String(m.layout_symbol ?? m.layout ?? ""),
                title: "",
                appid: "",
                tags: []
            };
            const ac = m.active_client;
            if (ac !== null && typeof ac === "object") {
                o.title = String(ac.title ?? "");
                o.appid = String(ac.appid ?? "");
            }
            if (Array.isArray(m.tags)) {
                for (const t of m.tags) {
                    if (t === null || typeof t !== "object")
                        continue;
                    o.tags.push({
                        index: t.index | 0,
                        active: t.is_active === true,
                        urgent: t.is_urgent === true,
                        occupied: (t.client_count | 0) > 0
                    });
                }
            }
            // active_tags array overrides per-tag is_active when present
            const at = m.active_tags;
            if (Array.isArray(at) && at.length > 0
                    && !(at.length === 1 && at[0] === 0)) {
                for (const t of o.tags)
                    t.active = at.indexOf(t.index) !== -1;
            }
            o.tags.sort((a, b) => a.index - b.index);
            next[name] = o;
        }
        outputs = next;
        rev++;
    }

    function handleLine(line, source) {
        line = line.trim();
        if (line === "")
            return;
        let j;
        try {
            j = JSON.parse(line);
        } catch (e) {
            console.log("[mango] bad json (" + source + "):", line);
            return;
        }
        if (j.error !== undefined) {
            console.log("[mango] ipc error (" + source + "):", j.error);
            return;
        }
        if (j.keymode !== undefined) {
            setKeymode(j.keymode);
            return;
        }
        if (j.monitors !== undefined) {
            handleMonitorsJson(j);
            return;
        }
        if (j.success !== undefined)
            return; // dispatch ack
        console.log("[mango] unhandled (" + source + "):", line);
    }

    // persistent watch sockets
    Socket {
        id: monSock
        path: root.socketPath
        connected: root.socketPath !== ""
        onConnectedChanged: {
            if (connected)
                write("watch all-monitors\n");
        }
        parser: SplitParser {
            onRead: line => root.handleLine(line, "monitors")
        }
    }

    Socket {
        id: kmSock
        path: root.socketPath
        connected: root.socketPath !== ""
        onConnectedChanged: {
            if (connected)
                write("watch keymode\n");
        }
        parser: SplitParser {
            onRead: line => root.handleLine(line, "keymode")
        }
    }

    // supervisor: reconnect dropped watch sockets (mango restart etc.)
    Timer {
        interval: 2000
        running: root.socketPath !== ""
        repeat: true
        onTriggered: {
            if (!monSock.connected)
                monSock.connected = true;
            if (!kmSock.connected)
                kmSock.connected = true;
        }
    }

    // one-shot request queue (get / dispatch)
    // One connection per request, like Noctalia does.
    property var cmdQueue: []
    property bool cmdBusy: false
    property string cmdCurrent: ""

    function send(cmd) {
        cmdQueue.push(cmd);
        pumpCmd();
    }

    function pumpCmd() {
        if (cmdBusy || cmdQueue.length === 0 || socketPath === "")
            return;
        cmdBusy = true;
        cmdCurrent = cmdQueue.shift();
        cmdSock.connected = true;
    }

    Socket {
        id: cmdSock
        path: root.socketPath
        onConnectedChanged: {
            if (connected) {
                write(root.cmdCurrent + "\n");
            } else {
                root.cmdBusy = false;
                root.pumpCmd();
            }
        }
        parser: SplitParser {
            onRead: line => {
                root.handleLine(line, "cmd");
                cmdSock.connected = false;
            }
        }
    }

    Component.onCompleted: send("get all-monitors")

    // actions
    function viewTag(output, n) {
        send(output !== "" ? "dispatch viewcrossmon," + n + "," + output
                           : "dispatch view," + n);
    }
    function toggleTag(output, n) {
        // NOTE: verify dispatch name if right-click toggle misbehaves
        send("dispatch toggleview," + n);
    }

    // IPC overrides / hooks
    // qs -c bar ipc call keymode set <mode>   (optional, watch covers it)
    // qs -c bar ipc call mango refresh
    IpcHandler {
        target: "keymode"
        function set(mode: string): void {
            root.setKeymode(mode);
        }
    }
    IpcHandler {
        target: "mango"
        function refresh(): void {
            root.send("get all-monitors");
        }
    }
}
