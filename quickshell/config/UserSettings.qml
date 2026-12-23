pragma Singleton
import QtCore
import Quickshell

Singleton {
    id: root
    property bool dnd: false
    property string barMode: "physical"
    property string launcherMode: "widget"
    property string wallustStyle: "dark"
    property string wallustExtraction: "salience"

    Settings {
        location: `file://${Quickshell.env("HOME")}/.config/quickshell/settings.ini`
        category: "Desktop"
        property alias dnd: root.dnd
        property alias barMode: root.barMode
        property alias launcherMode: root.launcherMode
        property alias wallustStyle: root.wallustStyle
        property alias wallustExtraction: root.wallustExtraction
    }

}
