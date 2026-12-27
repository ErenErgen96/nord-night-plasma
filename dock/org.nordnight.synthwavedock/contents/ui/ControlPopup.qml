import QtQuick
import org.kde.plasma.core as PlasmaCore

// Kontrol paneli penceresi; Kroko menüsü ve Wi-Fi penceresiyle aynı yöntemle açılır.
PlasmaCore.Dialog {
    id: popup
    property alias content: cc
    type: PlasmaCore.Dialog.AppletPopup !== undefined ? PlasmaCore.Dialog.AppletPopup : PlasmaCore.Dialog.DialogWindow
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    backgroundHints: PlasmaCore.Dialog.NoBackground
    visible: false
    mainItem: ControlContent { id: cc; onCloseRequested: popup.visible = false }
    property double hiddenAt: 0
    function toggle(anchorItem) {
        if (visible) { visible = false; return; }
        if (Date.now() - hiddenAt < 300) return;   // dişliye tıklayınca kapanıp hemen yeniden açılmasın
        visualParent = anchorItem;
        visible = true;
        requestActivate();
        cc.opened();
    }
    onVisibleChanged: {
        if (visible) { cc.forceActiveFocus(); }
        else { hiddenAt = Date.now(); cc.closed(); }
    }
}
