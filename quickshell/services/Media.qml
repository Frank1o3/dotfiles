pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Single source of truth for MPRIS media state across bar, panel, Cava, and lockscreen.
// Automatically prioritizes a currently playing player unless the user selects one manually.
Singleton {
    id: root

    readonly property var players: Mpris.players.values
    property int manualPlayerIndex: -1
    property bool userSeeking: false

    readonly property MprisPlayer activePlayer: {
        if (players.length === 0) return null;
        if (manualPlayerIndex >= 0 && manualPlayerIndex < players.length)
            return players[manualPlayerIndex];
        const playing = players.find(p => p.playbackState === MprisPlaybackState.Playing || p.isPlaying);
        return playing ?? players[0];
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool isPlaying: players.some(p => p.playbackState === MprisPlaybackState.Playing || p.isPlaying)
    readonly property bool activePlaying: activePlayer ? (activePlayer.playbackState === MprisPlaybackState.Playing || activePlayer.isPlaying) : false

    readonly property string title: activePlayer?.trackTitle ?? ""
    readonly property string artist: activePlayer?.trackArtist ?? ""
    readonly property string album: activePlayer?.trackAlbum ?? ""
    readonly property string artUrl: activePlayer?.trackArtUrl ?? ""
    readonly property string identity: activePlayer?.identity ?? ""

    readonly property real position: activePlayer?.position ?? 0
    readonly property real length: activePlayer?.length ?? 0

    function selectPlayer(index) {
        if (index >= 0 && index < players.length)
            manualPlayerIndex = index;
    }

    function togglePlaying() {
        activePlayer?.togglePlaying();
    }

    function next() {
        activePlayer?.next();
    }

    function previous() {
        activePlayer?.previous();
    }

    function formatTime(seconds) {
        if (!seconds || isNaN(seconds) || seconds <= 0) return "0:00";
        const totalSeconds = Math.floor(seconds);
        const mins = Math.floor(totalSeconds / 60);
        const secs = totalSeconds % 60;
        return `${mins}:${secs < 10 ? "0" : ""}${secs}`;
    }

    onPlayersChanged: {
        if (manualPlayerIndex >= players.length)
            manualPlayerIndex = -1;
    }

    // One shared 250ms position ticker while playing and not dragging seek bar
    Timer {
        interval: 250
        repeat: true
        running: !!root.activePlayer
            && root.activePlayer.positionSupported
            && root.activePlaying
            && !root.userSeeking
        onTriggered: root.activePlayer.positionChanged()
    }
}
