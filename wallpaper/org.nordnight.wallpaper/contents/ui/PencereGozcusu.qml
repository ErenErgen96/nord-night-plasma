import QtQuick
import org.kde.taskmanager as TaskManager

// Ne zaman dinlenelim? (performans v2; Nord Gece v3'te "onde" kuralı eklendi)
// - Duvar kağıdı (onde: true): yalnızca O AN ÖNDE DURAN (etkin) pencere ekranı kaplıyorsa dur
//   (büyütülmüş, tam ekran ya da ekranı baştan sona kaplayan). Arkada büyütülmüş bir Zen ya da
//   oyun durdurmaz; Spectacle (ekran görüntüsü) hiç durdurmaz.
// - Masaüstündeki widget: bu ekranda, bu sanal masaüstünde masaüstünü örten bir pencere varsa
//   (simge durumunda olmayan büyütülmüş, tam ekran ya da ekranı baştan sona kaplayan) dur.
// - Paneldeki widget (dock): panel büyütülmüş pencerede de görünür; yalnızca ETKİN pencere
//   ekranın tamamını kaplıyorsa dur. Bu, gerçek tam ekranı da, büyütülmüş ya da büyütülmemiş
//   "kenarlıksız tam ekran" oyunları da (Proton / XWayland dahil) yakalar. Panel yer ayırdığı
//   için normal büyütülmüş bir pencere (ör. Zen) ekranın tamamını kaplamaz, dock çalışmaya devam eder.
// KWin'in pencere listesini Plasma'nın görev yöneticisi modülünden okur; Wayland'de çalışır,
// komut çalıştırmaz, hiçbir şeyi değiştirmez.
//
// Tanı: durum her değiştiğinde günlüğe bir satır yazar. Görmek için:
//   journalctl --user -f -o cat | grep --line-buffered PencereGozcusu
Item {
    id: g

    property string name: ""                      // günlükte hangi widget olduğu
    property bool onPanel: false
    property bool onde: false
    property rect screenGeometry: Qt.rect(0, 0, 0, 0)
    property bool enabled: true

    readonly property bool paused: enabled && (onde ? activeCovers : (onPanel ? activeFullScreen : covered))
    property bool activeCovers: false       // etkin pencere büyütülmüş / tam ekran / ekranı kaplıyor
    property bool covered: false            // masaüstünü örten pencere var
    property bool activeFullScreen: false   // etkin pencere ekranın tamamını kaplıyor
    property string lastInfo: ""            // son algılanan etkin pencere (tanı için)

    visible: false
    width: 0
    height: 0

    // Ekran: Plasma'nın verdiği alan, yoksa bu öğenin durduğu ekran
    readonly property rect scr: (screenGeometry.width > 0 && screenGeometry.height > 0)
        ? screenGeometry : Qt.rect(Screen.virtualX, Screen.virtualY, Screen.width, Screen.height)

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: act }

    TaskManager.TasksModel {
        id: tm
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: g.screenGeometry.width > 0
        screenGeometry: g.screenGeometry
        virtualDesktop: vdi.currentDesktop
        activity: act.currentActivity

        onCountChanged: settle.restart()
        onDataChanged: settle.restart()
        onModelReset: settle.restart()
        onRowsInserted: settle.restart()
        onRowsRemoved: settle.restart()
    }

    // pencere açılıp kapanırken kısa bir an bekle, gidip gelmesin
    Timer {
        id: settle
        interval: 300
        onTriggered: g.recount()
    }
    // güvenlik ağı: bazı (XWayland) pencerelerde boyut değişimi haber verilmeyebilir
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: g.recount()
    }

    // pencere ekranın tamamını kaplıyor mu (kenarlarda birkaç piksel pay)
    function _covers(geo) {
        var s = g.scr;
        if (!geo || !(s.width > 0) || !(geo.width > 0))
            return false;
        var tol = 4;
        return geo.x <= s.x + tol && geo.y <= s.y + tol
            && geo.x + geo.width >= s.x + s.width - tol
            && geo.y + geo.height >= s.y + s.height - tol;
    }
    function _geoText(geo) {
        return geo ? Math.round(geo.width) + "x" + Math.round(geo.height) + "+" + Math.round(geo.x) + "+" + Math.round(geo.y) : "?";
    }

    function recount() {
        var cov = false, full = false, front = false, info = "yok";
        var R = TaskManager.AbstractTasksModel;
        for (var r = 0; r < tm.count; ++r) {
            var idx = tm.makeModelIndex(r);
            if (tm.data(idx, R.IsLauncher) === true || tm.data(idx, R.IsStartup) === true)
                continue;
            var active = tm.data(idx, R.IsActive) === true;
            var mn = tm.data(idx, R.IsMinimized) === true;
            var fs = tm.data(idx, R.IsFullScreen) === true;
            var mx = tm.data(idx, R.IsMaximized) === true;
            var geo = tm.data(idx, R.Geometry);
            var fill = g._covers(geo);
            if (active) {
                info = String(tm.data(idx, R.AppId) || tm.data(idx, Qt.DisplayRole) || "?")
                     + " tamEkran=" + fs + " buyutulmus=" + mx + " ekraniKapliyor=" + fill
                     + " simge=" + mn + " boyut=" + g._geoText(geo);
            }
            if (mn)
                continue;
            if (active && (fs || mx || fill) && !/spectacle/i.test(String(tm.data(idx, R.AppId) || "")))
                front = true;
            if (fs || mx || fill)
                cov = true;
            if (active && (fs || fill))
                full = true;
        }
        var changed = cov !== g.covered || full !== g.activeFullScreen || front !== g.activeCovers || info !== g.lastInfo;
        g.covered = cov;
        g.activeCovers = front;
        g.activeFullScreen = full;
        g.lastInfo = info;
        if (changed)
            console.warn("PencereGozcusu[" + g.name + "] " + (g.paused ? "DURDU" : "calisiyor")
                         + " (" + (g.onde ? "duvar" : (g.onPanel ? "panel" : "masaustu")) + ") ortulu=" + cov + " etkinTamEkran=" + full
                         + (g.onde ? " ondeKapliyor=" + front : "") + " ekran=" + g._geoText(g.scr) + " | etkin: " + info);
    }

    Component.onCompleted: settle.restart()
}
