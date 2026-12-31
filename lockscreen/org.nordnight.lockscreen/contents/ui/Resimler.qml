import QtQuick

// Parça resimleri: ilk istendiğinde yüklenir, sonra paylaşılır. Yükleme ayrı iş parçacığında.
Item {
    id: r
    visible: false
    property var depo: ({})
    property int bekleyen: 0
    Component { id: res; Image { asynchronous: true; smooth: true; mipmap: true; cache: false; visible: false; onStatusChanged: if (status === Image.Error) console.warn("Nord Night lock screen: missing image", source) } }
    function al(ad) {
        if (ad === "" || ad === "_n") return null;
        if (depo[ad] === undefined) depo[ad] = res.createObject(r, { source: Qt.resolvedUrl("resim/p/" + ad + ".png") });
        return depo[ad];
    }
    function hazirla(l) { for (var i = 0; i < l.length; i++) { al(l[i]); al(l[i] + "_n"); } }
    // hepsi sırayla, arka planda: bir poz ilk kez gelince resim hazır olsun
    property var sira: []
    function hepsi(l) { var q = []; for (var i = 0; i < l.length; i++) { q.push(l[i]); q.push(l[i] + "_n"); } sira = q; }
    Timer { interval: 60; repeat: true; running: r.sira.length > 0; onTriggered: { var q = r.sira; for (var i = 0; i < 4 && q.length > 0; i++) r.al(q.shift()); r.sira = q; } }
}
