import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.config.components

Scope {
    id: root

    property bool open: false
    property bool mapped: false
    property string query: ""
    property string category: "All"

    onMappedChanged: OverlayState.emojiPickerMapped = mapped

    Connections {
        target: OverlayState
        function onEmojiToggleRequested() { root.toggle(); }
        function onEmojiCloseRequested() { root.hide(); }
    }

    readonly property var categories: ["All", "Faces", "People", "Animals", "Food", "Travel", "Activities", "Symbols"]
    readonly property var emojis: [
        { char: "😀", name: "grinning face", category: "Faces" }, { char: "😃", name: "big smile", category: "Faces" },
        { char: "😄", name: "smiling eyes", category: "Faces" }, { char: "😁", name: "beaming", category: "Faces" },
        { char: "😆", name: "laughing", category: "Faces" }, { char: "😅", name: "nervous laugh", category: "Faces" },
        { char: "😂", name: "tears of joy", category: "Faces" }, { char: "🤣", name: "rolling laughter", category: "Faces" },
        { char: "🥹", name: "holding back tears", category: "Faces" }, { char: "😊", name: "blush", category: "Faces" },
        { char: "😍", name: "heart eyes love", category: "Faces" }, { char: "🥰", name: "smiling hearts", category: "Faces" },
        { char: "😘", name: "kiss", category: "Faces" }, { char: "😎", name: "cool sunglasses", category: "Faces" },
        { char: "🤔", name: "thinking", category: "Faces" }, { char: "🫡", name: "salute", category: "Faces" },
        { char: "🤨", name: "raised eyebrow", category: "Faces" }, { char: "😴", name: "sleeping", category: "Faces" },
        { char: "😭", name: "crying", category: "Faces" }, { char: "😤", name: "frustrated", category: "Faces" },
        { char: "🥳", name: "party", category: "Faces" }, { char: "🤯", name: "mind blown", category: "Faces" },
        { char: "👋", name: "waving hand hello", category: "People" }, { char: "👍", name: "thumbs up", category: "People" },
        { char: "👎", name: "thumbs down", category: "People" }, { char: "👏", name: "clap", category: "People" },
        { char: "🙌", name: "celebration hands", category: "People" }, { char: "🙏", name: "please thanks", category: "People" },
        { char: "🤝", name: "handshake", category: "People" }, { char: "💪", name: "strong arm", category: "People" },
        { char: "🫶", name: "heart hands", category: "People" }, { char: "✍️", name: "writing", category: "People" },
        { char: "🐶", name: "dog", category: "Animals" }, { char: "🐱", name: "cat", category: "Animals" },
        { char: "🐭", name: "mouse", category: "Animals" }, { char: "🐰", name: "rabbit", category: "Animals" },
        { char: "🦊", name: "fox", category: "Animals" }, { char: "🐻", name: "bear", category: "Animals" },
        { char: "🐼", name: "panda", category: "Animals" }, { char: "🐸", name: "frog", category: "Animals" },
        { char: "🦋", name: "butterfly", category: "Animals" }, { char: "🐢", name: "turtle", category: "Animals" },
        { char: "🍎", name: "apple", category: "Food" }, { char: "🍕", name: "pizza", category: "Food" },
        { char: "🍔", name: "burger", category: "Food" }, { char: "🍟", name: "fries", category: "Food" },
        { char: "🌮", name: "taco", category: "Food" }, { char: "🍣", name: "sushi", category: "Food" },
        { char: "🍩", name: "donut", category: "Food" }, { char: "☕", name: "coffee", category: "Food" },
        { char: "🧋", name: "bubble tea", category: "Food" }, { char: "🍓", name: "strawberry", category: "Food" },
        { char: "🚗", name: "car", category: "Travel" }, { char: "🚀", name: "rocket space", category: "Travel" },
        { char: "✈️", name: "airplane", category: "Travel" }, { char: "🚲", name: "bicycle", category: "Travel" },
        { char: "🏠", name: "house home", category: "Travel" }, { char: "🌍", name: "earth globe", category: "Travel" },
        { char: "🌙", name: "moon", category: "Travel" }, { char: "⭐", name: "star", category: "Travel" },
        { char: "⚽", name: "soccer", category: "Activities" }, { char: "🏀", name: "basketball", category: "Activities" },
        { char: "🎮", name: "video game controller", category: "Activities" }, { char: "🎧", name: "headphones music", category: "Activities" },
        { char: "🎵", name: "music note", category: "Activities" }, { char: "🎉", name: "party popper", category: "Activities" },
        { char: "🎨", name: "art palette", category: "Activities" }, { char: "📚", name: "books", category: "Activities" },
        { char: "❤️", name: "red heart love", category: "Symbols" }, { char: "🧡", name: "orange heart", category: "Symbols" },
        { char: "💛", name: "yellow heart", category: "Symbols" }, { char: "💚", name: "green heart", category: "Symbols" },
        { char: "💙", name: "blue heart", category: "Symbols" }, { char: "💜", name: "purple heart", category: "Symbols" },
        { char: "✨", name: "sparkles", category: "Symbols" }, { char: "🔥", name: "fire", category: "Symbols" },
        { char: "✅", name: "check mark done", category: "Symbols" }, { char: "❌", name: "cross mark", category: "Symbols" },
        { char: "💯", name: "hundred points", category: "Symbols" }, { char: "💡", name: "idea light bulb", category: "Symbols" }
    ]
    readonly property var filteredEmojis: emojis.filter(item => {
        const matchesCategory = category === "All" || item.category === category;
        const term = query.trim().toLowerCase();
        return matchesCategory && (!term || item.name.includes(term) || item.char.includes(term));
    })

    function show() {
        closeTimer.stop();
        category = "All";
        query = "";
        mapped = true;
        open = true;
        Qt.callLater(() => searchField.forceActiveFocus());
    }

    function hide() {
        open = false;
        closeTimer.restart();
    }

    function toggle() {
        open ? hide() : show();
    }

    Timer {
        id: closeTimer
        interval: Math.max(1, Appearance.animNormal)
        onTriggered: root.mapped = false
    }

    function copyEmoji(item) {
        if (!item) return;
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy", "emoji-copy", item.char]);
        hide();
    }

    IpcHandler {
        target: "emoji"
        function toggle(): void { OverlayState.toggleEmoji(); }
        function open(): void { if (!root.open) OverlayState.toggleEmoji(); }
        function close(): void { root.hide(); }
    }

    PanelWindow {
        id: win
        readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
        screen: Quickshell.screens.find(s => s.name === focusedName) ?? Quickshell.screens[0]
        visible: root.mapped
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:emoji"
        WlrLayershell.layer: WlrLayer.Overlay
        anchors { top: true; bottom: true; left: true; right: true }

        HyprlandFocusGrab {
            windows: [win]
            active: root.open
            onCleared: root.hide()
        }

        Rectangle {
            anchors.fill: parent
            color: Colors.scrim
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
            MouseArea { anchors.fill: parent; onClicked: root.hide() }
        }

        GlassCard {
            id: card
            anchors.centerIn: parent
            width: Math.min(620, parent.width - 32)
            height: Math.min(580, parent.height - 48)
            cardRadius: Appearance.radiusXLarge
            surfaceOpacity: Appearance.panelOpacity
            borderColor: Colors.outlineStrong
            shadowRadius: Appearance.shadowRadiusLarge
            shadowOffset: Appearance.shadowOffsetLarge
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.94
            Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
            Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Emoji"; color: Colors.textMain; font.family: Appearance.fontFamily; font.pixelSize: Appearance.fontSizeTitle; font.weight: Font.Bold }
                        Text { text: "Choose one to copy to your clipboard"; color: Colors.textMuted; font.family: Appearance.fontFamily; font.pixelSize: Appearance.fontSizeSmall }
                    }
                    GlassButton { text: "Esc"; onClicked: root.hide() }
                }

                GlassSearchField {
                    id: searchField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    placeholderText: "Search emoji…"
                    text: root.query
                    onTextChanged: root.query = text
                    Keys.onEscapePressed: root.hide()
                    Keys.onReturnPressed: if (root.filteredEmojis.length > 0) root.copyEmoji(root.filteredEmojis[0])
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    contentWidth: categoryRow.width
                    contentHeight: categoryRow.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Row {
                        id: categoryRow
                        spacing: 6
                        Repeater {
                            model: root.categories
                            delegate: Rectangle {
                                id: catChip
                                required property string modelData
                                implicitWidth: categoryLabel.implicitWidth + 22
                                implicitHeight: 30
                                radius: 15
                                color: root.category === modelData ? Colors.accentSurface : Colors.surfaceSubtle
                                border.width: 1
                                border.color: root.category === modelData ? Colors.accentOutline : Colors.outline
                                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                                Text {
                                    id: categoryLabel
                                    anchors.centerIn: parent
                                    text: catChip.modelData
                                    color: root.category === catChip.modelData ? Colors.accentColor : Colors.textMuted
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall
                                    font.weight: root.category === catChip.modelData ? Font.DemiBold : Font.Medium
                                }
                                StateLayer { anchors.fill: parent; radius: 15; onClicked: root.category = catChip.modelData }
                            }
                        }
                    }
                }

                GridView {
                    id: emojiGrid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: 68
                    cellHeight: 68
                    model: root.filteredEmojis
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    delegate: Rectangle {
                        id: emojiCell
                        required property var modelData
                        width: 58; height: 58
                        radius: Appearance.cardRadius
                        color: emojiState.hovered ? Colors.surfaceHover : "transparent"
                        border.width: emojiState.hovered ? 1 : 0
                        border.color: Colors.outline
                        scale: emojiState.pressed ? 0.88 : (emojiState.hovered ? 1.08 : 1)
                        Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingPop } }
                        ToolTip.visible: emojiState.hovered
                        ToolTip.text: emojiCell.modelData.name
                        Text {
                            anchors.centerIn: parent
                            text: emojiCell.modelData.char
                            font.family: Appearance.emojiFont
                            font.pixelSize: 29
                        }
                        StateLayer {
                            id: emojiState
                            anchors.fill: parent
                            radius: parent.radius
                            onClicked: root.copyEmoji(emojiCell.modelData)
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredEmojis.length === 0
                        text: "No emoji found"
                        color: Colors.textMuted
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSize
                    }
                }
            }
        }
    }
}
