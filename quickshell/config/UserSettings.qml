pragma Singleton
import QtCore
import Quickshell

Singleton {
    id: root
    property bool dnd: false
    property string barMode: "physical"
    property string launcherMode: "widget"

    Settings {
        location: `file://${Quickshell.env("HOME")}/.config/quickshell/settings.ini`
        category: "Desktop"
        property alias dnd: root.dnd
        property alias barMode: root.barMode
        property alias launcherMode: root.launcherMode
    }

}
