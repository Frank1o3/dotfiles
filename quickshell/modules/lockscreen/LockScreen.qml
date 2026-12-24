import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import qs.config
import qs.config.components
import qs.services

Scope {
    id: root

    property string errorMessage: ""
    property string pendingPassword: ""
    readonly property string currentUser: Quickshell.env("USER") || "user"
    readonly property UPowerDevice bat: UPower.displayDevice

    signal authFailed()

    function flushPendingPassword() {
        if (pendingPassword.length === 0 || !pam.responseRequired)
            return;

        const response = pendingPassword;
        pendingPassword = "";
        pam.respond(response);
    }

    function submitPassword(password) {
        if (!sessionLock.locked || password.length === 0 || pendingPassword.length > 0)
            return;

        errorMessage = "";
        pendingPassword = password;
        if (!pam.active && !pam.start()) {
            pendingPassword = "";
            errorMessage = "Could not start authentication";
            return;
        }

        flushPendingPassword();
    }

    Connections {
        target: OverlayState
        function onLockRequested() { sessionLock.locked = true; }
    }

    IpcHandler {
        target: "lockscreen"
        function lock(): void { sessionLock.locked = true; }
        function unlock(): void { sessionLock.locked = false; }
        function toggle(): void {
            if (sessionLock.locked) sessionLock.locked = false;
            else sessionLock.locked = true;
        }
    }

    PamContext {
        id: pam
        user: root.currentUser
        config: "login"

        onCompleted: result => {
            root.pendingPassword = "";
            if (result === PamResult.Success) {
                root.errorMessage = "";
                sessionLock.locked = false;
            } else {
                root.errorMessage = result === PamResult.Failed
                    ? "Incorrect password"
                    : `Authentication ${PamResult.toString(result).toLowerCase()}`;
                root.authFailed();
                if (result === PamResult.Failed) {
                    Qt.callLater(() => {
                        if (sessionLock.locked && !pam.active)
                            pam.start();
                    });
                }
            }
        }

        onError: err => {
            root.errorMessage = PamError.toString(err);
        }

        onPamMessage: root.flushPendingPassword()
    }

    WlSessionLock {
        id: sessionLock

        onLockedChanged: {
            if (locked) {
                root.errorMessage = "";
                root.pendingPassword = "";
                if (!pam.active && !pam.start())
                    root.errorMessage = "Could not start authentication";
            }
        }

        surface: WlSessionLockSurface {
            id: lockSurface

            SystemClock {
                id: sysClock
                precision: SystemClock.Minutes
                enabled: sessionLock.locked
            }

            Rectangle {
                anchors.fill: parent
                color: Colors.backgroundColor

                Image {
                    anchors.fill: parent
                    source: Colors.wallpaper ? `file://${Colors.wallpaper}` : ""
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.30
                    visible: Colors.wallpaper.length > 0
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Colors.alpha(Colors.backgroundColor, 0.84) }
                        GradientStop { position: 0.5; color: Colors.alpha(Colors.backgroundColor, 0.90) }
                        GradientStop { position: 1.0; color: Colors.alpha(Colors.backgroundColor, 0.96) }
                    }
                }

                // Top Status Bar
                RowLayout {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 28
                    spacing: 12

                    Row {
                        spacing: 8
                        Rectangle {
                            width: 26; height: 26; radius: 13
                            color: Colors.accentSurface
                            border.width: 1
                            border.color: Colors.accentOutline
                            Text { anchors.centerIn: parent; text: "󰌾"; color: Colors.accentColor; font.family: Appearance.iconFont; font.pixelSize: 12 }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "LOCKED SESSION"
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 1.2
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Row {
                        visible: root.bat?.isLaptopBattery ?? false
                        spacing: 6
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.bat?.state === UPowerDeviceState.Charging ? "󰂄" : "󰁹"
                            color: root.bat?.state === UPowerDeviceState.Charging ? Colors.accentColor : Colors.foregroundColor
                            font.family: Appearance.iconFont
                            font.pixelSize: 14
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${Math.round((root.bat?.percentage ?? 0) * 100)}%`
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            font.weight: Font.Bold
                        }
                    }
                }

                // Center Clock, Login Card, and Active Media Pill
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 22
                    width: Math.min(420, parent.width - 48)

                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(sysClock.date, "hh:mm")
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: 78
                            font.weight: Font.Bold
                            font.letterSpacing: -1.5
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(sysClock.date, "dddd, MMMM d")
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeLarge
                            font.weight: Font.Medium
                        }
                    }

                    GlassCard {
                        id: loginCard
                        Layout.fillWidth: true
                        implicitHeight: loginForm.implicitHeight + 44
                        cardRadius: Appearance.radiusXLarge
                        surfaceOpacity: 0.90
                        borderColor: root.errorMessage.length > 0 ? Colors.danger : Colors.outlineStrong
                        shadowRadius: Appearance.shadowRadiusLarge
                        shadowOffset: Appearance.shadowOffsetLarge

                        transform: Translate { id: shakeOffset; x: 0 }

                        Connections {
                            target: root
                            function onAuthFailed() { shakeAnim.restart(); }
                        }

                        SequentialAnimation {
                            id: shakeAnim
                            NumberAnimation { target: shakeOffset; property: "x"; to: -10; duration: 45 }
                            NumberAnimation { target: shakeOffset; property: "x"; to: 10; duration: 55 }
                            NumberAnimation { target: shakeOffset; property: "x"; to: -6; duration: 50 }
                            NumberAnimation { target: shakeOffset; property: "x"; to: 6; duration: 45 }
                            NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: 45 }
                        }

                        ColumnLayout {
                            id: loginForm
                            anchors.fill: parent
                            anchors.margins: 22
                            spacing: 14

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 10

                                Rectangle {
                                    width: 40; height: 40; radius: 20
                                    color: Colors.accentSurface
                                    border.width: 1
                                    border.color: Colors.accentOutline
                                    Text {
                                        anchors.centerIn: parent
                                        text: root.currentUser.slice(0, 1).toUpperCase()
                                        color: Colors.accentColor
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: 16
                                        font.weight: Font.Bold
                                    }
                                }

                                Text {
                                    text: root.currentUser
                                    color: Colors.foregroundColor
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeLarge
                                    font.weight: Font.DemiBold
                                }
                            }

                            TextField {
                                id: passwordInput
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                focus: sessionLock.locked
                                verticalAlignment: TextInput.AlignVCenter
                                leftPadding: 16
                                rightPadding: 48
                                color: Colors.foregroundColor
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSize + 1
                                echoMode: TextInput.Password
                                passwordCharacter: "●"
                                placeholderText: "Enter password"
                                placeholderTextColor: Colors.textDim
                                clip: true

                                Component.onCompleted: {
                                    if (sessionLock.locked)
                                        Qt.callLater(() => passwordInput.forceActiveFocus());
                                }

                                Connections {
                                    target: sessionLock
                                    function onLockedChanged() {
                                        if (sessionLock.locked)
                                            Qt.callLater(() => passwordInput.forceActiveFocus());
                                    }
                                }

                                background: Rectangle {
                                    radius: Appearance.cardRadius
                                    color: Colors.surfaceSubtle
                                    border.width: 1
                                    border.color: root.errorMessage.length > 0
                                        ? Colors.danger
                                        : (passwordInput.activeFocus ? Colors.accentOutline : Colors.outline)
                                    Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }
                                }

                                onAccepted: {
                                    root.submitPassword(passwordInput.text);
                                    passwordInput.text = "";
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 34; height: 34; radius: 17
                                    color: Colors.accentColor
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰁔"
                                        color: Colors.accentForeground
                                        font.family: Appearance.iconFont
                                        font.pixelSize: 15
                                    }
                                    StateLayer {
                                        anchors.fill: parent
                                        radius: 17
                                        stateColor: Colors.accentForeground
                                        onClicked: passwordInput.accepted()
                                    }
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                visible: root.errorMessage.length > 0
                                text: root.errorMessage
                                color: Colors.danger
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    // Active Media Pill backed by shared Media singleton
                    PanelCard {
                        Layout.alignment: Qt.AlignHCenter
                        visible: Media.hasPlayer
                        width: Math.min(360, parent.width)
                        height: 52
                        radius: 26

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 30; height: 30; radius: 15
                                color: Colors.accentSurface
                                Text { anchors.centerIn: parent; text: "󰎆"; color: Colors.accentColor; font.family: Appearance.iconFont; font.pixelSize: 13 }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: Media.title || Media.identity || "Media Playback"
                                    color: Colors.foregroundColor
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall + 1
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: Media.artist || Media.identity
                                    color: Colors.textMuted
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeXSmall
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                width: 30; height: 30; radius: 15
                                color: Colors.surfaceRaised
                                Text {
                                    anchors.centerIn: parent
                                    text: Media.activePlaying ? "󰏤" : "󰐊"
                                    color: Colors.foregroundColor
                                    font.family: Appearance.iconFont
                                    font.pixelSize: 12
                                }
                                StateLayer { anchors.fill: parent; radius: 15; onClicked: Media.togglePlaying() }
                            }
                        }
                    }
                }
            }
        }
    }
}
