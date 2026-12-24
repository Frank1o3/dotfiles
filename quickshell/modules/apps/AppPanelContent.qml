import QtQuick
import QtQuick.Layouts
import qs.config
import qs.config.components
import qs.modules.panel

Item {
    id: root

    property string appName: ""
    property string screenName: ""
    readonly property var appInfo: AppRegistry.get(appName)

    implicitWidth: appInfo?.width ?? 680
    implicitHeight: appInfo?.height ?? 420

    function pageFor(name) {
        switch (name) {
        case "displays": return displaysPage;
        case "wifi": return wifiPage;
        case "bluetooth": return bluetoothPage;
        case "system": return systemPage;
        case "settings": return settingsPage;
        default: return null;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: Appearance.radiusLarge
                color: Colors.accentSurface
                border.width: 1
                border.color: Colors.accentOutline

                Text {
                    anchors.centerIn: parent
                    text: root.appInfo?.icon ?? "󰒓"
                    color: Colors.accentColor
                    font.family: Appearance.iconFont
                    font.pixelSize: 21
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: root.appInfo?.title ?? "Veyra"
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeTitle
                    font.weight: Font.Bold
                }

                Text {
                    Layout.fillWidth: true
                    text: root.appInfo?.subtitle ?? "Desktop controls"
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            GlassButton {
                text: "Close"
                icon: "󰅖"
                onClicked: AppWindowState.close(root.screenName)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Colors.divider
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Loader {
                anchors.fill: parent
                sourceComponent: root.pageFor(root.appName)
            }
        }
    }

    Component { id: displaysPage; BrightnessPage {} }
    Component { id: wifiPage; WifiPage { screenName: root.screenName } }
    Component { id: bluetoothPage; BluetoothPage {} }
    Component { id: systemPage; SystemPage {} }
    Component {
        id: settingsPage
        SettingsPage {
            onNavigate: page => AppWindowState.open(page, root.screenName, AppWindowState.anchorFor(root.screenName))
        }
    }
}
