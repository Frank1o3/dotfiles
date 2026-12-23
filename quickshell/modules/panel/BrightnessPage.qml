import QtQuick
import QtQuick.Layouts
import qs.config
import qs.config.components
import qs.services

Item {
    id: root

    implicitHeight: content.implicitHeight

    Component.onCompleted: Brightness.refresh()

    ColumnLayout {
        id: content
        anchors.fill: parent
        spacing: 12

        PanelCard {
            Layout.fillWidth: true
            implicitHeight: intro.implicitHeight + 30

            ColumnLayout {
                id: intro
                anchors.fill: parent
                anchors.margins: 15
                spacing: 8
                SectionLabel { icon: "󰃠"; text: "Display brightness" }
                Text {
                    Layout.fillWidth: true
                    text: "Adjust every detected display together, or tune each screen independently."
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                    wrapMode: Text.Wrap
                }
                GlassSlider {
                    visible: Brightness.available
                    Layout.fillWidth: true
                    icon: Brightness.icon
                    from: 1
                    to: 100
                    stepSize: 0.1
                    value: Brightness.percent
                    onMoved: value => Brightness.setPercent(value)
                }
                Text {
                    visible: !Brightness.available
                    text: "No display brightness controls are available."
                    color: Colors.textDim
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }
        }

        Repeater {
            model: Brightness.devices
            delegate: PanelCard {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: deviceColumn.implicitHeight + 30

                ColumnLayout {
                    id: deviceColumn
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        SectionLabel {
                            Layout.fillWidth: true
                            icon: modelData.kind === "ddc" ? "󰍹" : "󰌢"
                            text: modelData.label || "Display"
                        }
                        Text {
                            text: modelData.kind === "ddc" ? "DDC / I²C" : "Backlight"
                            color: Colors.textDim
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeXSmall
                        }
                    }
                    GlassSlider {
                        Layout.fillWidth: true
                        icon: "󰃠"
                        from: 1
                        to: 100
                        stepSize: 0.1
                        value: modelData.percent
                        onMoved: value => Brightness.setDevice(modelData.id, value)
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
