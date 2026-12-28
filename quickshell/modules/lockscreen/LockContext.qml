import QtQuick
import Quickshell
import Quickshell.Services.Pam

Scope {
    id: root

    enum ActionEnum {
        Unlock = 0,
        Poweroff = 1,
        Reboot = 2
    }

    readonly property string currentUser: Quickshell.env("USER") || "user"
    property string currentText: ""
    property string errorMessage: ""
    property bool unlockInProgress: false
    property int targetAction: LockContext.ActionEnum.Unlock
    property bool locked: false

    readonly property bool showFailure: errorMessage.length > 0
    readonly property string statusMessage: unlockInProgress ? "Checking password…" : ""

    property string pendingPassword: ""

    signal unlocked(var targetAction)
    signal failed()
    signal shouldReFocus()

    function beginLock() {
        locked = true;
        currentText = "";
        pendingPassword = "";
        errorMessage = "";
        unlockInProgress = false;

        if (!pam.active && !pam.start())
            errorMessage = "Could not start authentication";
    }

    function endLock() {
        locked = false;
        currentText = "";
        pendingPassword = "";
        unlockInProgress = false;
        resetTargetAction();
    }

    function tryUnlock() {
        if (!locked || currentText.length === 0 || pendingPassword.length > 0)
            return;

        errorMessage = "";
        pendingPassword = currentText;
        currentText = "";
        unlockInProgress = true;

        if (!pam.active && !pam.start()) {
            pendingPassword = "";
            unlockInProgress = false;
            errorMessage = "Could not start authentication";
            failed();
            shouldReFocus();
            return;
        }

        flushPendingPassword();
    }

    function flushPendingPassword() {
        if (pendingPassword.length === 0 || !pam.responseRequired)
            return;

        const response = pendingPassword;
        pendingPassword = "";
        pam.respond(response);
    }

    function clearText() {
        currentText = "";
    }

    function resetClearTimer() {}

    function resetTargetAction() {
        targetAction = LockContext.ActionEnum.Unlock;
    }

    PamContext {
        id: pam
        user: root.currentUser
        config: "login"

        onCompleted: result => {
            root.pendingPassword = "";
            root.unlockInProgress = false;
            if (result === PamResult.Success) {
                root.errorMessage = "";
                const action = root.targetAction;
                root.endLock();
                root.unlocked(action);
            } else {
                root.errorMessage = result === PamResult.Failed
                    ? "Incorrect password"
                    : `Authentication ${PamResult.toString(result).toLowerCase()}`;
                root.failed();
                root.shouldReFocus();
                if (result === PamResult.Failed) {
                    Qt.callLater(() => {
                        if (root.locked && !pam.active)
                            pam.start();
                    });
                }
            }
        }

        onError: err => {
            root.pendingPassword = "";
            root.unlockInProgress = false;
            root.errorMessage = PamError.toString(err);
            root.failed();
            root.shouldReFocus();
        }

        onPamMessage: root.flushPendingPassword()
    }
}
