import QtQuick
import org.kde.plasma.core as PlasmaCore

// Bildirim geçmişi penceresi; Kroko menüsüyle aynı yöntemle açılır.
PlasmaCore.Dialog {
    id: popup
    property alias content: notifContent
    type: PlasmaCore.Dialog.AppletPopup !== undefined ? PlasmaCore.Dialog.AppletPopup : PlasmaCore.Dialog.DialogWindow
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    backgroundHints: PlasmaCore.Dialog.NoBackground
    visible: false
    mainItem: NotifContent { id: notifContent; onCloseRequested: popup.visible = false }
    property double hiddenAt: 0
    signal opened()
    function toggle(anchorItem) {
        if (visible) { visible = false; return; }
        if (Date.now() - hiddenAt < 300) return;
        visualParent = anchorItem;
        visible = true;
        requestActivate();
        popup.opened();
    }
    onVisibleChanged: {
        if (visible) { notifContent.forceActiveFocus(); }
        else { hiddenAt = Date.now(); }
    }
}
