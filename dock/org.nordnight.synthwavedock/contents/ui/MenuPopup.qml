import QtQuick
import org.kde.plasma.core as PlasmaCore

// Menü penceresi: Plasma'nın açılır penceresi, kendi arka planı olmadan.
// İçini MenuContent çizer, bu dosya sadece açıp kapatır.
PlasmaCore.Dialog {
    id: popup

    property alias content: menuContent

    type: PlasmaCore.Dialog.AppletPopup !== undefined ? PlasmaCore.Dialog.AppletPopup : PlasmaCore.Dialog.DialogWindow
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    backgroundHints: PlasmaCore.Dialog.NoBackground
    visible: false

    mainItem: MenuContent {
        id: menuContent
        onCloseRequested: popup.visible = false
    }

    property double hiddenAt: 0
    function toggle(anchorItem) {
        if (visible) {
            visible = false;
            return;
        }
        // Kroko'ya tıklamak pencereyi zaten kapattıysa hemen geri açma
        if (Date.now() - hiddenAt < 300)
            return;
        visualParent = anchorItem;
        visible = true;
        requestActivate();
        menuContent.opened();
    }
    onVisibleChanged: {
        if (visible)
            popup.focusTimer.restart();
        else
            hiddenAt = Date.now();
    }
    // pencere etkinleştikten hemen sonra arama kutusuna odak ver
    // Dialog'un içine yalnızca mainItem girebilir, zamanlayıcı bir özellik olarak duruyor.
    property Timer focusTimer: Timer {
        interval: 60
        onTriggered: {
            popup.requestActivate();
            popup.content.focusSearch();
        }
    }
}
