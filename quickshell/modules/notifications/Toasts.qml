import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.config
import qs.config.components
import qs.services

Scope {
    id: root
    property var toastItems: []

    Connections {
        target: Notifications
        function onPopup(notification) {
            if (root.toastItems.length >= 4)
                root.toastItems.shift().destroy();
            const toast = toastComponent.createObject(col, { notification: notification });
            if (toast)
                root.toastItems = root.toastItems.concat([toast]);
        }
    }

    PanelWindow {
        id: win
        readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
        screen: Quickshell.screens.find(s => s.name === focusedName) ?? Quickshell.screens[0]
        visible: col.children.length > 0
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:toasts"

        anchors { top: true; right: true }
        margins { top: Appearance.barHeight + 12; right: 16 }

        implicitWidth: 416
        implicitHeight: Math.min(col.implicitHeight + 24, (screen?.height ?? 1080) - Appearance.barHeight - 32)

        Column {
            id: col
            anchors.top: parent.top
            anchors.topMargin: 4
            anchors.right: parent.right
            anchors.rightMargin: 8
            width: 384
            spacing: 10
            move: Transition {
                NumberAnimation { properties: "y"; duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
            }
        }
    }

    Component {
        id: toastComponent

        GlassCard {
            id: toast
            required property var notification

            property bool entered: false
            property bool closing: false
            property real remaining: 1
            readonly property color accent: notification.urgency === NotificationUrgency.Critical ? Colors.danger : Colors.accentColor

            width: parent ? parent.width : 384
            implicitHeight: content.implicitHeight + 24
            cardRadius: Appearance.radiusLarge
            surfaceOpacity: Appearance.panelOpacity
            borderColor: notification.urgency === NotificationUrgency.Critical ? Colors.alpha(Colors.danger, 0.65) : Colors.outlineStrong
            shadowRadius: Appearance.shadowRadiusSmall
            shadowOffset: Appearance.shadowOffsetSmall

            opacity: entered && !closing ? 1 : 0
            scale: entered && !closing ? 1 : 0.94
            transform: Translate {
                x: toast.entered && !toast.closing ? 0 : 38
                Behavior on x { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
            }
            Behavior on opacity { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingStandard } }
            Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }

            Component.onCompleted: entered = true
            Component.onDestruction: root.toastItems = root.toastItems.filter(item => item !== toast)

            function close(dismissNotification) {
                if (closing) return;
                closing = true;
                if (dismissNotification && notification) notification.dismiss();
                destroyTimer.start();
            }

            function timeoutForNotification() {
                if (notification.expireTimeout > 0) return notification.expireTimeout;
                if (notification.urgency === NotificationUrgency.Critical) return 10000;
                if (notification.urgency === NotificationUrgency.Low) return 3500;
                return 6500;
            }

            NumberAnimation on remaining {
                running: toast.entered && !toast.closing && !hover.hovered && !GameMode.active
                from: toast.remaining
                to: 0
                duration: Math.max(1, toast.timeoutForNotification() * toast.remaining)
                onFinished: if (toast.remaining <= 0.001) toast.close(false)
            }

            Timer {
                interval: toast.timeoutForNotification()
                running: toast.entered && !toast.closing && !hover.hovered && GameMode.active
                onTriggered: toast.close(false)
            }

            Timer {
                id: destroyTimer
                interval: Math.max(1, Appearance.animNormal)
                onTriggered: toast.destroy()
            }

            // Accent stripe
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 12
                width: 3
                radius: 1.5
                color: toast.accent
            }

            ColumnLayout {
                id: content
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 12
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: toast.notification.appName || "Notification"
                        color: toast.accent
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 12
                        color: "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            color: closeState.hovered ? Colors.foregroundColor : Colors.textMuted
                            font.family: Appearance.iconFont
                            font.pixelSize: 12
                        }
                        StateLayer {
                            id: closeState
                            anchors.fill: parent
                            radius: 12
                            onClicked: toast.close(true)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: toast.notification.summary || ""
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSize + 1
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: toast.notification.body || ""
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    textFormat: Text.AutoText
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }

                Flow {
                    Layout.fillWidth: true
                    visible: toast.notification.actions.length > 0
                    spacing: 6
                    Repeater {
                        model: toast.notification.actions
                        Rectangle {
                            id: actPill
                            required property var modelData
                            implicitWidth: actionLabel.implicitWidth + 22
                            implicitHeight: 28
                            radius: Appearance.radiusMedium
                            color: Colors.alpha(toast.accent, 0.14)
                            border.width: 1
                            border.color: Colors.alpha(toast.accent, 0.28)
                            Text {
                                id: actionLabel
                                anchors.centerIn: parent
                                text: actPill.modelData.text || "Open"
                                color: Colors.foregroundColor
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: Font.DemiBold
                            }
                            StateLayer {
                                anchors.fill: parent
                                radius: parent.radius
                                stateColor: toast.accent
                                onClicked: {
                                    actPill.modelData.invoke();
                                    toast.close(false);
                                }
                            }
                        }
                    }
                }

                // Subtle countdown progress bar on all timed toasts (pauses on hover)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 2
                    radius: 1
                    color: Colors.surfaceRaised
                    Rectangle {
                        width: parent.width * toast.remaining
                        height: parent.height
                        radius: 1
                        color: toast.accent
                        opacity: 0.72
                    }
                }
            }

            HoverHandler { id: hover }
        }
    }
}
