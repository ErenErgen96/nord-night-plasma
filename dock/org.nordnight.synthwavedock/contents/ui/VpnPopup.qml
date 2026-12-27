import QtQuick
import org.kde.plasma.core as PlasmaCore

// VPN sunucu penceresi (VPN yazısına sağ tık); Kroko menüsüyle aynı yöntemle açılır.
PlasmaCore.Dialog {
    id: popup
    property alias content: vpnContent
    type: PlasmaCore.Dialog.AppletPopup !== undefined ? PlasmaCore.Dialog.AppletPopup : PlasmaCore.Dialog.DialogWindow
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    backgroundHints: PlasmaCore.Dialog.NoBackground
    visible: false
    mainItem: VpnContent { id: vpnContent; onCloseRequested: popup.visible = false }
    property double hiddenAt: 0
    function toggle(anchorItem) {
        if (visible) { visible = false; return; }
        if (Date.now() - hiddenAt < 300) return;
        visualParent = anchorItem;
        visible = true;
        requestActivate();
        vpnContent.opened();
    }
    onVisibleChanged: {
        if (!visible) hiddenAt = Date.now();
    }
}
