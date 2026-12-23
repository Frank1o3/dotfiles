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
    property var apps: []
    property var recents: []
    property var filteredApps: []
    readonly property bool actionMode: searchField.text.trim().startsWith(">")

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

    function activate(item) {
        if (!item) return;
        if (item.kind !== "action") {
            launch(item);
            return;
        }

        if (item.target === "dashboard")
            PanelState.openToPage(PanelState.focusedScreenName(), item.page);
        else if (item.target === "app")
            AppWindowState.open(item.app, PanelState.focusedScreenName());
        else if (item.target === "appearance")
            AppearanceState.show();
        else if (item.target === "wallpaper")
            OverlayState.toggleWallpaper();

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

    readonly property var shellActions: {
        const appActions = AppRegistry.applications.map(app => ({
            kind: "action",
            name: app.name,
            comment: app.subtitle,
            symbol: app.icon,
            keywords: app.keywords,
            target: "app",
            app: app.key
        }));
        return [
            { kind: "action", name: "Dashboard", comment: "Home, alerts, and media controls", symbol: "󰍜", keywords: "home alerts media", target: "dashboard", page: "home" },
            ...appActions,
            { kind: "action", name: "Audio & Media", comment: "Output, microphone, and media controls", symbol: "󰕾", keywords: "sound volume media player", target: "dashboard", page: "media" },
            { kind: "action", name: "Alerts", comment: "Notifications and Do Not Disturb", symbol: "󰂚", keywords: "notifications dnd", target: "dashboard", page: "notifications" },
            { kind: "action", name: "Appearance", comment: "Wallpaper, color scheme, and palette", symbol: "󰏘", keywords: "theme scheme palette colors", target: "appearance" },
            { kind: "action", name: "Wallpaper", comment: "Choose a desktop wallpaper", symbol: "󰸉", keywords: "background image", target: "wallpaper" }
        ];
    }

    function searchActions(query) {
        query = query.trim();
        if (!query) return shellActions;
        const results = [];
        for (const action of shellActions) {
            const score = fuzzyScore(query, `${action.name} ${action.keywords} ${action.comment}`);
            if (score >= 0) results.push({ action, score });
        }
        results.sort((a, b) => b.score !== a.score ? b.score - a.score : a.action.name.localeCompare(b.action.name));
        return results.map(result => result.action);
    }

    function updateResults() {
        const query = searchField.text.trim();
        filteredApps = query.startsWith(">")
            ? searchActions(query.slice(1))
            : searchApps(query);
        listView.currentIndex = filteredApps.length > 0 ? 0 : -1;
    }

    function escapeHtml(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");
    }

    function highlight(name, query) {
        if (!query) return escapeHtml(name);
        let normalizedName = "";
        const sourceRanges = [];
        for (let i = 0; i < name.length;) {
            const codePoint = name.codePointAt(i);
            const source = String.fromCodePoint(codePoint);
            const start = i;
            i += source.length;
            const normalized = normalize(source);
            normalizedName += normalized;
            for (let j = 0; j < normalized.length; j++)
                sourceRanges.push({ start, end: i });
        }
        const normalizedQuery = normalize(query);
        if (!normalizedQuery) return escapeHtml(name);
        const idx = normalizedName.indexOf(normalizedQuery);
        if (idx !== -1) {
            const sourceStart = sourceRanges[idx].start;
            const sourceEnd = sourceRanges[idx + normalizedQuery.length - 1].end;
            return escapeHtml(name.substring(0, sourceStart))
                + `<b><font color="${Colors.accentColor}">`
                + escapeHtml(name.substring(sourceStart, sourceEnd))
                + "</font></b>"
                + escapeHtml(name.substring(sourceEnd));
        }
        let result = "", queryIndex = 0;
        for (let i = 0; i < name.length;) {
            const source = String.fromCodePoint(name.codePointAt(i));
            i += source.length;
            const normalized = normalize(source);
            if (normalized && queryIndex < normalizedQuery.length && normalized === normalizedQuery[queryIndex]) {
                result += `<b><font color="${Colors.accentColor}">${escapeHtml(source)}</font></b>`;
                queryIndex++;
            } else {
                result += escapeHtml(source);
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
        command: ["python3", `${Quickshell.shellDir}/scripts/list-apps.py`]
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
        WlrLayershell.layer: WlrLayer.Top
        implicitWidth: root.physicalMode
            ? Math.min(520, Math.max(280, (win.screen?.width ?? 1280) * 0.4))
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
                    horizontalCenter: root.physicalMode ? undefined : parent.horizontalCenter
                    bottomMargin: root.physicalMode ? 0 : 84
                }

                width: root.physicalMode ? parent.width : Math.min(640, win.width - 48)
                height: root.physicalMode ? parent.height : Math.min(
                    136
                    + (searchField.text.length === 0 && root.recents.length > 0 ? 24 : 0)
                    + Math.max(56, Math.min(root.filteredApps.length, 6) * 64),
                    win.height - 100
                )
                Behavior on height {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
                }

                cardRadius: root.physicalMode ? 0 : Appearance.radiusLarge + 2
                surfaceOpacity: root.physicalMode ? 0.96 : 0.86
                borderWidth: root.physicalMode ? 0 : 1
                shadowRadius: root.physicalMode ? 0 : Appearance.shadowRadiusLarge
                shadowOffset: root.physicalMode ? 0 : Appearance.shadowOffsetLarge
                borderColor: Colors.outlineStrong

                opacity: root.shown ? 1 : 0
                scale: root.shown ? 1 : 0.97
                transform: Translate {
                    x: root.physicalMode ? (root.shown ? 0 : -28) : 0
                    y: root.physicalMode ? 0 : (root.shown ? 0 : 38)
                    Behavior on x { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                    Behavior on y { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                }
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
                Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    id: contentColumn
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    GlassSearchField {
                        id: searchField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        placeholderText: "Search apps · type > for Veyra actions…"

                        Keys.onDownPressed: listView.incrementCurrentIndex()
                        Keys.onUpPressed: listView.decrementCurrentIndex()
                        Keys.onEscapePressed: root.close()
                        Keys.onReturnPressed: if (listView.currentIndex >= 0 && listView.currentIndex < filteredApps.length) root.activate(filteredApps[listView.currentIndex])
                        Keys.onEnterPressed: if (listView.currentIndex >= 0 && listView.currentIndex < filteredApps.length) root.activate(filteredApps[listView.currentIndex])
                        onTextChanged: root.updateResults()
                    }

                    SectionLabel {
                        visible: root.actionMode
                        text: "VEYRA ACTIONS"
                    }

                    SectionLabel {
                        visible: !root.actionMode && searchField.text.length === 0 && root.recents.length > 0
                        text: "Recent"
                    }

                    ListView {
                        id: listView
                        Layout.fillWidth: true
                        Layout.fillHeight: root.physicalMode
                        Layout.preferredHeight: root.physicalMode
                            ? -1 : Math.max(56, Math.min(filteredApps.length, 6) * 64)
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
                                        visible: !!rowCard.modelData.symbol || !appIcon.status || appIcon.status !== Image.Ready
                                        text: rowCard.modelData.symbol || (rowCard.modelData.name || "?").slice(0, 1).toUpperCase()
                                        color: Colors.accentColor
                                        font.family: rowCard.modelData.symbol ? Appearance.iconFont : Appearance.fontFamily
                                        font.pixelSize: rowCard.modelData.symbol ? Appearance.iconSizeLarge : 15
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
                                        visible: !rowCard.modelData.symbol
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
                                        text: root.highlight(rowCard.modelData.name, root.actionMode ? searchField.text.trim().slice(1).trim() : searchField.text)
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
                                onClicked: root.activate(rowCard.modelData)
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
                            text: `${filteredApps.length} ${root.actionMode ? "actions" : "apps"}`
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

            }
        }
    }
}
