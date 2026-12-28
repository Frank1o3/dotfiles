import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.config.components
import qs.services

Scope {
    id: root

    property bool open: false
    property bool mapped: false
    property var wallpapers: []
    property var wallpaperColors: []
    property string searchQuery: ""
    property string viewMode: "shelf"
    property bool applying: false
    property string applyError: ""

    onMappedChanged: OverlayState.wallpaperPickerMapped = mapped

    Connections {
        target: OverlayState
        function onWallpaperToggleRequested() { root.toggle(); }
        function onWallpaperCloseRequested() { root.hide(); }
    }

    readonly property var filteredWallpapers: {
        if (!searchQuery.trim()) return wallpapers;
        const q = searchQuery.toLowerCase().trim();
        return wallpapers.filter(w => (w.name || "").toLowerCase().includes(q));
    }

    function show() {
        root.searchQuery = "";
        searchInput.text = "";
        listProc.running = true;
        mapped = true;
        open = true;
    }
    function hide() {
        open = false;
        closeTimer.start();
    }
    function toggle() {
        open ? hide() : show();
    }

    Timer {
        id: closeTimer
        interval: Math.max(1, Appearance.animNormal)
        onTriggered: root.mapped = false
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { OverlayState.toggleWallpaper(); }
        function open(): void { if (!root.open) OverlayState.toggleWallpaper(); }
        function close(): void { root.hide(); }
    }

    Process {
        id: listProc
        command: ["python3", `${Quickshell.shellDir}/scripts/list-wallpapers.py`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.wallpapers = JSON.parse(this.text);
                    const selected = root.wallpapers.findIndex(w => w.path === Colors.wallpaper);
                    Qt.callLater(() => carousel.currentIndex = selected >= 0 ? selected : 0);
                } catch (e) {
                    root.wallpapers = [];
                }
            }
        }
    }

    Process {
        id: applyProc
        property string path: ""
        command: ["sh", Quickshell.env("HOME") + "/.config/hypr/scripts/set-wallpaper.sh", path]
        onExited: exitCode => {
            if (!root.applying)
                return;
            if (exitCode === 0)
                applyDoneTimer.restart();
            else {
                root.applying = false;
                root.applyError = "Wallpaper change failed. Check awww and Wallust logs.";
            }
        }
    }

    function apply(path) {
        if (!path)
            return;
        root.applying = true;
        root.applyError = "";
        applyProc.path = path;
        applyProc.running = true;
    }

    Timer {
        id: applyDoneTimer
        interval: 350
        repeat: false
        onTriggered: {
            root.applying = false;
            root.hide();
        }
    }

    function selectRandom() {
        if (filteredWallpapers.length < 2)
            return;

        let next = Math.floor(Math.random() * filteredWallpapers.length);
        if (next === carousel.currentIndex)
            next = (next + 1 + Math.floor(Math.random() * (filteredWallpapers.length - 1))) % filteredWallpapers.length;
        carousel.currentIndex = next;
    }

    PanelWindow {
        id: win
        readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
        screen: Quickshell.screens.find(s => s.name === focusedName) ?? Quickshell.screens[0]
        visible: root.mapped
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:wallpaper"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        HyprlandFocusGrab {
            windows: [win]
            active: root.open
            onCleared: root.hide()
        }

        Image {
            id: wallpaperBackdrop
            anchors.fill: parent
            source: GameMode.active ? "" : carousel.currentItem ? "file://" + carousel.currentItem.modelData.path : (Colors.wallpaper ? "file://" + Colors.wallpaper : "")
            sourceSize.width: 1280
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: wallpaperBackdrop
            blurEnabled: !GameMode.active
            blur: 1
            blurMax: 64
            brightness: -0.28
            saturation: 0.35
            opacity: root.open ? 1 : 0
            visible: !GameMode.active
            Behavior on opacity { NumberAnimation { duration: Appearance.animNormal } }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Colors.backgroundColor.r * 0.22, Colors.backgroundColor.g * 0.22, Colors.backgroundColor.b * 0.22, 0.70)
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }
        }

        // Clicking the dimmed area closes the gallery; the gallery itself
        // consumes pointer input through its child controls.
        MouseArea {
            anchors.fill: parent
            focus: root.open
            onClicked: root.hide()
            Keys.onEscapePressed: root.hide()
            Keys.onLeftPressed: if (root.viewMode === "shelf") carousel.decrementCurrentIndex()
            Keys.onRightPressed: if (root.viewMode === "shelf") carousel.incrementCurrentIndex()
            Keys.onReturnPressed: if (carousel.currentItem) root.apply(carousel.currentItem.modelData.path)

            Item {
                id: content
                anchors.fill: parent
                anchors.leftMargin: 56
                anchors.rightMargin: 56
                anchors.topMargin: 30
                anchors.bottomMargin: 28
                opacity: root.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }

                GlassCard {
                    anchors.fill: parent
                    cardRadius: Appearance.radiusLarge
                    surfaceOpacity: 0.92
                    shadowRadius: Appearance.shadowRadiusLarge
                    shadowOffset: Appearance.shadowOffsetLarge
                    borderColor: Colors.outlineStrong
                }

                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 14

                    // Header and gallery controls.
                    RowLayout {
                        id: toolbar
                        Layout.fillWidth: true
                        spacing: 10

                        SectionLabel {
                            icon: "󰸉"
                            text: "Wallpaper Gallery"
                        }

                        Item { Layout.fillWidth: true }

                        // Segmented Shelf / Grid toggle with sliding pill
                        Rectangle {
                            id: viewSwitch
                            Layout.preferredWidth: 112
                            Layout.preferredHeight: 34
                            radius: 17
                            color: Colors.surfaceSubtle
                            border.width: 1
                            border.color: Colors.outline

                            Rectangle {
                                y: 3
                                x: root.viewMode === "shelf" ? 3 : 55
                                width: 54
                                height: 28
                                radius: 14
                                color: Colors.accentSurface
                                border.width: 1
                                border.color: Colors.accentOutline
                                Behavior on x { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                            }

                            Row {
                                anchors.fill: parent
                                anchors.margins: 3

                                Item {
                                    width: 53; height: 28
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Shelf"
                                        color: root.viewMode === "shelf" ? Colors.accentColor : Colors.textMuted
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeSmall
                                        font.weight: root.viewMode === "shelf" ? Font.DemiBold : Font.Medium
                                    }
                                    StateLayer {
                                        anchors.fill: parent; radius: 14
                                        onClicked: {
                                            root.viewMode = "shelf";
                                            Qt.callLater(() => carousel.forceActiveFocus());
                                        }
                                    }
                                }

                                Item {
                                    width: 53; height: 28
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Grid"
                                        color: root.viewMode === "grid" ? Colors.accentColor : Colors.textMuted
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeSmall
                                        font.weight: root.viewMode === "grid" ? Font.DemiBold : Font.Medium
                                    }
                                    StateLayer {
                                        anchors.fill: parent; radius: 14
                                        onClicked: {
                                            root.viewMode = "grid";
                                            Qt.callLater(() => wallpaperGrid.forceActiveFocus());
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: Colors.surfaceSubtle
                            border.width: 1
                            border.color: Colors.outline
                            ToolTip.visible: randomState.hovered
                            ToolTip.delay: 400
                            ToolTip.text: "Pick random wallpaper"
                            Text { anchors.centerIn: parent; text: "󰒟"; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: Appearance.iconSize }
                            StateLayer { id: randomState; anchors.fill: parent; radius: 17; onClicked: root.selectRandom() }
                        }

                        GlassSearchField {
                            id: searchInput
                            Layout.preferredWidth: 250
                            Layout.preferredHeight: 34
                            placeholderText: "Filter wallpapers…"
                            onTextChanged: {
                                root.searchQuery = text;
                                Qt.callLater(() => carousel.currentIndex = root.filteredWallpapers.length > 0 ? 0 : -1);
                            }
                            Keys.onReturnPressed: if (carousel.currentItem) root.apply(carousel.currentItem.modelData.path)
                            Keys.onEnterPressed: if (carousel.currentItem) root.apply(carousel.currentItem.modelData.path)
                        }

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: Colors.surfaceSubtle
                            border.width: 1
                            border.color: Colors.outline
                            Text { anchors.centerIn: parent; text: "󰅖"; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: 13 }
                            StateLayer { anchors.fill: parent; radius: 17; onClicked: root.hide() }
                        }
                    }

                    // Coverflow shelf and the optional thumbnail grid share
                    // one selected index and the same apply action.
                    PathView {
                        id: carousel
                        visible: root.viewMode === "shelf"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        focus: true
                        pathItemCount: 9
                        preferredHighlightBegin: 0.5
                        preferredHighlightEnd: 0.5
                        highlightRangeMode: PathView.StrictlyEnforceRange
                        highlightMoveDuration: Appearance.animSlow
                        cacheItemCount: 4
                        dragMargin: width * 0.35
                        model: root.filteredWallpapers
                        Keys.onLeftPressed: decrementCurrentIndex()
                        Keys.onRightPressed: incrementCurrentIndex()
                        Keys.onUpPressed: decrementCurrentIndex()
                        Keys.onDownPressed: incrementCurrentIndex()
                        Keys.onReturnPressed: if (currentItem) root.apply(currentItem.modelData.path)
                        Keys.onEnterPressed: if (currentItem) root.apply(currentItem.modelData.path)
                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                if (event.angleDelta.y > 0)
                                    decrementCurrentIndex();
                                else if (event.angleDelta.y < 0)
                                    incrementCurrentIndex();
                            }
                        }
                        onCountChanged: {
                            if (count === 0) currentIndex = -1;
                            else if (currentIndex < 0 || currentIndex >= count) currentIndex = 0;
                        }

                        path: Path {
                            startX: 0
                            startY: carousel.height * 0.56
                            PathAttribute { name: "coverScale"; value: 0.68 }
                            PathAttribute { name: "coverTilt"; value: 46 }
                            PathAttribute { name: "coverOpacity"; value: 0.62 }
                            PathQuad { x: carousel.width / 2; y: carousel.height * 0.50; controlX: carousel.width * 0.22; controlY: carousel.height * 0.46 }
                            PathAttribute { name: "coverScale"; value: 1.0 }
                            PathAttribute { name: "coverTilt"; value: 0 }
                            PathAttribute { name: "coverOpacity"; value: 1.0 }
                            PathQuad { x: carousel.width; y: carousel.height * 0.56; controlX: carousel.width * 0.78; controlY: carousel.height * 0.46 }
                            PathAttribute { name: "coverScale"; value: 0.68 }
                            PathAttribute { name: "coverTilt"; value: -46 }
                            PathAttribute { name: "coverOpacity"; value: 0.62 }
                        }

                        delegate: Item {
                            id: cell
                            required property var modelData
                            required property int index
                            width: Math.min(720, carousel.width * 0.44, carousel.height * 0.92 * 16 / 9)
                            height: width * 9 / 16
                            z: Math.round((PathView.coverScale ?? 1) * 100)
                            scale: PathView.coverScale ?? 1
                            opacity: PathView.coverOpacity ?? 1
                            Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }
                            transform: Rotation {
                                origin.x: cell.width / 2
                                origin.y: cell.height / 2
                                axis { x: 0; y: 1; z: 0 }
                                angle: PathView.coverTilt ?? 0
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -7
                                radius: 26
                                visible: PathView.isCurrentItem
                                color: Colors.accentSurface
                            }

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: 18
                                color: Colors.surface
                                border.width: PathView.isCurrentItem ? 2 : 1
                                border.color: PathView.isCurrentItem ? Colors.accentColor : Colors.outline

                                Image {
                                    id: wallpaperImage
                                    anchors.fill: parent
                                    source: "file://" + cell.modelData.path
                                    sourceSize.width: 900
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                }

                                Rectangle {
                                    visible: cell.modelData.path === Colors.wallpaper
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 12
                                    implicitWidth: currentLabel.implicitWidth + 18
                                    implicitHeight: 25
                                    radius: 13
                                    color: Qt.rgba(Colors.backgroundColor.r, Colors.backgroundColor.g, Colors.backgroundColor.b, 0.88)
                                    Text {
                                        id: currentLabel
                                        anchors.centerIn: parent
                                        text: "CURRENT"
                                        color: Colors.foreground
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.letterSpacing: 0.5
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (cell.PathView.isCurrentItem)
                                        root.apply(cell.modelData.path);
                                    else
                                        carousel.currentIndex = cell.index;
                                }
                            }
                        }
                    }

                    GridView {
                        id: wallpaperGrid
                        visible: root.viewMode === "grid"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        focus: true
                        readonly property int columns: Math.max(1, Math.floor(width / cellWidth))
                        cellWidth: width / 4
                        cellHeight: Math.max(120, Math.min(210, height / 2))
                        model: root.filteredWallpapers
                        Keys.onLeftPressed: if (currentIndex >= 1) currentIndex--
                        Keys.onRightPressed: if (currentIndex + 1 < count) currentIndex++
                        Keys.onUpPressed: if (currentIndex >= columns) currentIndex -= columns
                        Keys.onDownPressed: if (currentIndex + columns < count) currentIndex += columns
                        Keys.onReturnPressed: if (currentItem) root.apply(currentItem.modelData.path)
                        Keys.onEnterPressed: if (currentItem) root.apply(currentItem.modelData.path)

                        delegate: Item {
                            id: gridCell
                            required property var modelData
                            required property int index
                            width: wallpaperGrid.cellWidth
                            height: wallpaperGrid.cellHeight

                            ClippingRectangle {
                                anchors.fill: parent
                                anchors.margins: 5
                                radius: Appearance.radiusMedium
                                color: Colors.surface
                                border.width: carousel.currentIndex === gridCell.index ? 2 : 1
                                border.color: carousel.currentIndex === gridCell.index ? Colors.accentColor : Colors.outline
                                Image {
                                    anchors.fill: parent
                                    source: "file://" + gridCell.modelData.path
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: 32
                                    color: Qt.rgba(Colors.backgroundColor.r, Colors.backgroundColor.g, Colors.backgroundColor.b, 0.88)
                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: 9
                                        anchors.rightMargin: 7
                                        verticalAlignment: Text.AlignVCenter
                                        text: gridCell.modelData.name
                                        color: Colors.foreground
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeSmall
                                        elide: Text.ElideMiddle
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: carousel.currentIndex = gridCell.index
                                    onDoubleClicked: root.apply(gridCell.modelData.path)
                                }
                            }
                        }
                    }

                    // Selected wallpaper name, sampled palette, and footer.
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 108
                        spacing: 7

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: carousel.currentItem ? carousel.currentItem.modelData.name : (root.wallpapers.length ? "No wallpapers match" : "Loading wallpapers…")
                            color: Colors.foreground
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSize + 1
                            font.bold: true
                            elide: Text.ElideMiddle
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 6
                            Repeater {
                                model: root.wallpaperColors.slice(0, 8)
                                Rectangle {
                                    required property color modelData
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 8
                                    color: modelData
                                    border.width: 1
                                    border.color: Colors.outlineStrong
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            Text {
                                text: carousel.currentIndex >= 0 ? `${carousel.currentIndex + 1} / ${root.filteredWallpapers.length}` : "Try another search"
                                color: Colors.textMuted
                                font.family: Appearance.monoFont
                                font.pixelSize: 10
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: root.applyError || (root.viewMode === "shelf" ? "← → browse   ·   Enter apply   ·   Esc close" : "Select a thumbnail to apply   ·   Esc close")
                                color: root.applyError ? Colors.danger : Colors.textMuted
                                font.family: Appearance.fontFamily
                                font.pixelSize: 10
                            }
                            GlassButton {
                                text: root.applying ? "Applying…" : "Apply wallpaper  ↵"
                                accent: true
                                enabled: !!carousel.currentItem && !root.applying
                                onClicked: if (carousel.currentItem) root.apply(carousel.currentItem.modelData.path)
                            }
                        }
                    }
                }
            }
        }

        ColorQuantizer {
            id: wallpaperPalette
            source: root.open && carousel.currentItem ? "file://" + carousel.currentItem.modelData.path : ""
            depth: 3
            rescaleSize: 64
            onColorsChanged: root.wallpaperColors = colors
        }
    }
}
