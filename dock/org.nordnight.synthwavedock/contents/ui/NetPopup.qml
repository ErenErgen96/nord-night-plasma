import QtQuick
import org.kde.plasma.core as PlasmaCore

// Wi-Fi penceresi; Kroko menüsüyle aynı yöntemle açılır.
PlasmaCore.Dialog {
    id: popup
    property alias content: netContent
    type: PlasmaCore.Dialog.AppletPopup !== undefined ? PlasmaCore.Dialog.AppletPopup : PlasmaCore.Dialog.DialogWindow
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    backgroundHints: PlasmaCore.Dialog.NoBackground
    visible: false
    mainItem: NetContent { id: netContent; onCloseRequested: popup.visible = false }
    property double hiddenAt: 0
    function toggle(anchorItem) {
        if (visible) { visible = false; return; }
        if (Date.now() - hiddenAt < 300) return;
        visualParent = anchorItem;
        visible = true;
        requestActivate();
        netContent.opened();
    }
    onVisibleChanged: {
        if (visible) { netContent.forceActiveFocus(); }
        else { hiddenAt = Date.now(); netContent.closed(); }
    }
}
