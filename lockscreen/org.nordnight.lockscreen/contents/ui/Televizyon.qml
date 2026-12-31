import QtQuick
import "kanallar/Kanallar.js" as K

// Şömine rafındaki tüplü televizyon. Kanallar "kanallar" klasöründe ayrı ayrı dosyalardır; yeni kanal eklemek için
// Kanal.qml'den türeyen bir dosya yazıp adını Kanallar.js listesine eklemek yeter.
Item {
    id: tv
    property var oda; property var s
    property bool acik: false
    property int kanal: 0
    property real parazit: 0              // fırtınada yayın karlanır
    readonly property int kanalN: K.L.length
    signal komik()                        // kanal "şimdi gülünür" dedi
    property real ac: 0                   // tüpün açılıp kapanması
    property real gecis: 0                // kanal değişirken kısa karlanma
    property real t: 0
    property real parlak: 0.7             // yayının o anki ortalama parlaklığı
    property real isikG: 0; property color renkG: "#9fb8e0"
    // ekranın köşeleri, oda resmine göre 0..1 (tvkose.py yazar): sol üst, sağ üst, sağ alt, sol alt
    readonly property var ks: /*KOSE*/[0.75386, 0.32572, 0.82789, 0.31877, 0.82789, 0.42321, 0.75386, 0.42484]/*KOSE*/
    readonly property real x0: Math.min(ks[0], ks[6]) - 0.002; readonly property real x1: Math.max(ks[2], ks[4]) + 0.002
    readonly property real y0: Math.min(ks[1], ks[3]) - 0.002; readonly property real y1: Math.max(ks[5], ks[7]) + 0.002
    function kx(v) { return (v - x0) / (x1 - x0); }
    function ky(v) { return (v - y0) / (y1 - y0); }
    anchors.fill: parent; z: 29
    onKanalChanged: gecis = 1
    onAcikChanged: if (acik) gecis = 0.9
    function ilerle(dt) {
        t = (t + dt) % 20000;
        ac = Math.max(0, Math.min(1, ac + (acik ? dt / 0.75 : -dt / 0.40)));
        gecis = Math.max(0, gecis - dt / 0.55);
        var k = yuk.item; if (k && ac > 0) k.ilerle(dt);
        var kr = Math.max(gecis, parazit * (0.55 + 0.45 * Math.sin(t * 3.1 + Math.sin(t * 7.0)))), h = k ? k.isik : Qt.rgba(0.6, 0.7, 0.9, 1), p = k ? k.guc : 0.5;
        renkG = Qt.rgba(h.r + (0.75 - h.r) * kr, h.g + (0.80 - h.g) * kr, h.b + (0.90 - h.b) * kr, 1);
        var hed = ac * (p * (1 - kr) + 0.42 * kr) * (1 + 0.05 * Math.sin(t * 19) + 0.09 * kr * Math.sin(t * 41));
        isikG += (hed - isikG) * Math.min(1, dt * 14); if (isikG < 0.002) isikG = 0;
        oda.tv = isikG; oda.tvRenk = renkG;
    }
    Item {
        id: icerik
        width: 320; height: 240; clip: true
        Rectangle { anchors.fill: parent; color: "#0c0f14" }
        Loader { id: yuk; anchors.fill: parent; active: tv.ac > 0; source: "kanallar/" + K.L[tv.kanal % K.L.length]; onLoaded: { item.s = tv.s; item.komik.connect(tv.komik); } }
    }
    ShaderEffectSource { id: kay; sourceItem: icerik; hideSource: true; visible: false; live: tv.ac > 0; smooth: true; textureSize: Qt.size(480, 360) }
    ShaderEffect {
        visible: tv.ac > 0.001
        x: tv.x0 * tv.width; y: tv.y0 * tv.height; width: (tv.x1 - tv.x0) * tv.width; height: (tv.y1 - tv.y0) * tv.height
        property vector4d k01: Qt.vector4d(tv.kx(tv.ks[0]), tv.ky(tv.ks[1]), tv.kx(tv.ks[2]), tv.ky(tv.ks[3]))
        property vector4d k23: Qt.vector4d(tv.kx(tv.ks[4]), tv.ky(tv.ks[5]), tv.kx(tv.ks[6]), tv.ky(tv.ks[7]))
        property real ac: tv.ac; property real kar: Math.max(tv.gecis, tv.parazit * (0.55 + 0.45 * Math.sin(tv.t * 3.1 + Math.sin(tv.t * 7.0)))); property real t: tv.t; property real boy: height
        property real guc: 1 + 0.35 * (tv.oda ? tv.oda.gunI : 0)
        property var yayin: kay
        fragmentShader: Qt.resolvedUrl("shaders/tv.frag.qsb")
    }
    // karanlıkta ekranın çevresindeki hafif ışıma
    Image {
        visible: tv.isikG > 0.01
        source: Qt.resolvedUrl("resim/hale.png"); smooth: true; asynchronous: true
        readonly property real w: (tv.x1 - tv.x0) * tv.width
        width: w * 2.4; height: w * 2.0; x: (tv.x0 + tv.x1) / 2 * tv.width - width / 2; y: (tv.y0 + tv.y1) / 2 * tv.height - height / 2
        opacity: tv.isikG * 0.10 * (tv.oda ? tv.oda.gece : 1)
    }
}
