import QtQuick

// Nord Gece v6: kızıl sincap. (0,0) noktası ayaklarının ortası; yandan bakınca burnu yon yönünde.
// Pozu sayılarla verilir (SincapOlayi.qml bunları yumuşakça değiştirir):
//   dik     0 dört ayak üstünde / zıplarken, 1 arka ayakları üstünde dik oturur
//   pati    0 ön patiler aşağıda, 1 ağzında (fındık tutar)
//   basAci  başın eğimi (derece, + burun aşağı)
//   kuyrukDik 0 kuyruk arkaya uzanır (zıplarken), 1 sırtın üstünde kıvrık
//   uyku    0..1 top gibi kıvrılır, kuyruğunu üstüne örter, gözler kapanır
//   acik    0..1 zıplarken bacaklar açılır
//   kabarik 0..1 ürkünce kuyruk kabarır
//   on      0..1 bize döner (önden görünüm)
// Kuyruk müzikte vuruşla sallanır (nabiz).
Item {
    id: s
    width: 0; height: 0

    property real b: 20                  // gövde boyu (piksel)
    property int yon: 1
    property real t: 0
    property real dik: 1
    property real pati: 0
    property real basAci: 0
    property real kuyrukDik: 1
    property real uyku: 0
    property real acik: 0
    property real kabarik: 0
    property real on: 0
    property bool cigniyor: false
    property bool findik: false          // elinde ya da ağzında fındık
    property real nabiz: 0
    property real gozIsik: 0             // fener ışığında gözü parlar
    property color kurk: "#9a5530"
    property color karin: "#ecdcc0"
    property color koyu: "#3a2219"

    function lp(a, c, k) { return a + (c - a) * k; }
    readonly property real kd: Math.max(0, Math.min(1, dik)) * (1 - uyku)
    readonly property real cig: cigniyor ? Math.sin(t * 26) : 0
    readonly property real dalga: Math.sin(t * 2.3)
    readonly property real vurus: Math.min(1, nabiz)
    readonly property color findikRenk: Qt.rgba(0.55, 0.36, 0.20, 1)

    // ====================== yandan ======================
    Item {
        id: yan
        opacity: 1 - s.on
        visible: opacity > 0.01
        transform: Scale { xScale: s.yon }

        // ---- kuyruk: beş halkalı zincir, her halka bir öncekine göre döner ----
        Item {
            id: kuyrukKok
            x: s.b * s.lp(-0.36, -0.24, s.kd) + s.b * 0.10 * s.uyku
            y: s.b * s.lp(-0.20, -0.18, s.kd) + s.b * 0.04 * s.uyku
            readonly property real kalin: s.b * (0.44 + 0.12 * s.kabarik)
            readonly property real boy: s.b * (0.21 + 0.02 * s.kabarik)
            readonly property real salla: (3 + 16 * s.vurus) * (1 - 0.6 * s.uyku)
            function aci(i) {
                var zipla = [-58, 16, 18, 16, 12][i];
                var otur = [-12, 14, 20, 30, 42][i];
                var uy = [-40, 42, 40, 38, 34][i];
                var a = s.lp(zipla, otur, Math.max(0, Math.min(1, s.kuyrukDik)));
                a = s.lp(a, uy, s.uyku);
                return a + kuyrukKok.salla * Math.sin(s.t * 3.1 - i * 0.7) * (i === 0 ? 0.5 : 1)
                         + 4 * s.dalga * (i === 0 ? 0 : 1);
            }
            // halkalar birbirinin üstüne geniş taşar: dışarıdan tek parça, kabarık bir kuyruk görünür
            component Halka: Item {
                property int i: 0
                default property alias ic: icYer.data
                rotation: kuyrukKok.aci(i)
                Rectangle {
                    x: -width / 2; y: -kuyrukKok.boy * 1.9
                    width: kuyrukKok.kalin * (1.18 - 0.05 * parent.i); height: kuyrukKok.boy * 2.8
                    radius: width / 2
                    color: Qt.lighter(s.kurk, 1.14); opacity: 0.45
                }
                Rectangle {
                    x: -width / 2; y: -kuyrukKok.boy * 1.75
                    width: kuyrukKok.kalin * (0.98 - 0.05 * parent.i); height: kuyrukKok.boy * 2.5
                    radius: width / 2
                    color: s.kurk
                }
                Item { id: icYer; y: -kuyrukKok.boy }
            }
            Halka { i: 0
                Halka { i: 1
                    Halka { i: 2
                        Halka { i: 3
                            Halka { i: 4 } } } } }
        }

        // ---- arka bacak (uyluk) ve ayak ----
        Rectangle {
            x: s.b * (s.lp(-0.08, -0.04, s.kd) - 0.18); y: -s.b * 0.10 - s.b * 0.08 * s.acik
            width: s.b * (0.36 + 0.10 * s.acik); height: s.b * 0.10; radius: height / 2
            rotation: -30 * s.acik
            color: s.koyu
            visible: s.uyku < 0.6
        }
        Rectangle {
            x: s.b * (s.lp(-0.18, -0.13, s.kd) - 0.22); y: -s.b * (s.lp(0.22, 0.25, s.kd) + 0.22)
            width: s.b * 0.44; height: s.b * 0.44 * (1 - 0.25 * s.acik); radius: width / 2
            color: Qt.darker(s.kurk, 1.08)
        }
        // ---- gövde ----
        Rectangle {
            readonly property real gw: s.b * s.lp(s.lp(0.78, 0.50, s.kd), 0.62, s.uyku) * (1 + 0.12 * s.acik)
            readonly property real gh: s.b * s.lp(s.lp(0.44, 0.78, s.kd), 0.50, s.uyku) * (1 - 0.15 * s.acik)
            x: s.b * s.lp(s.lp(-0.05, -0.02, s.kd), -0.02, s.uyku) - gw / 2
            y: -s.b * s.lp(s.lp(0.30, 0.48, s.kd), 0.26, s.uyku) - gh / 2
            width: gw; height: gh; radius: Math.min(gw, gh) / 2
            rotation: s.lp(-12, -14, s.kd) * (1 - s.uyku)
            color: s.kurk
        }
        // göğüs (açık renk)
        Rectangle {
            readonly property real gw: s.b * s.lp(0.30, 0.24, s.kd)
            readonly property real gh: s.b * s.lp(0.24, 0.48, s.kd)
            visible: s.uyku < 0.7
            x: s.b * s.lp(0.17, 0.10, s.kd) - gw / 2
            y: -s.b * s.lp(0.26, 0.48, s.kd) - gh / 2
            width: gw; height: gh; radius: Math.min(gw, gh) / 2
            rotation: s.lp(-20, -12, s.kd)
            color: s.karin
        }
        // ---- ön patiler ----
        Repeater {
            model: 2
            Rectangle {
                required property int index
                visible: s.uyku < 0.6
                readonly property real yukari: Math.max(s.pati, 0)
                x: s.b * (s.lp(s.lp(0.30, 0.17, s.kd), 0.20, yukari) + index * 0.05)
                y: -s.b * s.lp(s.lp(0.30, 0.42, s.kd), 0.70, yukari)
                width: s.b * 0.075; height: s.b * s.lp(s.lp(0.28, 0.40, s.kd), 0.16, yukari)
                radius: width / 2
                transformOrigin: Item.Top
                rotation: s.lp(s.acik * (index === 0 ? -50 : -35), -130 + 6 * s.cig, yukari)
                color: Qt.darker(s.kurk, 1.15)
            }
        }
        // ---- baş ----
        Item {
            x: s.b * s.lp(s.lp(0.40, 0.15, s.kd), 0.22, s.uyku)
            y: -s.b * s.lp(s.lp(0.47, 0.92, s.kd), 0.24, s.uyku) + s.b * 0.010 * s.cig
            rotation: s.basAci + 30 * s.uyku
            // kulak ve püskülü
            Rectangle { x: -s.b * 0.10; y: -s.b * 0.32; width: s.b * 0.10; height: s.b * 0.18; radius: width / 2; rotation: -12; color: s.kurk }
            Rectangle { x: -s.b * 0.09; y: -s.b * 0.38; width: s.b * 0.04; height: s.b * 0.10; radius: width / 2; rotation: -20; color: s.koyu }
            Rectangle { x: -s.b * 0.18; y: -s.b * 0.18; width: s.b * 0.36; height: s.b * 0.34; radius: width / 2; color: s.kurk }
            // burun
            Rectangle { x: s.b * 0.03; y: -s.b * 0.08; width: s.b * 0.24; height: s.b * 0.17; radius: height / 2; color: s.kurk }
            Rectangle { x: s.b * 0.04; y: -s.b * 0.005; width: s.b * 0.20; height: s.b * 0.08; radius: height / 2; color: s.karin; opacity: 0.85 }
            Rectangle { x: s.b * 0.235; y: -s.b * 0.055; width: s.b * 0.045; height: s.b * 0.04; radius: width / 2; color: s.koyu }
            // göz: uyurken kapalı (ince çizgi)
            Rectangle {
                x: s.b * 0.03; y: -s.b * (0.105 - 0.025 * s.uyku)
                width: s.b * 0.07; height: s.b * 0.07 * (1 - 0.8 * s.uyku); radius: height / 2
                color: "#15110f"
                visible: Math.sin(s.t * 0.9 + 1.3) < 0.985 || s.uyku > 0.5
                Rectangle {
                    visible: s.uyku < 0.5
                    x: parent.width * 0.55; y: parent.height * 0.15; width: parent.width * 0.32; height: width; radius: width / 2
                    color: Qt.rgba(1, 0.95, 0.85, 0.55 + 0.45 * s.gozIsik)
                }
            }
        }
        // ağzındaki / elindeki fındık
        Item {
            visible: s.findik && s.uyku < 0.5
            x: s.b * s.lp(0.48, 0.32, Math.max(s.pati, s.kd * 0.0)); y: -s.b * s.lp(s.lp(0.42, 0.86, s.kd), 0.80, s.pati)
            rotation: 20 * s.cig
            Rectangle { x: -s.b * 0.075; y: -s.b * 0.075; width: s.b * 0.15; height: s.b * 0.15; radius: width / 2; color: s.findikRenk }
            Rectangle { x: -s.b * 0.07; y: -s.b * 0.085; width: s.b * 0.14; height: s.b * 0.06; radius: height / 2; color: Qt.darker(s.findikRenk, 1.5) }
        }
    }

    // ====================== önden (bize dönük, oturur) ======================
    Item {
        id: onden
        opacity: s.on
        visible: opacity > 0.01
        // kuyruk arkada: sağ yandan yükselir, başın üstüne doğru kıvrılır (yandakinin aynısı)
        Item {
            id: kuyrukOn
            x: s.b * 0.14; y: -s.b * 0.16
            readonly property real kalin: s.b * (0.46 + 0.12 * s.kabarik)
            readonly property real boy: s.b * (0.22 + 0.02 * s.kabarik)
            readonly property real salla: 3 + 14 * s.vurus
            function aci(i) {
                return [16, 4, -10, -22, -32][i] + kuyrukOn.salla * Math.sin(s.t * 3.1 - i * 0.7) * (i === 0 ? 0.4 : 0.8)
                       + 3 * s.dalga * (i === 0 ? 0 : 1);
            }
            component HalkaOn: Item {
                property int i: 0
                default property alias ic: icYer2.data
                rotation: kuyrukOn.aci(i)
                Rectangle {
                    x: -width / 2; y: -kuyrukOn.boy * 1.9
                    width: kuyrukOn.kalin * (1.18 - 0.05 * parent.i); height: kuyrukOn.boy * 2.8
                    radius: width / 2
                    color: Qt.lighter(s.kurk, 1.14); opacity: 0.45
                }
                Rectangle {
                    x: -width / 2; y: -kuyrukOn.boy * 1.75
                    width: kuyrukOn.kalin * (0.98 - 0.05 * parent.i); height: kuyrukOn.boy * 2.5
                    radius: width / 2
                    color: Qt.darker(s.kurk, 1.04)
                }
                Item { id: icYer2; y: -kuyrukOn.boy }
            }
            HalkaOn { i: 0
                HalkaOn { i: 1
                    HalkaOn { i: 2
                        HalkaOn { i: 3
                            HalkaOn { i: 4 } } } } }
        }
        // ayaklar
        Rectangle { x: -s.b * 0.26; y: -s.b * 0.09; width: s.b * 0.22; height: s.b * 0.10; radius: height / 2; color: s.koyu }
        Rectangle { x: s.b * 0.04; y: -s.b * 0.09; width: s.b * 0.22; height: s.b * 0.10; radius: height / 2; color: s.koyu }
        // gövde ve karın
        Rectangle { x: -s.b * 0.28; y: -s.b * 0.86; width: s.b * 0.56; height: s.b * 0.80; radius: width / 2; color: s.kurk }
        Rectangle { x: -s.b * 0.16; y: -s.b * 0.72; width: s.b * 0.32; height: s.b * 0.60; radius: width / 2; color: s.karin }
        // baş
        Item {
            y: -s.b * 0.98 + s.b * 0.012 * s.cig
            rotation: 6 * Math.sin(s.t * 0.8) * (s.cigniyor ? 0.3 : 1)
            Rectangle { x: -s.b * 0.20; y: -s.b * 0.30; width: s.b * 0.09; height: s.b * 0.18; radius: width / 2; rotation: -14; color: s.kurk }
            Rectangle { x: s.b * 0.11; y: -s.b * 0.30; width: s.b * 0.09; height: s.b * 0.18; radius: width / 2; rotation: 14; color: s.kurk }
            Rectangle { x: -s.b * 0.19; y: -s.b * 0.37; width: s.b * 0.04; height: s.b * 0.10; radius: width / 2; rotation: -18; color: s.koyu }
            Rectangle { x: s.b * 0.15; y: -s.b * 0.37; width: s.b * 0.04; height: s.b * 0.10; radius: width / 2; rotation: 18; color: s.koyu }
            Rectangle { x: -s.b * 0.21; y: -s.b * 0.21; width: s.b * 0.42; height: s.b * 0.38; radius: width / 2; color: s.kurk }
            Rectangle { x: -s.b * 0.13; y: -s.b * 0.02; width: s.b * 0.26; height: s.b * 0.16; radius: height / 2; color: s.karin }
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    x: (index === 0 ? -0.12 : 0.05) * s.b; y: -s.b * 0.08
                    width: s.b * 0.07; height: s.b * 0.07; radius: width / 2
                    color: "#15110f"
                    visible: Math.sin(s.t * 0.9 + 1.3) < 0.985
                    Rectangle {
                        x: parent.width * 0.55; y: parent.height * 0.15; width: parent.width * 0.32; height: width; radius: width / 2
                        color: Qt.rgba(1, 0.95, 0.85, 0.55 + 0.45 * s.gozIsik)
                    }
                }
            }
            Rectangle { x: -s.b * 0.025; y: s.b * 0.0; width: s.b * 0.05; height: s.b * 0.04; radius: width / 2; color: s.koyu }
        }
        // patiler ve fındık
        Rectangle { x: -s.b * 0.12; y: -s.b * (0.62 + 0.10 * s.pati) + s.b * 0.01 * s.cig; width: s.b * 0.09; height: s.b * 0.14; radius: width / 2; color: Qt.darker(s.kurk, 1.15) }
        Rectangle { x: s.b * 0.03; y: -s.b * (0.62 + 0.10 * s.pati) - s.b * 0.01 * s.cig; width: s.b * 0.09; height: s.b * 0.14; radius: width / 2; color: Qt.darker(s.kurk, 1.15) }
        Item {
            visible: s.findik
            y: -s.b * (0.66 + 0.10 * s.pati)
            rotation: 25 * s.cig
            Rectangle { x: -s.b * 0.08; y: -s.b * 0.08; width: s.b * 0.16; height: s.b * 0.16; radius: width / 2; color: s.findikRenk }
            Rectangle { x: -s.b * 0.075; y: -s.b * 0.095; width: s.b * 0.15; height: s.b * 0.065; radius: height / 2; color: Qt.darker(s.findikRenk, 1.5) }
        }
    }
}
