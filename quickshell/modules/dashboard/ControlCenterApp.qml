import Quickshell
import Quickshell.Io
import qs.config

Scope {
    id: root

    function show(page) {
        PanelState.openToPage(PanelState.focusedScreenName(), page || "home");
    }

    IpcHandler {
        target: "dashboard"
        function toggle(): void { PanelState.toggle(PanelState.focusedScreenName(), "home"); }
        function open(): void { PanelState.openToPage(PanelState.focusedScreenName(), "home"); }
        function openPage(page: string): void { root.show(page); }
        function close(): void { PanelState.close(PanelState.focusedScreenName()); }
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void {
            const screenName = PanelState.focusedScreenName();
            if (PanelState.isOpen(screenName) && PanelState.pageFor(screenName) === "notifications")
                PanelState.close(screenName);
            else
                PanelState.openToPage(screenName, "notifications");
        }
        function open(): void { root.show("notifications"); }
        function close(): void { PanelState.close(PanelState.focusedScreenName()); }
    }
}
