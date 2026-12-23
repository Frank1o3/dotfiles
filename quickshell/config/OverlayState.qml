pragma Singleton
import QtQuick
import Quickshell

// Central overlay visibility and in-process navigation hub.
// Eliminates spawning `qs ipc call` subprocesses for same-shell actions and
// coordinates mutually exclusive overlays cleanly.
Singleton {
    id: root

    property bool launcherMapped: false
    property bool wallpaperPickerMapped: false
    property bool powerMenuMapped: false
    property bool cheatsheetMapped: false
    property bool emojiPickerMapped: false
    property bool polkitMapped: false

    readonly property bool barHidden: wallpaperPickerMapped || powerMenuMapped || cheatsheetMapped || polkitMapped
    readonly property bool anyModalOpen: launcherMapped || wallpaperPickerMapped || powerMenuMapped || cheatsheetMapped || emojiPickerMapped || polkitMapped

    // Direct in-process signals consumed by each overlay Scope
    signal launcherToggleRequested()
    signal launcherCloseRequested()
    signal wallpaperToggleRequested()
    signal wallpaperCloseRequested()
    signal powerMenuToggleRequested()
    signal powerMenuCloseRequested()
    signal cheatsheetToggleRequested()
    signal cheatsheetCloseRequested()
    signal emojiToggleRequested()
    signal emojiCloseRequested()
    signal lockRequested()
    signal appearanceToggleRequested()
    signal appearanceCloseRequested()

    function closeModalsExcept(keep) {
        if (keep !== "launcher" && launcherMapped) launcherCloseRequested();
        if (keep !== "wallpaper" && wallpaperPickerMapped) wallpaperCloseRequested();
        if (keep !== "powermenu" && powerMenuMapped) powerMenuCloseRequested();
        if (keep !== "cheatsheet" && cheatsheetMapped) cheatsheetCloseRequested();
        if (keep !== "emoji" && emojiPickerMapped) emojiCloseRequested();
        if (keep !== "appearance") appearanceCloseRequested();
    }

    function closeAllModals() {
        closeModalsExcept("");
    }

    function toggleLauncher() {
        closeModalsExcept("launcher");
        PanelState.closeAll();
        launcherToggleRequested();
    }

    function toggleWallpaper() {
        closeModalsExcept("wallpaper");
        PanelState.closeAll();
        wallpaperToggleRequested();
    }

    function togglePowerMenu() {
        closeModalsExcept("powermenu");
        PanelState.closeAll();
        powerMenuToggleRequested();
    }

    function toggleCheatsheet() {
        closeModalsExcept("cheatsheet");
        PanelState.closeAll();
        cheatsheetToggleRequested();
    }

    function toggleEmoji() {
        closeModalsExcept("emoji");
        PanelState.closeAll();
        emojiToggleRequested();
    }

    function toggleAppearance() {
        closeModalsExcept("appearance");
        PanelState.closeAll();
        appearanceToggleRequested();
    }

    function lock() {
        closeAllModals();
        PanelState.closeAll();
        lockRequested();
    }
}
