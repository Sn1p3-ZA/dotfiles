pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // Main Mpris object that provides all players
    property var mpris: Mpris

    // The currently active/selected player
    property var activePlayer: null

    // List of all available players
    property var players: mpris.players

    // Control whether position monitoring is active (for performance)
    property bool monitoringEnabled: false

    // Automatically select the first playing player, or the first available player
    property var autoPlayer: {
        // First check for playing players
        for (var i = 0; i < players.values.length; i++) {
            if (players.values[i].playbackState === MprisPlaybackState.Playing) {
                return players.values[i];
            }
        }
        // Otherwise return the first player if available
        return players.values.length > 0 ? players.values[0] : null;
    }

    // Use activePlayer if set, otherwise use autoPlayer
    property var currentPlayer: activePlayer ?? autoPlayer

    // Convenience properties that delegate to currentPlayer
    property bool hasPlayer: currentPlayer !== null
    property string identity: hasPlayer ? currentPlayer.identity : ""
    property string trackTitle: hasPlayer ? (currentPlayer.trackTitle || "No Title") : "No Player"
    property string trackArtist: hasPlayer ? (currentPlayer.trackArtist || "Unknown Artist") : ""
    property string trackArtUrl: hasPlayer ? currentPlayer.trackArtUrl : ""
    property var playbackState: hasPlayer ? currentPlayer.playbackState : MprisPlaybackState.Stopped
    property bool isPlaying: hasPlayer && currentPlayer.playbackState === MprisPlaybackState.Playing
    property bool isPaused: hasPlayer && currentPlayer.playbackState === MprisPlaybackState.Paused
    property bool isStopped: hasPlayer && currentPlayer.playbackState === MprisPlaybackState.Stopped

    property bool isStream: hasPlayer && ((currentPlayer.metadata["xesam:url"] || "").toLowerCase().indexOf("kick") !== -1 || (currentPlayer.metadata["xesam:url"] || "").toLowerCase().indexOf("twitch") !== -1)
    property string streamPlatform: hasPlayer && isStream ? (currentPlayer.metadata["xesam:url"].toLowerCase().indexOf("kick") !== -1 ? "Kick" : (currentPlayer.metadata["xesam:url"].toLowerCase().indexOf("twitch") !== -1 ? "Twitch" : "Unknown")) : ""

    // Position and length (in seconds with millisecond precision)
    property real position: hasPlayer && currentPlayer.positionSupported ? currentPlayer.position : 0
    property real length: hasPlayer && currentPlayer.lengthSupported ? currentPlayer.length : 0

    // Volume (0.0 to 1.0)
    property real volume: hasPlayer && currentPlayer.volumeSupported ? currentPlayer.volume : 1.0

    // Shuffle and loop
    property bool shuffle: hasPlayer && currentPlayer.shuffleSupported ? currentPlayer.shuffle : false
    property var loopState: hasPlayer && currentPlayer.loopSupported ? currentPlayer.loopState : MprisLoopState.None

    // Capability flags
    property bool canControl: hasPlayer && currentPlayer.canControl
    property bool canPlay: hasPlayer && currentPlayer.canPlay
    property bool canPause: hasPlayer && currentPlayer.canPause
    property bool canGoNext: hasPlayer && currentPlayer.canGoNext
    property bool canGoPrevious: hasPlayer && currentPlayer.canGoPrevious
    property bool canSeek: hasPlayer && currentPlayer.canSeek
    property bool canTogglePlaying: hasPlayer && currentPlayer.canTogglePlaying
    property string desktopEntry: hasPlayer ? (currentPlayer.desktopEntry || "") : ""
    property bool canLaunchFromDesktopEntry: desktopEntry !== ""
    property bool canOpenApp: hasPlayer && (currentPlayer.canRaise || canLaunchFromDesktopEntry)

    // Player count
    property int playerCount: players.values.length

    // Custom signals with unique names
    signal mprisTrackChanged()
    signal mprisPlaybackStateChanged()
    signal mprisPlayerChanged()

    // Connect to active player signals
    Connections {
        target: currentPlayer
        enabled: hasPlayer

        function onTrackChanged() {
            root.mprisTrackChanged();
        }

        function onPlaybackStateChanged() {
            root.mprisPlaybackStateChanged();
        }
    }

    // Monitor player changes
    onCurrentPlayerChanged: {
        mprisPlayerChanged();
    }

    // Actively monitor position changes for smooth updates
    FrameAnimation {
        // only emit the signal when the position is actually changing.
        running: monitoringEnabled && currentPlayer && currentPlayer.playbackState === MprisPlaybackState.Playing
        // emit the positionChanged signal every frame.
        onTriggered: if (currentPlayer) currentPlayer.positionChanged()
    }

    Timer {
        // only emit the signal when the position is actually changing.
        running: monitoringEnabled && currentPlayer && currentPlayer.playbackState === MprisPlaybackState.Playing
        // Make sure the position updates at least once per second.
        interval: 1000
        repeat: true
        // emit the positionChanged signal every second.
        onTriggered: if (currentPlayer) currentPlayer.positionChanged()
    }

    // Control functions
    function play() {
        if (hasPlayer && canPlay) {
            currentPlayer.play();
        }
    }

    function pause() {
        if (hasPlayer && canPause) {
            currentPlayer.pause();
        }
    }

    function togglePlaying() {
        if (hasPlayer && canTogglePlaying) {
            currentPlayer.togglePlaying();
        }
    }

    function stop() {
        if (hasPlayer && canControl) {
            currentPlayer.stop();
        }
    }

    function next() {
        if (hasPlayer && canGoNext) {
            currentPlayer.next();
        }
    }

    function previous() {
        if (hasPlayer && canGoPrevious) {
            currentPlayer.previous();
        }
    }

    function seek(offset) {
        if (hasPlayer && canSeek) {
            currentPlayer.seek(offset);
        }
    }

    function setPosition(pos) {
        if (hasPlayer && canSeek) {
          currentPlayer.position=pos;
        }
    }

    function setVolume(vol) {
        if (hasPlayer && canControl && currentPlayer.volumeSupported) {
            currentPlayer.volume = Math.max(0.0, Math.min(1.0, vol));
        }
    }

    function toggleShuffle() {
        if (hasPlayer && canControl && currentPlayer.shuffleSupported) {
            currentPlayer.shuffle = !currentPlayer.shuffle;
        }
    }

    function cycleLoopState() {
        if (hasPlayer && canControl && currentPlayer.loopSupported) {
            switch (currentPlayer.loopState) {
                case MprisLoopState.None:
                    currentPlayer.loopState = MprisLoopState.Track;
                    break;
                case MprisLoopState.Track:
                    currentPlayer.loopState = MprisLoopState.Playlist;
                    break;
                case MprisLoopState.Playlist:
                    currentPlayer.loopState = MprisLoopState.None;
                    break;
            }
        }
    }

    function raise() {
        if (hasPlayer && currentPlayer.canRaise) {
            currentPlayer.raise();
        }
    }

    function openApp() {
        if (!hasPlayer) {
            return;
        }

        if (currentPlayer.canRaise) {
            currentPlayer.raise();
            return;
        }

        if (canLaunchFromDesktopEntry) {
            var entryRaw = desktopEntry;
            var entryNoSuffix = entryRaw.toLowerCase().endsWith(".desktop") ? entryRaw.slice(0, -8) : entryRaw;
            var launchCmd = "gtk-launch " + shellQuote(entryRaw);

            if (entryNoSuffix !== entryRaw) {
                launchCmd += " || gtk-launch " + shellQuote(entryNoSuffix);
            }

            launchCmd += " || " + shellQuote(entryNoSuffix);
            Quickshell.execDetached(["sh", "-lc", launchCmd]);
        }
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\"'\"'") + "'";
    }

    function quit() {
        if (hasPlayer && currentPlayer.canQuit) {
            currentPlayer.quit();
        }
    }

    // Helper function to select a specific player by index
    function selectPlayer(index) {
        if (index >= 0 && index < players.values.length) {
            activePlayer = players.values[index];
        }
    }

    // Helper function to select a specific player by identity
    function selectPlayerByIdentity(identity) {
        for (var i = 0; i < players.values.length; i++) {
            if (players.values[i].identity === identity) {
                activePlayer = players.values[i];
                return true;
            }
        }
        return false;
    }

    // Helper function to get all player identities
    function getPlayerIdentities() {
        var identities = [];
        for (var i = 0; i < players.values.length; i++) {
            identities.push(players.values[i].identity);
        }
        return identities;
    }

    // Reset to automatic player selection
    function resetPlayerSelection() {
        activePlayer = null;
    }

    // Format time in MM:SS or HH:MM:SS format
    function formatTime(seconds) {
        if (isNaN(seconds) || seconds < 0) return "0:00";
        
        var hours = Math.floor(seconds / 3600);
        var minutes = Math.floor((seconds % 3600) / 60);
        var secs = Math.floor(seconds % 60);
        
        if (hours > 0) {
            return hours + ":" + 
                   (minutes < 10 ? "0" : "") + minutes + ":" + 
                   (secs < 10 ? "0" : "") + secs;
        } else {
            return minutes + ":" + (secs < 10 ? "0" : "") + secs;
        }
    }

    // Get position percentage (0-100)
    function getPositionPercent() {
        if (!hasPlayer || length <= 0) return 0;
        // console.log("Calculating position percent:", position, length);
        return (position / length) * 100;
    }
}
