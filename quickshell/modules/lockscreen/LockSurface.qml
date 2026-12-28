import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.config.components
import qs.services

Item {
    id: root

    required property LockContext context

    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property string currentUser: context.currentUser
        || Quickshell.env("QSGREET_USER")
        || (Quickshell.env("USER") === "greeter" ? "Veyra" : Quickshell.env("USER"))
        || "user"
    readonly property bool lockActive: context.locked === undefined ? true : context.locked
    readonly property string statusText: context.errorMessage
        || (context.showFailure ? "Authentication failed" : context.statusMessage)
    readonly property bool hasError: !!context.errorMessage || !!context.showFailure

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
        enabled: true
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
                    Text {
                        anchors.centerIn: parent
                        text: "󰌾"
                        color: Colors.accentColor
                        font.family: Appearance.iconFont
                        font.pixelSize: 12
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Quickshell.env("QSGREET_THEME") ? "SIGN IN" : "LOCKED SESSION"
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.2
                }
            }

            Item { Layout.fillWidth: true }

            Row {
                visible: root.battery?.isLaptopBattery ?? false
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.battery?.state === UPowerDeviceState.Charging ? "󰂄" : "󰁹"
                    color: root.battery?.state === UPowerDeviceState.Charging ? Colors.accentColor : Colors.foregroundColor
                    font.family: Appearance.iconFont
                    font.pixelSize: 14
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `${Math.round((root.battery?.percentage ?? 0) * 100)}%`
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                    font.weight: Font.Bold
                }
            }
        }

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
                borderColor: root.hasError ? Colors.danger : Colors.outlineStrong
                shadowRadius: Appearance.shadowRadiusLarge
                shadowOffset: Appearance.shadowOffsetLarge

                transform: Translate { id: shakeOffset; x: 0 }

                Connections {
                    target: root.context
                    function onFailed() { shakeAnim.restart(); }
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
                        enabled: !root.context.unlockInProgress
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
                            if (root.lockActive)
                                Qt.callLater(() => passwordInput.forceActiveFocus());
                        }

                        onTextEdited: root.context.currentText = text
                        onAccepted: root.context.tryUnlock()

                        Connections {
                            target: root.context
                            ignoreUnknownSignals: true
                            function onCurrentTextChanged() {
                                if (passwordInput.text !== root.context.currentText)
                                    passwordInput.text = root.context.currentText;
                            }
                            function onLockedChanged() {
                                if (root.lockActive)
                                    Qt.callLater(() => passwordInput.forceActiveFocus());
                            }
                            function onShouldReFocus() {
                                Qt.callLater(() => passwordInput.forceActiveFocus());
                            }
                        }

                        background: Rectangle {
                            radius: Appearance.cardRadius
                            color: Colors.surfaceSubtle
                            border.width: 1
                            border.color: root.hasError
                                ? Colors.danger
                                : (passwordInput.activeFocus ? Colors.accentOutline : Colors.outline)
                            Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34; height: 34; radius: 17
                            color: Colors.accentColor
                            Text {
                                anchors.centerIn: parent
                                text: root.context.unlockInProgress ? "󰔟" : "󰁔"
                                color: Colors.accentForeground
                                font.family: Appearance.iconFont
                                font.pixelSize: 15
                            }
                            StateLayer {
                                anchors.fill: parent
                                radius: 17
                                enabled: !root.context.unlockInProgress
                                stateColor: Colors.accentForeground
                                onClicked: passwordInput.accepted()
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.statusText.length > 0
                        text: root.statusText
                        color: root.hasError ? Colors.danger : Colors.textMuted
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                    }
                }
            }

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
                        Text {
                            anchors.centerIn: parent
                            text: "󰎆"
                            color: Colors.accentColor
                            font.family: Appearance.iconFont
                            font.pixelSize: 13
                        }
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
