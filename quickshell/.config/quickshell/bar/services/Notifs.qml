pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import ".." as Root

// Notification daemon. Owns org.freedesktop.Notifications -- no other
// notification daemon may run or registration fails silently.
//
// Model: a notification stays *tracked* (alive, actions usable) until
// something dismisses it. Popup timeout only hides the popup; the
// notification remains in the center. Closing (user X,
// clear-all, app close, or another process) removes it everywhere.
// Transient notifications skip the center and are expired after their
// popup times out.
//
// IPC:
//   qs -c bar ipc call notifs toggleCenter
//   qs -c bar ipc call notifs toggleDnd
//   qs -c bar ipc call notifs clear
//   qs -c bar ipc call notifs showCenter|hideCenter   (idempotent)
//   qs -c bar ipc call notifs isCenterOpen   -> true|false
//   qs -c bar ipc call notifs setDnd true|false
//   qs -c bar ipc call notifs showDnd        (OSD only, no change)
//   qs -c bar ipc call notifs isDnd          -> true|false
//   qs -c bar ipc call notifs status         -> JSON
//   qs -c bar ipc call notifs copyLatest     (newest summary + body)
// State changes are silent; chain showDnd for on-screen feedback. It
// uses the OSD, not a notification (DND would suppress that).
//
// Clipboard: copy() puts "summary\nbody" (markup stripped) on the
// Wayland clipboard via wl-copy (wl-clipboard). Quickshell's own
// clipboardText is not used: Wayland only accepts a selection from a
// client holding keyboard focus, and popups never take it. Success
// emits copyFinished(key, true) (cards flash a check mark); failure
// also shows an OSD with the reason.
//
// Urgent tracking: a critical notification arriving (or being replaced)
// while DND is on and the center is closed is recorded in unseenUrgent.
// Opening the center acknowledges all of them; closing a notification
// acknowledges that one. Drives the bar widget's red state.
Singleton {
    id: root

    // Wrapper: { key, n (Notification), time (Date), syncTag }
    // Display fields are read live from .n -- entries never outlive it.
    property var popups: []    // newest first
    property var history: []   // newest first, tracked notifications only
    property bool dnd: false
    property bool centerOpen: false
    property var unseenUrgent: []   // wrapper keys
    readonly property bool urgentPending: unseenUrgent.length > 0
    property int _nextKey: 1
    readonly property int maxHistory: 100

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        // Advertise no markup -> spec-compliant clients send plain text.
        // Residual tags are stripped in NotificationCard.
        bodyMarkupSupported: false
        imageSupported: true
        onNotification: n => root.ingest(n)
    }

    function ingest(n) {
        n.tracked = true;

        const syncTag = String(
            (n.hints && n.hints["x-canonical-private-synchronous"]) ?? "");
        const w = { key: root._nextKey++, n: n, time: new Date(),
                    syncTag: syncTag };

        n.closed.connect(() => root._onClosed(w));
        // replaces_id updates the object in place without a new
        // notification signal; re-surface the popup when that happens.
        n.summaryChanged.connect(() => root._bump(w));
        n.bodyChanged.connect(() => root._bump(w));

        // x-canonical-private-synchronous: replace same-tag entries.
        // Stale ones are dismissed *later* to avoid reentrancy while
        // the lists are being reassigned (_onClosed is idempotent).
        const sameTag = x => syncTag !== "" && x.syncTag === syncTag
                             && x.key !== w.key;
        const stale = root.history.filter(sameTag)
            .concat(root.popups.filter(x => sameTag(x) && x.n.transient));

        let p = root.popups.filter(x => !sameTag(x));
        if (!root.dnd)
            p = [w].concat(p);
        root.popups = p;

        if (root.dnd) {
            root._markIfUrgent(w);
            // Transient + DND: never shown, never in the center. Expire
            // it so the tracked object doesn't linger until the app quits.
            if (n.transient)
                Qt.callLater(() => n.expire());
        }

        if (!n.transient) {
            let h = [w].concat(root.history.filter(x => !sameTag(x)));
            if (h.length > root.maxHistory) {
                stale.push(...h.slice(root.maxHistory));
                h = h.slice(0, root.maxHistory);
            }
            root.history = h;
        }

        for (const oldW of stale)
            Qt.callLater(() => oldW.n.dismiss());
    }

    // Re-show an updated (replaced) notification's popup.
    function _bump(w) {
        if (root.dnd) {
            root._markIfUrgent(w);
            return;
        }
        // Re-add at front; delegate recreation restarts its timer.
        root.popups = [w].concat(root.popups.filter(x => x.key !== w.key));
    }

    function _onClosed(w) {
        root.popups  = root.popups.filter(x => x.key !== w.key);
        root.history = root.history.filter(x => x.key !== w.key);
        if (root.unseenUrgent.includes(w.key))
            root.unseenUrgent = root.unseenUrgent.filter(k => k !== w.key);
    }

    // Center already visible -> the user sees it land, nothing to flag.
    function _markIfUrgent(w) {
        if (root.centerOpen || w.n.transient
            || w.n.urgency !== NotificationUrgency.Critical
            || root.unseenUrgent.includes(w.key))
            return;
        root.unseenUrgent = root.unseenUrgent.concat([w.key]);
    }

    onCenterOpenChanged: {
        if (root.centerOpen)
            root.unseenUrgent = [];
    }

    function setDnd(on) {
        root.dnd = on;
        if (on)
            root.popups = [];
    }

    function toggleDnd() {
        root.setDnd(!root.dnd);
    }

    function toggleCenter() {
        root.centerOpen = !root.centerOpen;
    }

    function showDndOsd() {
        Osd.showText("Do Not Disturb", root.dnd ? "on" : "off",
                     root.dnd ? Root.Theme.focused : Root.Theme.fg);
    }

    // Popup timed out: hide popup only, keep tracked (center keeps it).
    function hidePopup(key) {
        const w = root.popups.find(x => x.key === key);
        root.popups = root.popups.filter(x => x.key !== key);
        if (w !== undefined && w.n.transient)
            w.n.expire();
    }

    function popupTimeout(n) {
        if (n.expireTimeout > 0)
            return n.expireTimeout;
        switch (n.urgency) {
        case NotificationUrgency.Low:      return Root.Theme.notifTimeoutLow;
        case NotificationUrgency.Critical: return 0;   // never
        default:                           return Root.Theme.notifTimeout;
        }
    }

    function clearAll() {
        for (const w of root.history.slice())
            w.n.dismiss();
        for (const w of root.popups.slice())
            w.n.dismiss();
    }

    // text / clipboard

    // Plain text from a summary/body. Markup is not advertised, but
    // some clients send it anyway. <br> becomes a newline; &amp; is
    // decoded last so "&amp;lt;" stays "&lt;".
    function stripMarkup(s) {
        const cp = c => (c >= 0 && c <= 0x10FFFF) ? String.fromCodePoint(c) : "";
        return String(s ?? "")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<[^>]*>/g, "")
            .replace(/&#x([0-9a-f]+);/gi, (m, h) => cp(parseInt(h, 16)))
            .replace(/&#([0-9]+);/g, (m, d) => cp(parseInt(d, 10)))
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"").replace(/&apos;/g, "'")
            .replace(/&amp;/g, "&");
    }

    // "summary\nbody"; either part may be empty, "" if both are.
    function copyPayload(n) {
        if (n === null || n === undefined)
            return "";
        return [root.stripMarkup(n.summary).trim(),
                root.stripMarkup(n.body).trim()]
            .filter(x => x !== "").join("\n");
    }

    signal copyFinished(int key, bool ok)

    // One Process per copy, so a second click while one is in flight
    // neither kills nor misreports the first. wl-copy forks to serve
    // the selection and its parent exits right away; its stdio goes to
    // /dev/null so the forked child holds no pipe of ours. The text is
    // passed as $1 (no shell quoting); argv caps it at ~128 KiB.
    Component {
        id: clipProc
        Process {
            property int key: -1
            onExited: (exitCode, exitStatus) => {
                root._copyDone(key, exitCode);
                destroy();
            }
        }
    }

    function copy(w) {
        if (w === null || w === undefined || w.n === null)
            return;
        const text = root.copyPayload(w.n);
        if (text === "")
            return;
        const p = clipProc.createObject(root, {
            key: w.key,
            command: ["sh", "-c",
                      "command -v wl-copy >/dev/null 2>&1 || exit 127; "
                      + "exec wl-copy -- \"$1\" </dev/null >/dev/null 2>&1",
                      "sh", text]
        });
        if (p === null) {
            root._copyDone(w.key, -1);
            return;
        }
        p.running = true;
    }

    function _copyDone(key, exitCode) {
        const ok = exitCode === 0;
        root.copyFinished(key, ok);
        if (!ok)
            Osd.showText("Copy failed",
                         exitCode === 127 ? "wl-copy not found"
                                          : "wl-copy exit " + exitCode,
                         Root.Theme.red);
    }

    // Newest center entry, else newest popup (transient ones only
    // live there).
    function copyLatest() {
        const w = root.history.length > 0 ? root.history[0]
                : root.popups.length > 0  ? root.popups[0]
                : null;
        root.copy(w);
    }

    IpcHandler {
        target: "notifs"

        function toggleCenter(): void {
            root.toggleCenter();
        }
        function showCenter(): void {
            root.centerOpen = true;
        }
        function hideCenter(): void {
            root.centerOpen = false;
        }
        function isCenterOpen(): bool {
            return root.centerOpen;
        }
        function toggleDnd(): void {
            root.toggleDnd();
        }
        function setDnd(on: bool): void {
            root.setDnd(on);
        }
        function showDnd(): void {
            root.showDndOsd();
        }
        function isDnd(): bool {
            return root.dnd;
        }
        function status(): string {
            return JSON.stringify({
                dnd: root.dnd,
                count: root.history.length,
                urgentUnseen: root.unseenUrgent.length,
                centerOpen: root.centerOpen
            });
        }
        function clear(): void {
            root.clearAll();
        }
        function copyLatest(): void {
            root.copyLatest();
        }
    }
}
