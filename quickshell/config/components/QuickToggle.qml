import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property string icon: ""
    property string label: ""
    property string subLabel: ""
    property bool active: false
    property bool interactive: true
    property bool hasDetails: false
    signal clicked
    signal detailsClicked
    activeFocusOnTab: root.interactive

    Keys.onReturnPressed: if (root.interactive) root.clicked()
    Keys.onEnterPressed: if (root.interactive) root.clicked()
    Keys.onSpacePressed: if (root.interactive) root.clicked()

    implicitHeight: 54
    scale: mainState.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    // Glass backdrop
    Rectangle {
        id: cardBg
        anchors.fill: parent
        radius: Appearance.cardRadius
        color: root.active ? Colors.accentSurface : Colors.surfaceSubtle
        border.width: 1
        border.color: root.active
            ? Colors.accentOutline
            : (mainState.hovered ? Colors.outlineStrong : Colors.outline)

        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

        StateLayer {
            id: mainState
            anchors.fill: parent
            radius: cardBg.radius
            stateColor: root.active ? Colors.accentColor : Colors.foregroundColor
            interactive: root.interactive
            showFocusRing: root.activeFocus
            onClicked: root.clicked()
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 11
        anchors.rightMargin: root.hasDetails ? 6 : 11
        spacing: 10

        // Squared icon tile gives dense desktop controls a clear anchor
        Rectangle {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: Appearance.radiusMedium
            color: root.active ? Colors.accentColor : Colors.surfaceRaised
            Behavior on color { ColorAnimation { duration: Appearance.animFast } }

            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? Colors.accentForeground : Colors.foregroundColor
                font.family: Appearance.iconFont
                font.pixelSize: Appearance.iconSize
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            }
        }

        // Title and Subtitle
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                text: root.label
                color: Colors.foregroundColor
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall + 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                visible: root.subLabel.length > 0
                text: root.subLabel
                color: root.active ? Colors.accentColor : Colors.textMuted
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall - 0.5
                elide: Text.ElideRight
                Layout.fillWidth: true
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            }
        }

        // Optional detail drill-in button (e.g. jump straight to Wi-Fi / BT page)
        Rectangle {
            visible: root.hasDetails
            Layout.preferredWidth: 26
            Layout.preferredHeight: 36
            radius: Appearance.radiusMedium
            color: detailState.hovered ? Colors.surfaceHover : "transparent"

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 20
                color: Colors.divider
            }

            Text {
                anchors.centerIn: parent
                text: "›"
                color: detailState.hovered ? Colors.foregroundColor : Colors.textMuted
                font.family: Appearance.fontFamily
                font.pixelSize: 17
            }

            StateLayer {
                id: detailState
                anchors.fill: parent
                radius: parent.radius
                onClicked: root.detailsClicked()
            }
        }
    }
}
