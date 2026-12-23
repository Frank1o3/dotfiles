import QtQuick
import QtQuick.Controls
import qs.config

// Shared glass search input used across Launcher, WallpaperPicker, Cheatsheet, and EmojiPicker.
// Provides consistent icon, focus ring, clear button, and typography.
TextField {
    id: root

    property string searchIcon: "󰍉"
    property bool showClearButton: true

    signal clearRequested()

    implicitHeight: 44
    leftPadding: 40
    rightPadding: showClearButton && text.length > 0 ? 38 : 14
    verticalAlignment: TextInput.AlignVCenter
    color: Colors.foregroundColor
    placeholderTextColor: Colors.textDim
    selectionColor: Colors.accentSurface
    selectedTextColor: Colors.foregroundColor
    selectByMouse: true
    clip: true

    font.family: Appearance.fontFamily
    font.pixelSize: Appearance.fontSize + 1
    font.weight: Font.Medium

    background: Rectangle {
        radius: Appearance.cardRadius
        color: root.activeFocus ? Colors.surfaceRaised : Colors.surfaceSubtle
        border.width: 1
        border.color: root.activeFocus ? Colors.accentOutline : Colors.outline

        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            text: root.searchIcon
            color: root.activeFocus ? Colors.accentColor : Colors.textDim
            font.family: Appearance.iconFont
            font.pixelSize: Appearance.iconSize + 1
            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        }

        Rectangle {
            visible: root.showClearButton && root.text.length > 0
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            radius: 12
            color: "transparent"

            Text {
                anchors.centerIn: parent
                text: "󰅖"
                color: clearState.hovered ? Colors.foregroundColor : Colors.textMuted
                font.family: Appearance.iconFont
                font.pixelSize: 11
            }

            StateLayer {
                id: clearState
                anchors.fill: parent
                radius: 12
                onClicked: {
                    root.text = "";
                    root.clearRequested();
                    root.forceActiveFocus();
                }
            }
        }
    }
}
