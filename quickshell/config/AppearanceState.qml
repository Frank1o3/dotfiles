pragma Singleton
import Quickshell

Singleton {
    id: root
    property bool visible: false

    function show() {
        OverlayState.closeAllModals();
        PanelState.closeAll();
        visible = true;
    }

    function hide() {
        visible = false;
    }

    function toggle() {
        visible ? hide() : show();
    }
}
