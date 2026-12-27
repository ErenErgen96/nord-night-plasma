import QtQuick

// Nord Gece v4: kulübenin kedisi. Koyu bir siluet; (0,0) noktası ayaklarının ortası.
// poz: "otur" (oturur, kuyruğunu sallar), "yuru", "zipla" (karda zıplar), "karsila" (kuyruk dik, bekler)
// v7: "uyku" (top gibi kıvrılmış, nefes alır, kuyruğu burnunun önünde), "kabar" (sırtı kamburlaşmış,
// tüyleri kabarık, kuyruğu dik; ayıyı görünce), "kos" (hızlı kaçış)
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

    readonly property bool oturuyor: poz === "otur" || poz === "karsila"
    readonly property bool uyuyor: poz === "uyku"
    readonly property bool kabarik: poz === "kabar"
    readonly property bool ayakta: !oturuyor && !uyuyor
    readonly property real adim: Math.sin(t * (poz === "kos" ? 16 : 9))
    readonly property real nefes: 1 + 0.035 * Math.sin(t * 1.4)

    // kuyruk: v7: gövdenin arkasından çıkar (v6'da dibi yerin altındaydı, kediden değil aşağıdan çıkıyordu).
    // Dikdörtgenin üst kenarı kuyruğun kökü; kök etrafında döner. 0 derece aşağı sarkar,
    // 90 geriye yatay, 180 dimdik yukarı.
    Rectangle {
        visible: k.poz !== "uyku"
        x: (k.oturuyor ? -k.b * 0.20 : -k.b * 0.40) - width / 2
        y: k.oturuyor ? -k.b * 0.10 : -k.b * 0.52
        width: k.b * 0.11; height: k.b * (k.oturuyor ? 0.55 : 0.60); radius: width / 2
        color: k.renk
        transformOrigin: Item.Top
        rotation: k.poz === "karsila" ? 172 + 5 * Math.sin(k.t * 3)
                : k.poz === "kabar" ? 168 + 3 * Math.sin(k.t * 20)
                : k.oturuyor ? 78 + 8 * Math.sin(k.t * 1.6)
                : 128 + 8 * Math.sin(k.t * 4)
    }
    // gövde
    Rectangle {
        visible: k.ayakta && !k.kabarik
        x: -k.b * 0.45; y: -k.b * 0.62
        width: k.b * 0.80; height: k.b * 0.34; radius: height / 2
        color: k.renk
    }
    // v7: kabarmış: kambur sırt, kalın tüy
    Rectangle {
        visible: k.kabarik
        x: -k.b * 0.46; y: -k.b * 0.86
        width: k.b * 0.84; height: k.b * 0.50; radius: height / 2
        color: k.renk
    }
    // v7: uyku: kıvrılmış top; nefesle hafifçe şişer
    Item {
        visible: k.uyuyor
        Rectangle {
            x: -k.b * 0.40; y: -k.b * 0.40 * k.nefes
            width: k.b * 0.80; height: k.b * 0.40 * k.nefes; radius: height / 2
            color: k.renk
        }
        Rectangle {   // kuyruk burnunun önünden dolanır
            x: -k.b * 0.38; y: -k.b * 0.10
            width: k.b * 0.70; height: k.b * 0.11; radius: height / 2
            color: Qt.lighter(k.renk, 1.18)
        }
        Rectangle {   // başı gövdesine gömülü, kulaklar görünür
            x: k.b * 0.10; y: -k.b * 0.33
            width: k.b * 0.30; height: k.b * 0.24; radius: width * 0.45
            color: k.renk
        }
        Rectangle { x: k.b * 0.13; y: -k.b * 0.42; width: k.b * 0.10; height: k.b * 0.12; color: k.renk; rotation: 15 }
        Rectangle { x: k.b * 0.27; y: -k.b * 0.41; width: k.b * 0.10; height: k.b * 0.12; color: k.renk; rotation: -20 }
    }
    Rectangle {   // oturan gövde: armut
        visible: k.oturuyor
        x: -k.b * 0.30; y: -k.b * 0.72
        width: k.b * 0.50; height: k.b * 0.72; radius: width * 0.45
        color: k.renk
    }
    // bacaklar (yürürken)
    Repeater {
        model: k.ayakta ? 4 : 0
        Rectangle {
            required property int index
            x: -k.b * 0.38 + (index % 2) * k.b * 0.05 + Math.floor(index / 2) * k.b * 0.52
            y: k.kabarik ? -k.b * 0.48 : -k.b * 0.36
            width: k.b * 0.09; height: k.kabarik ? k.b * 0.48 : k.b * 0.36; radius: width / 2
            color: k.renk
            transformOrigin: Item.Top
            rotation: k.kabarik ? (index < 2 ? 8 : -8) : (k.poz === "zipla" || k.poz === "kos" ? 25 : 18) * k.adim * (index % 2 === 0 ? 1 : -1)
        }
    }
    // baş, kulaklar, gözler
    Item {
        visible: !k.uyuyor
        x: k.oturuyor ? k.b * 0.12 : k.b * 0.34
        y: k.oturuyor ? -k.b * 0.80 : (k.kabarik ? -k.b * 0.74 : -k.b * 0.70)
        Rectangle { x: -k.b * 0.17; y: -k.b * 0.17; width: k.b * 0.34; height: k.b * 0.30; radius: width * 0.45; color: k.renk }
        Rectangle { x: -k.b * 0.16; y: -k.b * 0.26; width: k.b * 0.11; height: k.b * 0.13; color: k.renk; rotation: 20 }
        Rectangle { x: k.b * 0.05; y: -k.b * 0.26; width: k.b * 0.11; height: k.b * 0.13; color: k.renk; rotation: -20 }
        Rectangle {
            x: k.b * 0.05; y: -k.b * 0.07; width: Math.max(1, k.b * 0.06); height: width; radius: width / 2
            color: k.goz; opacity: 0.25 + 0.75 * k.gozIsik
            visible: Math.sin(k.t * 0.7) < 0.97     // arada göz kırpar
        }
    }
}
