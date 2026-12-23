pragma Singleton
import Quickshell
import Quickshell.Hyprland

Singleton {
    property var screens: ({})
    readonly property bool anyOpen: Object.keys(screens).length > 0

    function focusedScreenName() {
        return Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "application";
    }

    function isOpen(screenName) {
        return !!screens[screenName];
    }

    function pageFor(screenName) {
        return screens[screenName]?.page ?? "home";
    }

    function setPage(screenName, page) {
        if (!isOpen(screenName))
            return;
        page = page || "home";
        if (pageFor(screenName) === page)
            return;
        const copy = Object.assign({}, screens);
        copy[screenName] = { page: page };
        screens = copy;
    }

    function setOpen(screenName, open, page) {
        const copy = Object.assign({}, screens);
        if (open) {
            AppWindowState.close(screenName);
            OverlayState.closeAllModals();
            copy[screenName] = { page: page || pageFor(screenName) };
        } else {
            delete copy[screenName];
        }
        screens = copy;
    }

    function toggle(screenName, page) {
        if (isOpen(screenName)) {
            if (page && pageFor(screenName) !== page)
                setPage(screenName, page);
            else
                close(screenName);
        } else {
            setOpen(screenName, true, page || "home");
        }
    }

    function openToPage(screenName, page) {
        AppWindowState.close(screenName);
        OverlayState.closeAllModals();
        const copy = Object.assign({}, screens);
        copy[screenName] = { page: page || "home" };
        screens = copy;
    }

    function close(screenName) {
        AppWindowState.close(screenName);
        if (!(screenName in screens))
            return;
        const copy = Object.assign({}, screens);
        delete copy[screenName];
        screens = copy;
    }

    function closeAll() {
        AppWindowState.closeAll();
        screens = ({});
    }
}
