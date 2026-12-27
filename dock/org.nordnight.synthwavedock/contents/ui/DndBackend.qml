import QtQuick
import org.kde.notificationmanager as NotificationManager

// Rahatsız etme: Plasma'nın Bildirimler öğesiyle aynı ayarı kullanır (notificationsInhibitedUntil).
// Açınca Plasma'daki "kapatana kadar" seçeneği gibi bir yıl sonrasına kurulur. Yüklenemezse kutu gizlenir.
Item {
    id: d
    property bool on: false

    NotificationManager.Settings { id: s }

    function check() {
        var u = s.notificationsInhibitedUntil;
        var t = (u && u.getTime) ? u.getTime() : NaN;
        d.on = (!isNaN(t) && Date.now() < t) || s.notificationsInhibitedByApplication === true;
    }
    function setOn(v) {
        if (v) {
            var dt = new Date();
            dt.setFullYear(dt.getFullYear() + 1);
            s.notificationsInhibitedUntil = dt;
        } else {
            s.notificationsInhibitedUntil = undefined;
            try { s.revokeApplicationInhibitions(); } catch (e) {}
        }
        s.save();
        check();
    }
    Connections {
        target: s
        ignoreUnknownSignals: true
        function onNotificationsInhibitedUntilChanged() { d.check(); }
        function onNotificationsInhibitedByApplicationChanged() { d.check(); }
    }
    Component.onCompleted: check()
}
