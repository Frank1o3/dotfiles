import Quickshell
import Quickshell.Io
import qs.config

Scope {
    IpcHandler {
        target: "desktopApp"
        function open(appName: string): void { AppWindowState.open(appName, PanelState.focusedScreenName()); }
        function close(): void { AppWindowState.close(PanelState.focusedScreenName()); }
    }
}
