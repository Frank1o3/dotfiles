import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.config.components

Scope {
    id: root

    property bool shown: false
    property bool mapped: false
    readonly property bool physicalMode: UserSettings.launcherMode === "physical"
    readonly property real menuScale: UserSettings.layout("appLauncher", { scale: 1, layer: "top" }).scale
    property var apps: []
    property var recents: []
    property var filteredApps: []

    onMappedChanged: OverlayState.launcherMapped = mapped

    Connections {
        target: OverlayState
        function onLauncherToggleRequested() { root.toggle(); }
        function onLauncherCloseRequested() { root.close(); }
    }

    function open() {
        closeTimer.stop();
        appProc.running = true;
        mapped = true;
        shown = true;
        updateResults();
        Qt.callLater(() => searchField.forceActiveFocus());
    }

    function close() {
        shown = false;
        closeTimer.restart();
    }

    function toggle() {
        shown ? close() : open();
    }

    Timer {
        id: closeTimer
        interval: Math.max(1, Appearance.animNormal)
        onTriggered: {
            root.mapped = false;
            searchField.text = "";
            listView.currentIndex = 0;
        }
    }

    function launch(app) {
        if (!app) return;
        Quickshell.execDetached(["sh", "-c", app.exec]);
        root.recents = [app.name, ...root.recents.filter(n => n !== app.name)].slice(0, 8);
        close();
    }

    function normalize(text) {
        if (!text) return "";
        return text.toString().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    function words(text) {
        return normalize(text).split(/[\s._\-:\/]+/).filter(Boolean);
    }

    function fuzzyScore(query, text) {
        query = normalize(query);
        text = normalize(text);
        if (!query || !text) return 0;
        if (text === query) return 10000;
        if (text.startsWith(query)) return 8000 - text.length;

        const textWords = words(text);
        for (const word of textWords) {
            if (word === query) return 9500;
            if (word.startsWith(query)) return 7000 - word.length;
        }

        const substringIndex = text.indexOf(query);
        if (substringIndex !== -1) return 5000 - substringIndex * 10 - text.length;

        let queryIndex = 0, score = 0, lastIndex = -1, consecutive = 0;
        for (let i = 0; i < text.length && queryIndex < query.length; i++) {
            if (text[i] !== query[queryIndex]) continue;
            if (lastIndex === i - 1) {
                consecutive++;
                score += 80 + consecutive * 20;
            } else {
                consecutive = 0;
                score += 25;
            }
            score += Math.max(0, 30 - i);
            if (i === 0 || /[\s._\-:\/]/.test(text[i - 1])) score += 150;
            lastIndex = i;
            queryIndex++;
        }
        if (queryIndex !== query.length) return -1;
        return score - text.length - Math.max(0, lastIndex - query.length) * 2;
    }

    function scoreApp(app, query) {
        if (!app || !app.name) return -1;
        let score = fuzzyScore(query, app.name);
        const execScore = fuzzyScore(query, app.exec || "");
        if (execScore >= 0) score = Math.max(score, Math.min(execScore * 0.15, 500));
        const commentScore = fuzzyScore(query, app.comment || "");
        if (commentScore >= 0) score = Math.max(score, Math.min(commentScore * 0.12, 350));
        return score;
    }

    function searchApps(query) {
        query = query.trim();
        if (!query) {
            if (recents.length === 0) return apps;
            const recentApps = [];
            for (const name of recents) {
                const app = apps.find(a => a.name === name);
                if (app) recentApps.push(app);
            }
            const recentNames = new Set(recents);
            return recentApps.concat(apps.filter(app => !recentNames.has(app.name)));
        }
        const results = [];
        for (const app of apps) {
            const score = scoreApp(app, query);
            if (score >= 0) results.push({ app, score });
        }
        results.sort((a, b) => b.score !== a.score ? b.score - a.score : a.app.name.localeCompare(b.app.name));
        return results.map(r => r.app);
    }

    function updateResults() {
        filteredApps = searchApps(searchField.text);
        listView.currentIndex = filteredApps.length > 0 ? 0 : -1;
    }

    function escapeHtml(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");
    }

    function highlight(name, query) {
        if (!query) return escapeHtml(name);
        const normalizedName = normalize(name);
        const normalizedQuery = normalize(query);
        const idx = normalizedName.indexOf(normalizedQuery);
        if (idx !== -1) {
            return escapeHtml(name.substring(0, idx))
                + `<b><font color="${Colors.accentColor}">`
                + escapeHtml(name.substring(idx, idx + query.length))
                + "</font></b>"
                + escapeHtml(name.substring(idx + query.length));
        }
        let result = "", queryIndex = 0;
        for (let i = 0; i < name.length; i++) {
            if (queryIndex < normalizedQuery.length && normalize(name[i]) === normalizedQuery[queryIndex]) {
                result += `<b><font color="${Colors.accentColor}">${escapeHtml(name[i])}</font></b>`;
                queryIndex++;
            } else {
                result += escapeHtml(name[i]);
            }
        }
        return result;
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { OverlayState.toggleLauncher(); }
        function open(): void { if (!root.shown) OverlayState.toggleLauncher(); }
        function close(): void { root.close(); }
    }

    Process {
        id: appProc
        command: ["python3", `${Quickshell.env("HOME")}/.config/quickshell/scripts/list-apps.py`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.apps = JSON.parse(this.text);
                    root.updateResults();
                } catch (e) {
                    root.apps = [];
                    root.filteredApps = [];
                }
            }
        }
    }

    PanelWindow {
        id: win
        readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
        screen: Quickshell.screens.find(s => s.name === focusedName) ?? Quickshell.screens[0]
        visible: root.mapped
        color: "transparent"
        WlrLayershell.namespace: "quickshell:launcher"
        WlrLayershell.layer: UserSettings.layout("appLauncher", { layer: "top" }).layer === "under" ? WlrLayer.Bottom : WlrLayer.Top
        implicitWidth: root.physicalMode
            ? Math.min(520, Math.max(280, (win.screen?.width ?? 1280) * 0.4)) * root.menuScale
            : (win.screen?.width ?? 1280)
        implicitHeight: win.screen?.height ?? 800
        exclusiveZone: root.shown && root.physicalMode ? width : 0

        anchors {
            top: true
            bottom: true
            left: true
            right: !root.physicalMode
        }

        HyprlandFocusGrab {
            windows: [win]
            active: root.shown
            onCleared: root.close()
        }

        // Dim scrim in floating widget mode
        Rectangle {
            anchors.fill: parent
            visible: !root.physicalMode
            color: Colors.scrim
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()

            GlassCard {
                id: card
                anchors {
                    left: root.physicalMode ? parent.left : undefined
                    right: root.physicalMode ? parent.right : undefined
                    top: root.physicalMode ? parent.top : undefined
                    bottom: root.physicalMode ? parent.bottom : undefined
                    centerIn: root.physicalMode ? undefined : parent
                    margins: 0
                }

                width: root.physicalMode ? parent.width : Math.min(740, win.width - 48) * root.menuScale
                height: root.physicalMode ? parent.height : Math.min(640, win.height - 64) * root.menuScale

                cardRadius: root.physicalMode ? 0 : Appearance.radiusLarge + 2
                surfaceOpacity: root.physicalMode ? 0.96 : Appearance.panelOpacity
                borderWidth: root.physicalMode ? 0 : 1
                shadowRadius: root.physicalMode ? 0 : Appearance.shadowRadiusLarge
                shadowOffset: root.physicalMode ? 0 : Appearance.shadowOffsetLarge
                borderColor: Colors.outlineStrong

                opacity: root.shown ? 1 : 0
                scale: root.physicalMode ? 1 : (root.shown ? 1 : 0.95)
                transform: Translate {
                    x: root.physicalMode ? (root.shown ? 0 : -28) : 0
                    y: root.physicalMode ? 0 : (root.shown ? 0 : -8)
                    Behavior on x { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                    Behavior on y { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                }
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
                Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    GlassSearchField {
                        id: searchField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        placeholderText: "Search applications…"

                        Keys.onDownPressed: listView.incrementCurrentIndex()
                        Keys.onUpPressed: listView.decrementCurrentIndex()
                        Keys.onEscapePressed: root.close()
                        Keys.onReturnPressed: if (listView.currentIndex >= 0 && listView.currentIndex < filteredApps.length) root.launch(filteredApps[listView.currentIndex])
                        Keys.onEnterPressed: if (listView.currentIndex >= 0 && listView.currentIndex < filteredApps.length) root.launch(filteredApps[listView.currentIndex])
                        onTextChanged: root.updateResults()
                    }

                    SectionLabel {
                        visible: searchField.text.length === 0 && root.recents.length > 0
                        text: "Recent"
                    }

                    ListView {
                        id: listView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        currentIndex: filteredApps.length > 0 ? 0 : -1
                        highlightMoveDuration: Appearance.animFast
                        model: root.filteredApps

                        delegate: Rectangle {
                            id: rowCard
                            required property var modelData
                            required property int index
                            width: listView.width
                            height: 60
                            radius: Appearance.cardRadius
                            color: ListView.isCurrentItem
                                ? Colors.accentSurface
                                : (rowMouse.containsMouse ? Colors.surfaceHover : "transparent")
                            border.width: ListView.isCurrentItem ? 1 : 0
                            border.color: Colors.accentOutline
                            scale: rowMouse.pressed ? 0.99 : 1

                            Behavior on color { ColorAnimation { duration: Appearance.animInstant } }
                            Behavior on scale { NumberAnimation { duration: Appearance.animInstant } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 14
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: 38
                                    Layout.preferredHeight: 38
                                    radius: Appearance.radius
                                    color: Colors.surfaceRaised
                                    border.width: 1
                                    border.color: Colors.outline

                                    Text {
                                        anchors.centerIn: parent
                                        visible: !appIcon.status || appIcon.status !== Image.Ready
                                        text: (rowCard.modelData.name || "?").slice(0, 1).toUpperCase()
                                        color: Colors.accentColor
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                    }

                                    Image {
                                        id: appIcon
                                        anchors.fill: parent
                                        anchors.margins: 4
                                        sourceSize.width: 32
                                        sourceSize.height: 32
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        source: {
                                            if (!rowCard.modelData.icon) return "";
                                            return rowCard.modelData.icon.startsWith("/")
                                                ? "file://" + rowCard.modelData.icon
                                                : Quickshell.iconPath(rowCard.modelData.icon, "application-x-executable");
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: root.highlight(rowCard.modelData.name, searchField.text)
                                        textFormat: Text.RichText
                                        color: Colors.foregroundColor
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSize + 1
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: (rowCard.modelData.comment || "").length > 0
                                        text: rowCard.modelData.comment || ""
                                        color: Colors.textMuted
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeSmall
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    visible: searchField.text.length === 0 && rowCard.index < 5
                                    text: rowCard.index + 1
                                    color: rowCard.ListView.isCurrentItem ? Colors.accentColor : Colors.textDim
                                    font.family: Appearance.monoFont
                                    font.pixelSize: Appearance.fontSizeSmall
                                    font.weight: Font.Bold
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: listView.currentIndex = rowCard.index
                                onClicked: root.launch(rowCard.modelData)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: listView.count === 0
                            text: searchField.text.length > 0 ? "No matches found" : "No applications"
                            color: Colors.textDim
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSize
                            font.weight: Font.Medium
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        Text { text: "↵  Launch"; color: Colors.textDim; font.pixelSize: 10; font.family: Appearance.fontFamily }
                        Text { text: "↑ ↓  Navigate"; color: Colors.textDim; font.pixelSize: 10; font.family: Appearance.fontFamily }
                        Text { text: "Esc  Close"; color: Colors.textDim; font.pixelSize: 10; font.family: Appearance.fontFamily }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: `${filteredApps.length} apps`
                            color: Colors.textMuted
                            font.pixelSize: 10
                            font.family: Appearance.monoFont
                        }
                    }
                }

                Rectangle {
                    visible: root.physicalMode
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 1
                    color: Colors.outline
                }

                Rectangle {
                    z: 20
                    visible: UserSettings.layoutEditMode
                    width: 20; height: 20; radius: 6
                    anchors.right: parent.right; anchors.bottom: parent.bottom
                    color: Colors.accentColor
                    Text { anchors.centerIn: parent; text: "↘"; color: Colors.accentForeground; font.pixelSize: 12 }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeFDiagCursor
                        property real startScale: 1
                        property real startX: 0
                        property real startY: 0
                        onPressed: function(mouse) { startScale = root.menuScale; startX = mouse.x; startY = mouse.y; }
                        onPositionChanged: function(mouse) {
                            if (pressed) {
                                const state = UserSettings.layout("appLauncher", { scale: 1, layer: "top" });
                                state.scale = Math.max(0.65, Math.min(1.5, startScale + ((mouse.x - startX) + (mouse.y - startY)) / 220));
                                UserSettings.setLayout("appLauncher", state);
                            }
                        }
                    }
                }
            }
        }
    }
}
