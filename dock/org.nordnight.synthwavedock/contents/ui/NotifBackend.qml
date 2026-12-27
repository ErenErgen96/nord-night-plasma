import QtQuick
import QtQml.Models
import org.kde.notificationmanager as NotificationManager

// Bildirim geçmişini okur. Bildirim servisini (ve açılan baloncukları) Plasma'nın kendi
// "Bildirimler" öğesi çalıştırmaya devam eder; burası yalnızca okur ve temizler.
// Yüklenemezse main.qml zili gizler, servis etkilenmez.
Item {
    id: be

    property double lastSeen: 0        // main.qml ayardan doldurur (ms)

    readonly property alias model: notifs
    readonly property int total: notifs.count
    property int unread: 0

    NotificationManager.Notifications {
        id: notifs
        showExpired: true
        showDismissed: true
        showJobs: false
        limit: 200          // performans v1: geçmiş uzadıkça zil sonsuza kadar büyümesin
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    // okunmamış: son bakıştan sonra gelenler
    Instantiator {
        id: times
        model: notifs
        delegate: QtObject {
            readonly property double t: model.created ? new Date(model.created).getTime() : 0
            onTChanged: recountTimer.restart()
        }
        onObjectAdded: recountTimer.restart()
        onObjectRemoved: recountTimer.restart()
    }
    Timer { id: recountTimer; interval: 50; onTriggered: be.recount() }
    function recount() {
        var n = 0;
        for (var i = 0; i < times.count; ++i) {
            var o = times.objectAt(i);
            if (o && o.t > be.lastSeen)
                ++n;
        }
        be.unread = n;
    }
    onLastSeenChanged: recount()

    function close(row) {
        notifs.close(notifs.index(row, 0));
    }
    function activate(row) {
        try {
            notifs.invokeDefaultAction(notifs.index(row, 0), NotificationManager.Notifications.Close);
        } catch (e) {
            try { notifs.invokeDefaultAction(notifs.index(row, 0)); } catch (e2) {}
        }
    }
    function clearAll() {
        try {
            notifs.clear(NotificationManager.Notifications.ClearExpired | NotificationManager.Notifications.ClearNonExpired);
        } catch (e) {
            for (var i = notifs.count - 1; i >= 0; --i)
                notifs.close(notifs.index(i, 0));
        }
    }

    Component.onCompleted: recount()
}
