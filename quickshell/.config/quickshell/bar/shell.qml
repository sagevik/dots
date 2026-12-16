//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import "services" as Services
import "modules"

ShellRoot {
    id: root

    // Bar visibility toggle:
    //   qs -c bar ipc call bar toggle
    // Hiding unmaps the layer surfaces and releases the exclusive
    // zones; the process (notifications, OSD, center) keeps running.
    property bool barsVisible: true

    IpcHandler {
        target: "bar"
        function toggle(): void {
            root.barsVisible = !root.barsVisible;
        }
        function show(): void { root.barsVisible = true; }
        function hide(): void { root.barsVisible = false; }
    }

    // Notification popups / OSD / center follow the focused output.
    readonly property var activeScreen: {
        void Services.Mango.rev;
        for (const s of Quickshell.screens)
            if (Services.Mango.st(s.name).active)
                return s;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    // One bar per connected output. Outputs appearing/disappearing
    // (kanshi, lid events) are handled reactively by Variants.
    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
            visible: root.barsVisible
        }
    }

    NotificationPopups { screen: root.activeScreen }
    NotificationCenter { screen: root.activeScreen }
    OsdPopup { screen: root.activeScreen }

    // Force-instantiate service singletons at startup so watchers run
    // even before any widget references them.
    Component.onCompleted: {
        Services.Mango.keymode;
        Services.Updates.count;
        Services.PowerProfiles.profile;
        Services.CpuStat.usage;
        Services.Notifs.dnd;
        Services.Osd.shown;
        Reminder.count;          // restores persisted reminders from disk
    }

    // Reminders:
    //   qs -c bar ipc call reminder open
    //   qs -c bar ipc call reminder set 20m "tea"           (default heads-up)
    //   qs -c bar ipc call reminder setLead 1430 "standup" 10m   (off = none)
    //   qs -c bar ipc call reminder extend 10m      (acts on the soonest)
    //   qs -c bar ipc call reminder cancel          (clears all)
    IpcHandler {
        target: "reminder"

        function open(): void {
            Reminder.promptOpen = true;
        }

        function set(spec: string, label: string): string {
            const r = Reminder.parseSpec(spec);
            if (!r) return "unparsed: " + spec;
            if (!Reminder.add(r.epoch, label))
                return "limit reached (" + Reminder.maxItems + ")";
            return "armed for " + Reminder.fmtClock(r.epoch);
        }

        function setLead(spec: string, label: string, lead: string): string {
            const r = Reminder.parseSpec(spec);
            if (!r) return "unparsed: " + spec;
            const l = Reminder.parseLead(lead);
            if (l < 0) return "unparsed heads-up: " + lead;
            if (!Reminder.add(r.epoch, label, l))
                return "limit reached (" + Reminder.maxItems + ")";
            const pre = Reminder.preTime(r.epoch, l);
            return "armed for " + Reminder.fmtClock(r.epoch)
                   + (pre > 0 ? ", heads-up " + Reminder.fmtClock(pre)
                      : l > 0 ? ", heads-up skipped (too close)" : "");
        }

        function extend(spec: string): string {
            const r = Reminder.parseSpec(spec);
            if (!r || r.absolute) return "need a duration";
            const target = Reminder.firstFiring || Reminder.nextItem;
            if (!target) return "nothing armed";
            Reminder.extend(target.id, r.epoch - Date.now());
            return Reminder.status();
        }

        function cancel(): void { Reminder.clear(); }
        function status(): string { return Reminder.status(); }
    }

    LazyLoader {
        active: Reminder.promptOpen
        component: Component { ReminderPrompt {} }
    }

    LazyLoader {
        active: Reminder.anyAlert
        component: Component { ReminderAlert {} }
    }
}
