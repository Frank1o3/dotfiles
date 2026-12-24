pragma Singleton
import Quickshell

Singleton {
    property var openApps: ({})

    function appFor(screenName) {
        return openApps[screenName]?.appName ?? "";
    }

    function anchorFor(screenName) {
        return openApps[screenName]?.anchorX ?? -1;
    }

    function isExpanded(screenName) {
        return openApps[screenName]?.expanded ?? false;
    }

    function isOpen(screenName) {
        return appFor(screenName).length > 0;
    }

    function appCount(appName) {
        return Object.values(openApps).filter(entry => entry?.appName === appName).length;
    }

    function open(appName, screenName, anchorX) {
        if (!AppRegistry.get(appName))
            return;
        screenName = screenName || PanelState.focusedScreenName();
        OverlayState.closeAllModals();
        PanelState.close(screenName);
        const copy = Object.assign({}, openApps);
        copy[screenName] = { appName: appName, anchorX: anchorX ?? -1, expanded: false };
        openApps = copy;
    }

    function setExpanded(screenName, expanded) {
        if (!(screenName in openApps) || isExpanded(screenName) === expanded)
            return;
        const copy = Object.assign({}, openApps);
        copy[screenName] = Object.assign({}, openApps[screenName], { expanded: expanded });
        openApps = copy;
    }

    function close(screenName) {
        if (!(screenName in openApps))
            return;
        const copy = Object.assign({}, openApps);
        delete copy[screenName];
        openApps = copy;
    }

    function closeAll() {
        openApps = ({});
    }
}
