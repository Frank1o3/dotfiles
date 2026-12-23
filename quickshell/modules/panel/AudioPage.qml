import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Mpris
import qs.config
import qs.config.components
import qs.services

// Unified Audio & Media page backed by shared Audio and Media singletons.
ColumnLayout {
    id: root
    spacing: 12

    readonly property var player: Media.activePlayer
    readonly property var players: Media.players

    // Multi-player selector pills when multiple players are active
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: root.players.length > 1

        SectionLabel { icon: "󰎆"; text: "Players" }

        Flickable {
            Layout.fillWidth: true
            height: 28
            contentWidth: playerRow.implicitWidth
            clip: true

            Row {
                id: playerRow
                spacing: 6

                Repeater {
                    model: root.players
                    delegate: Rectangle {
                        id: pChip
                        required property var modelData
                        required property int index
                        readonly property bool selected: root.player === modelData

                        implicitWidth: tabContent.implicitWidth + 18
                        height: 26
                        radius: 13
                        color: selected ? Colors.accentSurface : Colors.surfaceSubtle
                        border.width: 1
                        border.color: selected ? Colors.accentOutline : Colors.outline

                        Row {
                            id: tabContent
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: pChip.modelData.playbackState === MprisPlaybackState.Playing ? "󰎆" : "󰏤"
                                color: pChip.selected ? Colors.accentColor : Colors.textMuted
                                font.family: Appearance.iconFont
                                font.pixelSize: 11
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: pChip.modelData.identity || `Player ${pChip.index + 1}`
                                color: pChip.selected ? Colors.foregroundColor : Colors.textMuted
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeXSmall
                                font.weight: pChip.selected ? Font.Bold : Font.Medium
                            }
                        }

                        StateLayer {
                            anchors.fill: parent
                            radius: 13
                            onClicked: Media.selectPlayer(pChip.index)
                        }
                    }
                }
            }
        }
    }

    // Media Player Card
    PanelCard {
        Layout.fillWidth: true
        implicitHeight: mediaContent.implicitHeight + 28
        highlighted: Media.activePlaying

        ColumnLayout {
            id: mediaContent
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Rectangle {
                    Layout.preferredWidth: 84
                    Layout.preferredHeight: 84
                    radius: Appearance.cardRadius + 2
                    color: Colors.accentSurface
                    border.width: 1
                    border.color: Colors.accentOutline
                    clip: true

                    Image {
                        anchors.fill: parent
                        visible: Media.artUrl.length > 0
                        source: Media.artUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: Media.artUrl.length === 0
                        text: root.player ? "󰎆" : "󰝛"
                        color: Colors.accentColor
                        font.family: Appearance.iconFont
                        font.pixelSize: 32
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: Media.title || (root.player ? "Playing" : "No active media playback")
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSize + 2
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }

                        CavaVisualizer {
                            visible: Media.activePlaying
                            barCount: 10
                            maxHeight: 18
                            barWidth: 3
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: {
                            const line = (Media.artist || "") + (Media.album ? ` · ${Media.album}` : "");
                            if (line.length > 0) return line;
                            return root.player ? (Media.identity || "Media Player") : "Play audio in any app to control it here";
                        }
                        color: Colors.textMuted
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        elide: Text.ElideRight
                    }

                    Item { Layout.preferredHeight: 4 }

                    // Playback controls with StateLayer feedback
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        visible: !!root.player

                        Rectangle {
                            visible: root.player?.shuffleSupported ?? false
                            width: 30; height: 30; radius: 15
                            color: root.player?.shuffle ? Colors.accentSurface : Colors.surfaceSubtle
                            border.width: root.player?.shuffle ? 1 : 0
                            border.color: Colors.accentOutline
                            Text {
                                anchors.centerIn: parent
                                text: "󰒝"
                                color: root.player?.shuffle ? Colors.accentColor : Colors.textMuted
                                font.family: Appearance.iconFont
                                font.pixelSize: 13
                            }
                            StateLayer {
                                anchors.fill: parent; radius: 15
                                onClicked: if (root.player) root.player.shuffle = !root.player.shuffle
                            }
                        }

                        Rectangle {
                            width: 34; height: 34; radius: 17
                            color: Colors.surfaceSubtle
                            border.width: 1
                            border.color: Colors.outline
                            Text { anchors.centerIn: parent; text: "󰒮"; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: 14 }
                            StateLayer { anchors.fill: parent; radius: 17; onClicked: Media.previous() }
                        }

                        Rectangle {
                            width: 38; height: 38; radius: 19
                            color: Colors.accentColor
                            Text {
                                anchors.centerIn: parent
                                text: Media.activePlaying ? "󰏤" : "󰐊"
                                color: Colors.accentForeground
                                font.family: Appearance.iconFont
                                font.pixelSize: 16
                            }
                            StateLayer { anchors.fill: parent; radius: 19; stateColor: Colors.accentForeground; onClicked: Media.togglePlaying() }
                        }

                        Rectangle {
                            width: 34; height: 34; radius: 17
                            color: Colors.surfaceSubtle
                            border.width: 1
                            border.color: Colors.outline
                            Text { anchors.centerIn: parent; text: "󰒭"; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: 14 }
                            StateLayer { anchors.fill: parent; radius: 17; onClicked: Media.next() }
                        }

                        Rectangle {
                            visible: root.player?.loopSupported ?? false
                            readonly property bool isLooping: root.player?.loopState !== MprisLoopState.None
                            width: 30; height: 30; radius: 15
                            color: isLooping ? Colors.accentSurface : Colors.surfaceSubtle
                            border.width: isLooping ? 1 : 0
                            border.color: Colors.accentOutline
                            Text {
                                anchors.centerIn: parent
                                text: root.player?.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
                                color: parent.isLooping ? Colors.accentColor : Colors.textMuted
                                font.family: Appearance.iconFont
                                font.pixelSize: 13
                            }
                            StateLayer {
                                anchors.fill: parent; radius: 15
                                onClicked: {
                                    if (!root.player) return;
                                    if (root.player.loopState === MprisLoopState.None)
                                        root.player.loopState = MprisLoopState.Playlist;
                                    else if (root.player.loopState === MprisLoopState.Playlist)
                                        root.player.loopState = MprisLoopState.Track;
                                    else
                                        root.player.loopState = MprisLoopState.None;
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }
            }

            // Draggable Seek Bar
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                visible: !!root.player && (Media.length > 0 || root.player.positionSupported)

                property real dragRatio: 0

                Text {
                    text: Media.formatTime(seekMouse.pressed ? parent.dragRatio * Media.length : Media.position)
                    color: Colors.textMuted
                    font.family: Appearance.monoFont
                    font.pixelSize: 10
                }

                Item {
                    id: seekTrack
                    Layout.fillWidth: true
                    height: 18

                    readonly property real ratio: seekMouse.pressed
                        ? parent.dragRatio
                        : Math.max(0, Math.min(1, Media.position / Math.max(1, Media.length)))

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: seekMouse.containsMouse || seekMouse.pressed ? 6 : 4
                        radius: height / 2
                        color: Colors.surfaceRaised
                        Behavior on height { NumberAnimation { duration: Appearance.animInstant } }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * seekTrack.ratio
                            radius: parent.radius
                            color: Colors.accentColor
                            Behavior on width {
                                enabled: !seekMouse.pressed
                                NumberAnimation { duration: Appearance.animFast }
                            }
                        }
                    }

                    Rectangle {
                        width: 12; height: 12; radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * seekTrack.ratio - width / 2))
                        color: Colors.foregroundColor
                        scale: seekMouse.containsMouse || seekMouse.pressed ? 1 : 0
                        Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingPop } }
                    }

                    MouseArea {
                        id: seekMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: root.player?.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

                        onPressed: mouse => {
                            if (!root.player?.canSeek || !Media.length) return;
                            Media.userSeeking = true;
                            parent.parent.dragRatio = Math.max(0, Math.min(1, mouse.x / Math.max(1, seekTrack.width)));
                        }
                        onPositionChanged: mouse => {
                            if (!pressed) return;
                            parent.parent.dragRatio = Math.max(0, Math.min(1, mouse.x / Math.max(1, seekTrack.width)));
                        }
                        onReleased: {
                            if (root.player?.canSeek && Media.length)
                                root.player.position = parent.parent.dragRatio * Media.length;
                            Media.userSeeking = false;
                        }
                        onCanceled: Media.userSeeking = false
                    }
                }

                Text {
                    text: Media.formatTime(Media.length)
                    color: Colors.textMuted
                    font.family: Appearance.monoFont
                    font.pixelSize: 10
                }
            }
        }
    }

    // Scrollable device controls & per-app streams
    ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: availableWidth

        ColumnLayout {
            width: parent.width
            spacing: 12

            // Output Device
            PanelCard {
                Layout.fillWidth: true
                implicitHeight: outputSection.implicitHeight + 28

                ColumnLayout {
                    id: outputSection
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        SectionLabel { icon: "󰕾"; text: "Output" }
                        Text {
                            Layout.fillWidth: true
                            text: Audio.sink?.description || Audio.sink?.name || "No output"
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        GlassSlider {
                            Layout.fillWidth: true
                            icon: Audio.volumeIcon
                            iconClickable: true
                            muted: Audio.muted
                            value: Audio.volume
                            onMoved: val => Audio.setVolume(val)
                            onIconClicked: Audio.toggleMute()
                        }

                        GlassButton {
                            icon: Audio.volumeIcon
                            text: Audio.muted ? "Unmute" : "Mute"
                            accent: Audio.muted
                            onClicked: Audio.toggleMute()
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: Audio.sinks.length > 1

                        Repeater {
                            model: Audio.sinks
                            delegate: Rectangle {
                                id: sinkChip
                                required property var modelData
                                readonly property bool isCurrent: Audio.sink?.id === modelData.id
                                implicitWidth: sinkRow.implicitWidth + 20
                                implicitHeight: 28
                                radius: 14
                                color: isCurrent ? Colors.accentSurface : Colors.surfaceSubtle
                                border.width: 1
                                border.color: isCurrent ? Colors.accentOutline : Colors.outline

                                Row {
                                    id: sinkRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: sinkChip.isCurrent ? "󰄬" : "󰕾"
                                        color: sinkChip.isCurrent ? Colors.accentColor : Colors.textMuted
                                        font.family: Appearance.iconFont
                                        font.pixelSize: 11
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: sinkChip.modelData.description || sinkChip.modelData.name || "Output"
                                        color: sinkChip.isCurrent ? Colors.foregroundColor : Colors.textMuted
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeXSmall
                                        font.weight: sinkChip.isCurrent ? Font.Bold : Font.Medium
                                    }
                                }

                                StateLayer {
                                    anchors.fill: parent
                                    radius: 14
                                    onClicked: Audio.setDefaultSink(sinkChip.modelData)
                                }
                            }
                        }
                    }
                }
            }

            // Input / Microphone
            PanelCard {
                Layout.fillWidth: true
                implicitHeight: inputSection.implicitHeight + 28

                ColumnLayout {
                    id: inputSection
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        SectionLabel { icon: "󰍬"; text: "Input" }
                        Text {
                            Layout.fillWidth: true
                            text: Audio.source?.description || Audio.source?.name || "Microphone"
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        GlassSlider {
                            Layout.fillWidth: true
                            icon: Audio.micIcon
                            iconClickable: true
                            muted: Audio.sourceMuted
                            value: Audio.sourceVolume
                            onMoved: val => Audio.setSourceVolume(val)
                            onIconClicked: Audio.toggleSourceMute()
                        }

                        GlassButton {
                            icon: Audio.micIcon
                            text: Audio.sourceMuted ? "Unmute" : "Mute"
                            accent: Audio.sourceMuted
                            onClicked: Audio.toggleSourceMute()
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: Audio.sources.length > 1

                        Repeater {
                            model: Audio.sources
                            delegate: Rectangle {
                                id: srcChip
                                required property var modelData
                                readonly property bool isCurrent: Audio.source?.id === modelData.id
                                implicitWidth: srcRow.implicitWidth + 20
                                implicitHeight: 28
                                radius: 14
                                color: isCurrent ? Colors.accentSurface : Colors.surfaceSubtle
                                border.width: 1
                                border.color: isCurrent ? Colors.accentOutline : Colors.outline

                                Row {
                                    id: srcRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: srcChip.isCurrent ? "󰄬" : "󰍬"
                                        color: srcChip.isCurrent ? Colors.accentColor : Colors.textMuted
                                        font.family: Appearance.iconFont
                                        font.pixelSize: 11
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: srcChip.modelData.description || srcChip.modelData.name || "Input"
                                        color: srcChip.isCurrent ? Colors.foregroundColor : Colors.textMuted
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeXSmall
                                        font.weight: srcChip.isCurrent ? Font.Bold : Font.Medium
                                    }
                                }

                                StateLayer {
                                    anchors.fill: parent
                                    radius: 14
                                    onClicked: Audio.setDefaultSource(srcChip.modelData)
                                }
                            }
                        }
                    }
                }
            }

            // Per-App Volume Streams
            PanelCard {
                Layout.fillWidth: true
                visible: Audio.streams.length > 0
                implicitHeight: appStreamsSection.implicitHeight + 28

                ColumnLayout {
                    id: appStreamsSection
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        SectionLabel { icon: "󰝚"; text: "Applications"; Layout.fillWidth: true }
                        Text {
                            text: `${Audio.streams.length} active`
                            color: Colors.textDim
                            font.family: Appearance.monoFont
                            font.pixelSize: 10
                        }
                    }

                    Repeater {
                        model: Audio.streams
                        delegate: RowLayout {
                            id: streamRow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 8

                            GlassSlider {
                                Layout.fillWidth: true
                                icon: streamRow.modelData.audio?.muted ? "󰝟" : "󰕾"
                                labelText: streamRow.modelData.properties["application.name"] || streamRow.modelData.description || streamRow.modelData.name || "App"
                                muted: streamRow.modelData.audio?.muted ?? false
                                iconClickable: true
                                value: streamRow.modelData.audio?.volume ?? 0
                                onMoved: val => { if (streamRow.modelData.audio) streamRow.modelData.audio.volume = val }
                                onIconClicked: { if (streamRow.modelData.audio) streamRow.modelData.audio.muted = !streamRow.modelData.audio.muted }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                GlassButton {
                    icon: "󰒓"
                    text: "Open pavucontrol"
                    onClicked: Quickshell.execDetached(["pavucontrol"])
                }
            }
        }
    }
}
