pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // config
    readonly property var quickSteps: [5, 10, 15, 25, 45, 60]
    readonly property var snoozeSteps: [5, 10, 15, 30, 60]
    // Heads-up ("pre-reminder"): fires `lead` minutes before the deadline.
    // 0 = off. defaultLeadMin is preselected in the prompt and used by
    // `ipc call reminder set`.
    readonly property var leadSteps: [0, 1, 2, 5, 10, 15, 30, 60]
    property int defaultLeadMin: 5
    property bool playSound: true
    property string soundFile: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
    property bool playPreSound: true
    property string preSoundFile: "/usr/share/sounds/freedesktop/stereo/bell.oga"
    property bool persist: true

    // state
    // items: [{ id: int, deadline: epoch ms, label: string, firing: bool,
    //           lead: ms (0 = no heads-up),
    //           preAt: epoch ms of pending heads-up (0 = none / done),
    //           preFiring: bool (heads-up showing, main still armed),
    //           missed: bool (deadline passed while the shell was down,
    //                         e.g. across a reboot; set by restore()) }]
    // NEVER mutate in place - a var property only signals on reassignment.
    // The main reminder is independent of the heads-up: dismissing or
    // snoozing the heads-up never touches `deadline`.
    property var items: []
    property int nextId: 1
    property bool promptOpen: false
    property double now: Date.now()

    readonly property int maxItems: Theme.maxReminders
    readonly property int count: items.length
    readonly property bool full: items.length >= maxItems
    readonly property bool active: items.length > 0

    readonly property var firingItems: items.filter(i => i.firing)
    readonly property bool anyFiring: firingItems.length > 0
    readonly property var firstFiring: firingItems.length > 0 ? firingItems[0] : null
    readonly property var armedItems: items.filter(i => !i.firing)

    readonly property var preFiringItems: items.filter(i => !i.firing && i.preFiring)
    readonly property bool anyPreFiring: preFiringItems.length > 0

    // What the alert window shows: main alarms take priority over heads-ups.
    readonly property var alertItem: firstFiring
                                     || (anyPreFiring ? preFiringItems[0] : null)
    readonly property bool alertIsPre: alertItem !== null && !alertItem.firing
    readonly property bool anyAlert: alertItem !== null
    readonly property int alertCount: firingItems.length + preFiringItems.length

    // firing first, then heads-up showing, then soonest deadline
    readonly property var sorted: items.slice().sort(function (a, b) {
        if (a.firing !== b.firing) return a.firing ? -1 : 1;
        if (a.preFiring !== b.preFiring) return a.preFiring ? -1 : 1;
        return a.deadline - b.deadline;
    })

    readonly property var nextItem: {
        let best = null;
        for (const i of items)
            if (!i.firing && (best === null || i.deadline < best.deadline))
                best = i;
        return best;
    }

    signal fired(int id)
    signal preFired(int id)

    // Wall-clock comparison, not accumulated ticks: correct across suspend.
    Timer {
        interval: 500
        repeat: true
        running: root.armedItems.length > 0
        onTriggered: {
            root.now = Date.now();
            let main = false, pre = false;
            const a = root.items.slice();
            for (let n = 0; n < a.length; n++) {
                const i = a[n];
                if (i.firing) continue;
                if (i.deadline <= root.now) {
                    // Main deadline always fires, whatever the heads-up state.
                    a[n] = root.patch(i, { firing: true, preFiring: false, preAt: 0,
                                           missed: false });
                    main = true;
                    root.fired(i.id);
                } else if (!i.preFiring && i.preAt > 0 && i.preAt <= root.now) {
                    a[n] = root.patch(i, { preFiring: true, preAt: 0 });
                    pre = true;
                    root.preFired(i.id);
                }
            }
            if (main || pre) {
                root.items = a;
                root.save();
                if (main && root.playSound)
                    sound.running = true;
                else if (pre && root.playPreSound)
                    preSound.running = true;
            }
        }
    }

    // API
    function patch(i, p) { return Object.assign({}, i, p); }

    // Heads-up time for a deadline, or 0 when off or already too late
    // (lead >= time remaining: an instant heads-up is just noise).
    function preTime(deadline, lead) {
        if (!(lead > 0)) return 0;
        const p = deadline - lead;
        return p > Date.now() ? p : 0;
    }

    // leadMs: undefined -> defaultLeadMin, 0 -> no heads-up.
    function add(epoch, label, leadMs) {
        if (!epoch || epoch <= Date.now()) return false;
        if (items.length >= maxItems) return false;
        const lead = leadMs === undefined || leadMs === null
                   ? defaultLeadMin * 60000 : Math.max(0, leadMs);
        items = items.concat([{ id: nextId++, deadline: epoch,
                                label: label || "", firing: false,
                                lead: lead, preAt: preTime(epoch, lead),
                                preFiring: false, missed: false }]);
        save();
        return true;
    }

    function addIn(ms, label, leadMs) {
        return add(Date.now() + ms, label, leadMs);
    }

    function remove(id) {
        items = items.filter(i => i.id !== id);
        save();
    }

    function extend(id, ms) {
        // Armed: push the deadline out and re-arm the heads-up against the
        // new deadline. Firing: restart from now, no heads-up for a snooze.
        items = items.map(function (i) {
            if (i.id !== id) return i;
            const deadline = (i.firing ? Date.now() : i.deadline) + ms;
            return patch(i, { deadline: deadline,
                              firing: false,
                              preFiring: false,
                              missed: false,
                              preAt: i.firing ? 0 : preTime(deadline, i.lead) });
        });
        now = Date.now();
        save();
    }

    // Heads-up acknowledged. The main reminder stays armed.
    function dismissPre(id) {
        items = items.map(i => i.id !== id ? i
                               : patch(i, { preFiring: false, preAt: 0 }));
        save();
    }

    // Show the heads-up again in `ms`. Never moves the deadline; if the
    // snooze would land at or past it, the heads-up is just dropped.
    function snoozePre(id, ms) {
        const t = Date.now() + ms;
        items = items.map(i => i.id !== id ? i
                               : patch(i, { preFiring: false,
                                            preAt: t < i.deadline ? t : 0 }));
        now = Date.now();
        save();
    }

    function clear() {
        items = [];
        save();
    }

    function get(id) {
        for (const i of items) if (i.id === id) return i;
        return null;
    }

    // parsing
    // Clock time: bare digits or a separator. 9 / 10 -> 10:00, 930 -> 9:30,
    //             1000 -> 10:00, 10:00, 10.00. Next occurrence, today or tomorrow.
    // Duration:   requires a unit. 30m, 45m, 1h10m, 2h 30m, 45s, 1d.
    function parseSpec(spec) {
        if (spec === undefined || spec === null) return null;
        let s = String(spec).trim().toLowerCase().replace(/^at\s+/, "");
        if (s === "") return null;

        let h = -1;
        let mi = 0;

        const sep = s.match(/^(\d{1,2})[:.](\d{2})$/);
        if (sep) {
            h = parseInt(sep[1], 10);
            mi = parseInt(sep[2], 10);
        } else if (/^\d{1,4}$/.test(s)) {
            if (s.length <= 2) {
                h = parseInt(s, 10);          // "9" / "10" -> on the hour
            } else {
                h = parseInt(s.slice(0, s.length - 2), 10);
                mi = parseInt(s.slice(-2), 10);
            }
        }

        if (h >= 0) {
            if (h > 23 || mi > 59) return null;
            const d = new Date();
            d.setHours(h, mi, 0, 0);
            if (d.getTime() <= Date.now())
                d.setDate(d.getDate() + 1);
            return { epoch: d.getTime(), absolute: true };
        }

        const total = parseDuration(s);
        return total > 0 ? { epoch: Date.now() + total, absolute: false } : null;
    }

    // "30m", "1h10m", "2h 30m", "45s" -> ms. Unit required. -1 if unparsed.
    function parseDuration(spec) {
        const compact = String(spec).trim().toLowerCase().replace(/\s+/g, "");
        if (!/^(\d+(?:\.\d+)?[dhms])+$/.test(compact)) return -1;
        const unit = { d: 86400000, h: 3600000, m: 60000, s: 1000 };
        const re = /(\d+(?:\.\d+)?)([dhms])/g;
        let total = 0, m;
        while ((m = re.exec(compact)) !== null)
            total += parseFloat(m[1]) * unit[m[2]];
        return total;
    }

    // Heads-up spec for IPC: "off" / "none" / "0" -> 0, else a duration.
    function parseLead(spec) {
        const s = String(spec).trim().toLowerCase();
        if (s === "") return defaultLeadMin * 60000;
        if (s === "off" || s === "none" || s === "no" || s === "0") return 0;
        return parseDuration(s);
    }

    // formatting
    function pad(n) { return n < 10 ? "0" + n : "" + n; }

    function fmtRemaining(ms) {
        const t = Math.max(0, Math.ceil(ms / 1000));
        const h = Math.floor(t / 3600);
        const m = Math.floor((t % 3600) / 60);
        const s = t % 60;
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : pad(m) + ":" + pad(s);
    }

    function fmtClock(epoch) {
        const d = new Date(epoch);
        return pad(d.getHours()) + ":" + pad(d.getMinutes());
    }

    // "14:30" today, "Mon 14:30" within the last week, else "2026-11-20 14:30"
    function fmtDue(epoch) {
        const d = new Date(epoch), t = new Date();
        if (d.toDateString() === t.toDateString())
            return fmtClock(epoch);
        if (t - d < 6 * 86400000)
            return Qt.formatDateTime(d, "ddd HH:mm");
        return Qt.formatDateTime(d, "yyyy-MM-dd HH:mm");
    }

    // 0 -> "off", 300000 -> "5m", 3600000 -> "1h", 5400000 -> "1h30m"
    function fmtLead(ms) {
        if (!(ms > 0)) return "off";
        const m = Math.round(ms / 60000);
        if (m < 60) return m + "m";
        return Math.floor(m / 60) + "h" + (m % 60 ? (m % 60) + "m" : "");
    }

    function describe(item) {
        let head;
        if (item.firing)
            head = "time's up";
        else {
            head = fmtRemaining(item.deadline - now) + " left, at " + fmtClock(item.deadline);
            if (item.preFiring)
                head = "heads-up: " + head;
            else if (item.preAt > 0)
                head += ", heads-up " + fmtClock(item.preAt);
        }
        return item.label ? head + " - " + item.label : head;
    }

    // Prompt list: time + state, no label / heads-up (the row shows the
    // label separately, in front). "14:30  25:00 left" / "14:30  time's up"
    function rowInfo(item) {
        return fmtClock(item.deadline) + "  "
               + (item.firing ? "time's up" : fmtRemaining(item.deadline - now) + " left");
    }

    function status() {
        if (items.length === 0) return "idle";
        return sorted.map(describe).join("\n");
    }

    Process {
        id: sound
        command: ["pw-play", root.soundFile]
    }

    Process {
        id: preSound
        command: ["pw-play", root.preSoundFile]
    }

    // persistence
    // Survives reboots: per-shell state dir, usually
    // ~/.local/state/quickshell/by-shell/<shell-id>/reminders.json
    // (FileView creates missing parent directories on write).
    FileView {
        id: stateFile
        path: Quickshell.statePath("reminders.json")
        blockLoading: true
        printErrors: false
        atomicWrites: true
        onSaveFailed: err => console.warn("[reminder] save failed:", err)
    }

    // Pre-reboot-persistence location (tmpfs, wiped on reboot). Read once
    // on startup if the new file is empty, so an upgrade keeps the
    // reminders set at the time; never written.
    FileView {
        id: legacyFile
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-reminder.json"
        blockLoading: true
        printErrors: false
    }

    function save() {
        if (!persist) return;
        stateFile.setText(JSON.stringify({ items: items, nextId: nextId }));
    }

    function restore() {
        if (!persist) return;
        try {
            let raw = stateFile.text();
            let migrated = false;
            if (!raw) {
                raw = legacyFile.text();
                migrated = !!raw;
            }
            if (!raw) return;
            const st = JSON.parse(raw);
            if (!st.items || !Array.isArray(st.items)) return;
            const t = Date.now();
            items = st.items.slice(0, maxItems).map(function (i) {
                // Elapsed while the shell was down (restart, reboot) ->
                // surface as firing, flagged missed. Heads-up elapsed but
                // deadline still ahead -> show heads-up.
                // Old state files without lead/preAt: no heads-up.
                const wasFiring = !!i.firing;
                const firing = wasFiring || i.deadline <= t;
                const preAt = typeof i.preAt === "number" ? i.preAt : 0;
                const preFiring = !firing && (!!i.preFiring || (preAt > 0 && preAt <= t));
                return { id: i.id, deadline: i.deadline, label: i.label || "",
                         firing: firing,
                         lead: typeof i.lead === "number" ? i.lead : 0,
                         preAt: firing || preFiring ? 0 : preAt,
                         preFiring: preFiring,
                         missed: wasFiring ? !!i.missed : firing };
            });
            nextId = st.nextId || (items.length + 1);
            now = t;
            if (migrated) save();
        } catch (e) {
            console.warn("[reminder] restore failed:", e);
            items = [];
        }
    }

    Component.onCompleted: restore()
}
