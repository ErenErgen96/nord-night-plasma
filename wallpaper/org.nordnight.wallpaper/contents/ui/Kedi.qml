import QtQuick

// Nord Gece v4: kulübenin kedisi. Koyu bir siluet; (0,0) noktası ayaklarının ortası.
// poz: "otur" (oturur, kuyruğunu sallar), "yuru", "zipla" (karda zıplar), "karsila" (kuyruk dik, bekler)
// v7: "uyku" (top gibi kıvrılmış, nefes alır, kuyruğu burnunun önünde), "kabar" (sırtı kamburlaşmış,
// tüyleri kabarık, kuyruğu dik; ayıyı görünce), "kos" (hızlı kaçış)
// v8.1: aynı kara kedi, ama kulakları üçgen, kuyruğu kıvrık, bacakları eklemli, sırtı kabarınca diken diken.
Item {
    id: k
    width: 0; height: 0
    property real b: 10                  // gövde boyu (piksel)
    property int yon: 1
    property string poz: "otur"
    property real t: 0
    property color renk: "#14171c"
    property color goz: "#d8c06a"
    property real gozIsik: 0             // fener ya da pencere ışığında gözler parlar

    transform: Scale { xScale: k.yon }

    readonly property real u: b / 10
    readonly property bool oturuyor: poz === "otur" || poz === "karsila"
    readonly property bool uyuyor: poz === "uyku"
    readonly property bool kabarik: poz === "kabar"
    readonly property bool kosuyor: poz === "kos" || poz === "zipla"
    readonly property bool ayakta: !oturuyor && !uyuyor
    readonly property real faz: t * (poz === "kos" ? 16 : 9)
    readonly property real nefes: 1 + 0.035 * Math.sin(t * 1.4)
    readonly property color acik: Qt.lighter(renk, 1.22)

    // ---- kuyruk: gövdenin arkasından çıkar, ucu kıvrık ----
    Item {
        visible: !k.uyuyor
        x: k.oturuyor ? (k.poz === "karsila" ? -k.u * 2.4 : -k.u * 2.2) : -k.u * 3.9
        y: k.oturuyor ? -k.u * 0.9 : (k.kabarik ? -k.u * 5.6 : -k.u * 5.4)
        rotation: k.poz === "karsila" ? 5 * Math.sin(k.t * 3) : k.kabarik ? 3 * Math.sin(k.t * 20) : k.oturuyor ? 5 * Math.sin(k.t * 1.6) : (k.kosuyor ? -38 : 0) + 7 * Math.sin(k.t * 4)
        Sekil {
            visible: !k.kabarik
            u: k.u; renk: k.renk; cizgi: 1.05
            d: k.poz === "karsila" ? "M0 0C-1.6 -1.2 -2 -3.6 -1.5 -5.6C-1.2 -6.8 -.2 -7.2 .3 -6.4"
             : k.oturuyor ? "M0 0C-1.8 .5 -3.8 .5 -5 -.3C-5.9 -.9 -5.8 -1.9 -5 -2"
             : "M0 0C-1.6 0 -2.8 -.9 -3.4 -2.4C-3.9 -3.8 -3.7 -5 -2.9 -5.3"
        }
        Sekil { visible: k.kabarik; u: k.u; renk: k.renk; d: "M.6 .4L-.8 -.4L-1.9 -.9L-1.5 -1.7L-2.4 -2.5L-1.7 -3.1L-2.4 -4.1L-1.5 -4.5L-1.9 -5.6L-1 -5.7L-.8 -6.9L0 -6L.6 -5.2L1.1 -4.6L.7 -4L1.1 -3.2L.6 -2.8L1 -1.8L.6 -1.4Z" }
    }
    // ---- ayakta ----
    component KBacak: Bacak {
        property bool arka: false
        u: k.u; l1: k.kabarik ? 2.6 : 1.9; l2: k.kabarik ? 2.4 : 1.9; w0: arka ? 1.9 : 1.3; w1: 0.9; w2: 0.75; pl: 1.1; ph: 0.55
        y: -k.u * (k.kabarik ? 4.9 : 3.7)
        renk: k.renk
        yuruyor: k.ayakta && !k.kabarik; faz: k.faz
        acik: k.kosuyor ? 34 : 20; diz: k.kosuyor ? 62 : 40
        a1: k.kabarik ? (arka ? 6 : -7) : (arka ? -9 : 2); a2: k.kabarik ? 0 : (arka ? 17 : -2)
    }
    Item {
        visible: k.ayakta
        y: k.kosuyor ? -k.u * 0.5 * Math.abs(Math.sin(k.faz)) : 0
        rotation: k.kosuyor ? 4 * Math.sin(k.faz) : 0
        KBacak { arka: true; x: -k.u * 2.4; faz: k.faz + (k.kosuyor ? 0.5 : Math.PI) }
        KBacak { x: k.u * 2.9; faz: k.faz + (k.kosuyor ? 3.6 : Math.PI * 1.5) }
        Sekil { visible: !k.kabarik; u: k.u; renk: k.renk; d: "M-4.5 -4.6C-4.7 -6 -3.7 -6.5 -2.4 -6.3C-.8 -6 .6 -6 1.9 -6.5C3 -6.9 4 -6.8 4.2 -5.8C4.4 -4.6 3.7 -3.3 2.6 -2.9C1.2 -2.6 -.4 -3.1 -1.9 -3C-3.4 -2.8 -4.4 -3.4 -4.5 -4.6Z" }
        // kabarmış: kambur sırt, diken diken tüyler
        Sekil { visible: k.kabarik; u: k.u; renk: k.renk; d: "M-4.6 -4.2L-5 -5.6L-4.3 -5.9L-4.7 -7.1L-3.8 -7.2L-3.8 -8.4L-2.9 -8.2L-2.4 -9.4L-1.6 -8.9L-.8 -9.9L-.2 -9.1L.8 -9.8L1.2 -8.9L2.3 -9.2L2.4 -8.2L3.6 -8.2C4.1 -7.2 4.2 -5.8 3.6 -4.8C2.6 -4 1.4 -4.4 .2 -5C-1 -5.4 -2.2 -4.8 -3 -4Z" }
        KBacak { arka: true; x: -k.u * 3.2 }
        KBacak { x: k.u * 2.4; faz: k.faz + (k.kosuyor ? 3.1 : Math.PI * 0.5) }
    }
    // ---- uyku: kıvrılmış top; nefesle hafifçe şişer ----
    Item {
        visible: k.uyuyor
        Item {
            transform: Scale { yScale: k.nefes }
            Sekil { u: k.u; renk: k.renk; d: "M-4.2 -1.5C-4.4 -3.4 -2.6 -4.5 -.3 -4.5C2.2 -4.5 4.2 -3.4 4.3 -1.6C4.3 -.5 3.5 0 2.4 0L-2.6 0C-3.7 0 -4.1 -.6 -4.2 -1.5Z" }
            Sekil { u: k.u; renk: k.acik; opacity: 0.6; d: "M-3.4 -3.1C-2.4 -4.2 -1.4 -4.5 -.3 -4.5C1 -4.5 2.2 -4.2 3 -3.6C1.4 -4 -.2 -4.1 -1.6 -3.8C-2.4 -3.6 -3 -3.4 -3.4 -3.1Z" }
        }
        // başı gövdesine gömülü, kulaklar görünür; gözleri kapalı
        Item {
            x: k.u * 2.6; y: -k.u * 1.9 * k.nefes
            rotation: 14
            Sekil { u: k.u; renk: Qt.lighter(k.renk, 1.10); d: "M-1.8 .3C-1.9 -.5 -1.7 -1 -1.5 -1.4L-1.7 -2.9L-.5 -1.9C-.1 -2 .3 -2 .6 -1.9L1.7 -2.7L1.7 -1.2C2 -.7 2.1 -.2 2 .4C1.8 1.2 .9 1.6 0 1.6C-.9 1.6 -1.7 1.1 -1.8 .3Z" }
            Sekil { u: k.u; renk: k.goz; opacity: 0.45; cizgi: 0.2; d: "M-1 -.1q.35 .3 .7 0M.6 -.1q.35 .3 .7 0" }
        }
        Sekil { u: k.u; renk: k.acik; cizgi: 1.1; d: "M-3.4 -.7C-1.6 -.3 .8 -.35 2.8 -.8" }      // kuyruk burnunun önünden dolanır
    }
    // ---- oturan gövde: sırtı kavisli, ön ayakları önünde ----
    Item {
        visible: k.oturuyor
        Sekil { u: k.u; renk: k.renk; d: "M-2.8 0C-4 -.8 -4 -2.7 -3 -4.3C-2.2 -5.5 -1.4 -6.4 -.8 -7.6L1.9 -7.6C2.5 -6.2 2.4 -4.6 1.9 -3.2L1.9 -.6L2.6 -.4C2.8 -.1 2.7 0 2.4 0Z" }
        Sekil { u: k.u; renk: k.acik; opacity: 0.55; cizgi: 0.22; d: "M-.7 -.2C-.1 -1.4 -.7 -2.9 -2 -2.9M.9 -2.8L.9 -.3" }     // but ve ön bacak çizgisi
    }
    // ---- baş, kulaklar, gözler ----
    Item {
        visible: !k.uyuyor
        x: k.oturuyor ? k.u * 1.1 : k.u * 4.0
        y: k.oturuyor ? -k.u * 8.5 : (k.kabarik ? -k.u * 7.4 : -k.u * 7.3)
        rotation: k.oturuyor ? 4 * Math.sin(k.t * 0.5) : (k.ayakta && !k.kabarik ? 3 : 0)
        Sekil { u: k.u; renk: k.renk; d: "M-1.8 .1C-1.9 -.7 -1.7 -1.2 -1.5 -1.5L-1.8 -3.4L-.5 -2C-.1 -2.1 .3 -2.1 .6 -2L1.7 -3.3L1.7 -1.4C2 -.9 2.2 -.4 2.4 .1C2.5 .7 2.2 1.1 1.6 1.3C.7 1.7 -.5 1.7 -1.1 1.3C-1.6 1 -1.8 .6 -1.8 .1Z" }
        Repeater {
            model: 2
            Rectangle {
                required property int index
                x: k.u * (index ? 1.05 : -0.55) - width / 2; y: -k.u * 0.45 - height / 2
                width: Math.max(1, k.u * 0.62); height: Math.max(1, k.u * (k.kabarik ? 0.72 : 0.56)); radius: height / 2
                color: k.goz; opacity: 0.25 + 0.75 * k.gozIsik
                visible: Math.sin(k.t * 0.7) < 0.97     // arada göz kırpar
                Rectangle { visible: k.u > 2.5; anchors.centerIn: parent; width: parent.width * 0.28; height: parent.height * 0.92; radius: width / 2; color: "#0c0d10" }
            }
        }
    }
}
