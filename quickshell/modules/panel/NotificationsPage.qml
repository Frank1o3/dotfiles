import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.config
import qs.config.components
import qs.services

ColumnLayout {
    id: root
    spacing: 12

    readonly property var notifications: Notifications.list ? Notifications.list.values : []
    readonly property int count: notifications.length

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Item { Layout.fillWidth: true }

        GlassButton {
            icon: Notifications.dnd ? "󰂛" : "󰂚"
            text: Notifications.dnd ? "Muted (DND)" : "Do Not Disturb"
            accent: Notifications.dnd
            onClicked: Notifications.toggleDnd()
        }

        GlassButton {
            visible: root.count > 0
            icon: "󰅖"
            text: "Clear All"
            danger: true
            onClicked: Notifications.clearAll()
        }
    }

    // Empty state
    PanelCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.count === 0

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 64
                height: 64
                radius: 32
                color: Colors.accentSurface
                border.width: 1
                border.color: Colors.accentOutline

                Text {
                    anchors.centerIn: parent
                    text: Notifications.dnd ? "󰂛" : "󰂚"
                    color: Colors.accentColor
                    font.family: Appearance.iconFont
                    font.pixelSize: 28
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Notifications.dnd ? "Do Not Disturb is Active" : "All Caught Up"
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeLarge
                    font.weight: Font.Bold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Notifications.dnd
                        ? "Notification alerts are silenced."
                        : "New notifications from your apps will appear here."
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }
        }
    }

    // Notification List with smooth transitions
    ListView {
        id: notifList
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.count > 0
        clip: true
        spacing: 8
        model: root.notifications

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Appearance.animFast }
                NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: Appearance.animFast }
                NumberAnimation { property: "x"; to: 32; duration: Appearance.animFast; easing.type: Appearance.easingExit }
            }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
        }

        delegate: Rectangle {
            id: itemCard
            required property var modelData
            required property int index

            readonly property color accentColor: modelData.urgency === NotificationUrgency.Critical
                ? Colors.danger
                : Colors.accentColor

            width: notifList.width
            implicitHeight: itemContent.implicitHeight + 20
            radius: Appearance.cardRadius
            color: itemHover.hovered ? Colors.surfaceHover : Colors.surfaceSubtle
            border.width: 1
            border.color: modelData.urgency === NotificationUrgency.Critical
                ? Colors.alpha(Colors.danger, 0.55)
                : (itemHover.hovered ? Colors.outlineStrong : Colors.outline)

            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

            // Urgency accent bar
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 8
                width: 3
                radius: 1.5
                color: itemCard.accentColor
            }

            ColumnLayout {
                id: itemContent
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 12
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: itemCard.modelData.appName || "System"
                        color: itemCard.accentColor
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
                            color: dismissState.hovered ? Colors.foregroundColor : Colors.textMuted
                            font.family: Appearance.iconFont
                            font.pixelSize: 12
                        }

                        StateLayer {
                            id: dismissState
                            anchors.fill: parent
                            radius: 12
                            onClicked: Notifications.dismiss(itemCard.modelData)
                        }
                    }
                }

                Text {
                    visible: text.length > 0
                    Layout.fillWidth: true
                    text: itemCard.modelData.summary || ""
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    visible: text.length > 0
                    Layout.fillWidth: true
                    text: itemCard.modelData.body || ""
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
                    visible: itemCard.modelData.actions && itemCard.modelData.actions.length > 0
                    spacing: 6

                    Repeater {
                        model: itemCard.modelData.actions

                        Rectangle {
                            id: actBtn
                            required property var modelData
                            implicitWidth: actText.implicitWidth + 20
                            implicitHeight: 26
                            radius: Appearance.radiusMedium
                            color: Colors.alpha(itemCard.accentColor, 0.14)
                            border.width: 1
                            border.color: Colors.alpha(itemCard.accentColor, 0.28)

                            Text {
                                id: actText
                                anchors.centerIn: parent
                                text: actBtn.modelData.text || "Open"
                                color: Colors.foregroundColor
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: Font.DemiBold
                            }

                            StateLayer {
                                anchors.fill: parent
                                radius: parent.radius
                                stateColor: itemCard.accentColor
                                onClicked: {
                                    actBtn.modelData.invoke();
                                    Notifications.dismiss(itemCard.modelData);
                                }
                            }
                        }
                    }
                }
            }

            HoverHandler { id: itemHover }
        }
    }
}
