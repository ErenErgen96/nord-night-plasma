import QtQuick

// Nord Gece v8: mevsimlik süsler. Hepsi küçük ve az; çoğu sahnenin yavaş saatiyle (t) kıpırdar, kare
// hızını yükseltmez.
// - Yaz gecelerinde kıyıda ve ön plandaki çimende yanıp sönen ateş böcekleri
// - Sabahları (yazın belirgin, baharda ve sonbaharda hafif) gölün üstünde süzülen sis
// - Sonbaharda arada bir esen rüzgârla ekranı geçen yapraklar (yalnızca esinti sürerken 20 kare)
// - Baharda ara sıra kısa bir sağanak; yağmur gündüz dinerse gökkuşağı (main.qml gökyüzüne çizer)
// - Sonbaharın son haftalarında bazı geceler ilk kar taneleri
// Süreler masaüstünün göründüğü süreye göre sayılır.
Item {
    id: ms

    property var mev: ({ ad: "kis" })
    property real t: 0                   // sahnenin saati (gökyüzü, göl)
    property real gece: 1
    property real parlak: 1
    property real bulut: 0
    property real yH: 0.665
    property real yM: 0.669
    property real saat: 12               // günün saati (0..24)
    property real dogusSaat: 6.75
    property string yagis: ""            // o an yağan (main.qml)
    property bool gercekYagis: false     // gerçek hava yağışlı mı (sağanak o zaman başlamaz)
    property string test: ""             // deneme: "saganak", "gokkusagi", "ruzgar", "ilkKar", "atesBocegi", "sis"
    property real seyrek: 1
    property Item sisYer: null           // sis gölün üstünde, kıyıdaki karanın altında çizilsin (main.qml)

    readonly property real ww: width
    readonly property real hh: height
    readonly property bool hareketli: ruzgarT >= 0
    readonly property real yazK: mev.yazK !== undefined ? mev.yazK : 0

    // ---------- zamanlama ----------
    property real zaman: 0
    property bool saganak: false
    property real saganakT: 0
    property real saganakSure: 240
    property real saganakSonraki: 1500 + Math.random() * 2500
    property real gokkusagi: 0           // 0..1 saydamlık
    property real gokkusagiT: -1
    property bool ilkKarGecesi: false
    property bool ilkKarYagiyor: false
    property real ilkKarT: 0
    property real ilkKarSonraki: 600
    property int sonGece: -1
    property real ruzgarT: -1
    property real ruzgarSonraki: 200 + Math.random() * 300
    property int ruzgarYon: 1
    property string sonYagis: ""

    function ilerle(dt) {
        zaman += dt;
        // test
        if (test !== "") { testBasla(test); test = ""; }
        // baharın sağanağı
        if (saganak) {
            saganakT += dt;
            if (saganakT > saganakSure) { saganak = false; gokkusagiBasla(); }
        } else if (mev.ad === "ilk" && !gercekYagis) {
            saganakSonraki -= dt;
            if (saganakSonraki <= 0) {
                saganakSonraki = (5400 + Math.random() * 5400) * seyrek;
                saganak = true; saganakT = 0; saganakSure = 180 + Math.random() * 180;
            }
        }
        // gerçek yağmur dindi mi
        if (sonYagis === "yagmur" && yagis === "" && !saganak) gokkusagiBasla();
        sonYagis = yagis;
        if (gokkusagiT >= 0) {
            gokkusagiT += dt;
            var gs = 110;
            gokkusagi = Math.min(1, gokkusagiT / 12) * Math.max(0, Math.min(1, (gs - gokkusagiT) / 15));
            if (gokkusagiT > gs) { gokkusagiT = -1; gokkusagi = 0; }
        }
        // sonbaharın sonunda ilk kar taneleri (her gece değil)
        var geceNo = Math.floor((Date.now() - 12 * 3600000) / 86400000);
        if (geceNo !== sonGece) { sonGece = geceNo; var x = Math.sin(geceNo * 7.13) * 43758.5; ilkKarGecesi = (x - Math.floor(x)) < 0.45; }
        if (ilkKarYagiyor) {
            ilkKarT += dt;
            if (ilkKarT > 420 || gece < 0.5) ilkKarYagiyor = false;
        } else if (mev.ilkKar && mev.ad === "son" && ilkKarGecesi && gece > 0.7 && !gercekYagis) {
            ilkKarSonraki -= dt;
            if (ilkKarSonraki <= 0) { ilkKarSonraki = 2400 + Math.random() * 2400; ilkKarYagiyor = true; ilkKarT = 0; }
        }
        // sonbahar esintisi
        if (ruzgarT >= 0) {
            ruzgarT += dt;
            if (ruzgarT > 16) ruzgarT = -1;
        } else if (mev.ad === "son" && (mev.yaprak > 0.08 || mev.sari > 0.3) && mev.kar < 0.4) {
            ruzgarSonraki -= dt;
            if (ruzgarSonraki <= 0) { ruzgarSonraki = (240 + Math.random() * 360) * seyrek; ruzgarBasla(); }
        }
    }
    function gokkusagiBasla() {
        if (gece < 0.35 && bulut < 0.85 && mev.ad !== "kis") { gokkusagiT = 0; }
    }
    function ruzgarBasla() { ruzgarT = 0; ruzgarYon = Math.random() < 0.5 ? 1 : -1; }
    function testBasla(ad) {
        if (ad === "saganak") { saganak = true; saganakT = 0; saganakSure = 40; }
        else if (ad === "gokkusagi") { gokkusagiT = 0; }
        else if (ad === "ruzgar") ruzgarBasla();
        else if (ad === "ilkKar") { ilkKarYagiyor = true; ilkKarT = 300; }
    }
    property bool testAtesBocegi: false
    property bool testSis: false

    // ---------- sabah sisi ----------
    // gün doğumundan biraz önce başlar, iki-üç saatte dağılır; yazın en belirgin
    readonly property real sisGuc: {
        var g = mev.ad === "yaz" ? 1.0 : (mev.ad === "ilk" || mev.ad === "son" ? 0.55 : 0.0);
        if (testSis) return 1.0;
        var d = saat - dogusSaat;
        var k = d < -0.6 ? 0 : (d < 0.3 ? (d + 0.6) / 0.9 : Math.max(0, 1 - (d - 0.3) / 2.4));
        return g * k * (1 - 0.6 * bulut);
    }
    Item {
        id: sis
        parent: ms.sisYer ? ms.sisYer : ms
        anchors.fill: parent
        visible: ms.sisGuc > 0.02
        opacity: ms.sisGuc * Math.min(1, ms.parlak)
        Repeater {
            model: 5
            Rectangle {
                required property int index
                readonly property real hiz: 0.0016 + index * 0.0007
                readonly property real kay: ((ms.t * hiz + index * 0.37) % 1.4) - 0.2
                x: (kay - 0.3) * ms.ww
                y: (ms.yM - 0.010 + index * 0.012 + 0.002 * Math.sin(ms.t * 0.05 + index)) * ms.hh
                width: ms.ww * (0.55 + 0.12 * (index % 2)); height: ms.hh * (0.020 + 0.008 * (index % 3))
                radius: height / 2
                opacity: 0.30 - index * 0.035
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.3; color: ms.gece > 0.5 ? "#4c566a" : "#e5e9f0" }
                    GradientStop { position: 0.7; color: ms.gece > 0.5 ? "#4c566a" : "#eceff4" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }
    }

    // ---------- ateş böcekleri ----------
    readonly property bool atesBocegi: testAtesBocegi || (mev.ad === "yaz" && gece > 0.62)
    Repeater {
        model: ms.atesBocegi ? 18 : 0
        Item {
            required property int index
            readonly property real r1: ((index * 7919) % 997) / 997
            readonly property real r2: ((index * 4271) % 991) / 991
            readonly property bool uzak: index >= 11
            readonly property real x0: uzak ? 0.26 + r1 * 0.50 : 0.30 + r1 * 0.32
            readonly property real y0: uzak ? ms.yM - 0.010 - r2 * 0.020 : 0.905 + r2 * 0.055
            readonly property real k: 0.6 + r2 * 0.9
            readonly property real yan: Math.pow(Math.max(0, Math.sin(ms.t * 0.55 * k + r1 * 40)), 6)
            x: (x0 + 0.018 * Math.sin(ms.t * 0.11 * k + r2 * 9) + 0.006 * Math.sin(ms.t * 0.37 * k)) * ms.ww
            y: (y0 + 0.008 * Math.sin(ms.t * 0.17 * k + r1 * 7)) * ms.hh
            opacity: (0.15 + 0.85 * yan) * Math.min(1, (ms.gece - 0.55) / 0.2 + (ms.testAtesBocegi ? 1 : 0))
            readonly property real b: ms.hh * (uzak ? 0.0011 : 0.0019)
            Rectangle { x: -width / 2; y: -height / 2; width: parent.b * 5; height: width; radius: width / 2; color: Qt.rgba(0.85, 0.92, 0.45, 0.14) }
            Rectangle { x: -width / 2; y: -height / 2; width: parent.b; height: width; radius: width / 2; color: "#e8f29a" }
        }
    }

    // ---------- sonbahar esintisi: uçuşan yapraklar ----------
    Repeater {
        model: ms.ruzgarT >= 0 ? 16 : 0
        Rectangle {
            required property int index
            readonly property real r1: ((index * 7919) % 997) / 997
            readonly property real r2: ((index * 3571) % 983) / 983
            readonly property real gec: r1 * 5.0
            readonly property real tt: Math.max(0, ms.ruzgarT - gec)
            readonly property real hz: 0.10 + r2 * 0.06
            readonly property real px: ms.ruzgarYon > 0 ? -0.05 + tt * hz : 1.05 - tt * hz
            visible: tt > 0 && px > -0.06 && px < 1.06
            x: px * ms.ww + Math.sin(tt * 2.3 + index) * ms.hh * 0.010
            y: (0.25 + r2 * 0.45 + tt * (0.018 + r1 * 0.02) + 0.02 * Math.sin(tt * 1.4 + index * 2)) * ms.hh
            width: ms.hh * (0.0042 + r1 * 0.002); height: width * 0.55; radius: height / 2
            rotation: tt * (120 + r2 * 200) * (index % 2 ? 1 : -1)
            color: Qt.rgba([0.82, 0.70, 0.86, 0.62][index % 4] * (1 - 0.6 * ms.gece) * ms.parlak,
                           [0.48, 0.30, 0.66, 0.40][index % 4] * (1 - 0.6 * ms.gece) * ms.parlak,
                           [0.20, 0.20, 0.26, 0.18][index % 4] * (1 - 0.6 * ms.gece) * ms.parlak, 1)
            opacity: Math.min(1, tt / 0.6)
        }
    }
}
