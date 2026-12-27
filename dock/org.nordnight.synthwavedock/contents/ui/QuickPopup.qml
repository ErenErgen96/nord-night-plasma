import QtQuick
import org.kde.plasma.core as PlasmaCore

// Ses ve Bluetooth menüsü; Kroko menüsüyle aynı yöntemle açılır.
PlasmaCore.Dialog {
    id: popup
    property alias content: quickContent
    property string owner: ""
    type: PlasmaCore.Dialog.AppletPopup !== undefined ? PlasmaCore.Dialog.AppletPopup : PlasmaCore.Dialog.DialogWindow
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    backgroundHints: PlasmaCore.Dialog.NoBackground
    visible: false
    mainItem: QuickContent { id: quickContent; onCloseRequested: popup.visible = false }
    property double hiddenAt: 0
    function toggle(anchorItem, who) {
        if (visible && owner === who) { visible = false; return; }
        if (Date.now() - hiddenAt < 300 && owner === who) return;
        owner = who;
        visualParent = anchorItem;
        visible = true;
        requestActivate();
    }
    onVisibleChanged: {
        if (visible) { quickContent.forceActiveFocus(); }
        else { hiddenAt = Date.now(); }
    }
}
