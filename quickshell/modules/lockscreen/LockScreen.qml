import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config

Scope {
    id: root

    Connections {
        target: OverlayState
        function onLockRequested() { sessionLock.locked = true; }
    }

    IpcHandler {
        target: "lockscreen"
        function lock(): void { sessionLock.locked = true; }
        function unlock(): void { sessionLock.locked = false; }
        function toggle(): void { sessionLock.locked = !sessionLock.locked; }
    }

    LockContext {
        id: lockContext
        onUnlocked: sessionLock.locked = false
    }

    WlSessionLock {
        id: sessionLock

        onLockedChanged: {
            if (locked)
                lockContext.beginLock();
            else
                lockContext.endLock();
        }

        surface: WlSessionLockSurface {
            LockSurface {
                anchors.fill: parent
                context: lockContext
            }
        }
    }
}
