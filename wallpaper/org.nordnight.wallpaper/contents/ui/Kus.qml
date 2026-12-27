import QtQuick

// Nord Gece v7: küçük bir kuş, yandan. (0,0) noktası ayaklarının ortası; "b" gövde boyu (piksel).
// Şakrak kuşu, karga, serçe ve dock'a konan kuşlar bunu kullanır; renkleri ve oranları değişir.
// ucuyor: kanatlar çırpar (kanatFaz radyan), ayaklar toplanır. gagala 0..1: başı yere iner (yem
// gagalar). gagaAcik 0..1: ötüyor / gaklıyor. kabarik: soğukta tüylerini kabartmış, top gibi.
Item {
    id: k
    width: 0; height: 0
    property real b: 10
    property int yon: 1
    property bool ucuyor: false
    property real kanatFaz: 0
    property real gagala: 0
    property real gagaAcik: 0
    property real kabarik: 0
    property real kuyrukBoy: 0.55
    property real kuyrukAci: -12          // derece, + aşağı
    property color sirt: "#5e6470"
    property color gogus: "#c0616a"
    property color basRenk: "#20232a"
    property color gaga: "#2a2c31"
    property color ayak: "#2a2c31"
    property color goz: "#0e1013"

    transform: Scale { xScale: k.yon }
    readonly property real kb: 1 + 0.18 * kabarik

    // kuyruk
    Rectangle {
        y: -k.b * 0.52
        width: k.b * k.kuyrukBoy; height: k.b * 0.13; radius: height / 2
        color: k.sirt
        transformOrigin: Item.Right
        rotation: k.kuyrukAci + (k.ucuyor ? -8 : 0)
        x: -k.b * 0.42 - width + k.b * 0.12
    }
    // ayaklar
    Repeater {
        model: k.ucuyor ? 0 : 2
        Rectangle {
            required property int index
            x: k.b * (-0.06 + index * 0.12); y: -k.b * 0.16
            width: Math.max(1, k.b * 0.05); height: k.b * 0.17
            color: k.ayak
        }
    }
    // gövde ve göğüs
    Rectangle {
        x: -k.b * 0.48 * k.kb; y: -k.b * (0.66 * k.kb + (k.ucuyor ? 0.06 : 0))
        width: k.b * 0.86 * k.kb; height: k.b * 0.52 * k.kb; radius: height / 2
        color: k.sirt
        rotation: k.ucuyor ? -6 : 0
    }
    Rectangle {
        x: -k.b * 0.12; y: -k.b * (0.50 * k.kb + (k.ucuyor ? 0.06 : 0))
        width: k.b * 0.50 * k.kb; height: k.b * 0.36 * k.kb; radius: height / 2
        color: k.gogus
    }
    // kapalı kanat
    Rectangle {
        visible: !k.ucuyor
        x: -k.b * 0.34; y: -k.b * 0.58 * k.kb
        width: k.b * 0.52; height: k.b * 0.24; radius: height / 2
        color: Qt.darker(k.sirt, 1.25)
        rotation: 8
    }
    // baş: gagalarken öne ve aşağı iner
    Item {
        x: k.b * (0.30 + 0.12 * k.gagala); y: -k.b * (0.68 * k.kb - 0.40 * k.gagala + (k.ucuyor ? 0.06 : 0))
        rotation: 40 * k.gagala
        Rectangle { x: -k.b * 0.21; y: -k.b * 0.21; width: k.b * 0.42; height: k.b * 0.40; radius: width / 2; color: k.basRenk }
        Rectangle {   // üst gaga
            x: k.b * 0.15; y: -k.b * 0.06 - k.b * 0.04 * k.gagaAcik
            width: k.b * 0.20; height: k.b * 0.08; radius: height * 0.3; color: k.gaga
            rotation: -10 * k.gagaAcik
        }
        Rectangle {   // alt gaga
            visible: k.gagaAcik > 0.05
            x: k.b * 0.15; y: -k.b * 0.01
            width: k.b * 0.17; height: k.b * 0.06; radius: height * 0.3; color: k.gaga
            rotation: 18 * k.gagaAcik; transformOrigin: Item.Left
        }
        Rectangle { x: k.b * 0.04; y: -k.b * 0.10; width: Math.max(1, k.b * 0.08); height: width; radius: width / 2; color: k.goz }
    }
    // açık kanatlar (uçarken çırpar): uzak kanat koyu, yakın kanat açık
    Repeater {
        model: k.ucuyor ? 2 : 0
        Rectangle {
            required property int index
            x: -k.b * 0.10
            width: k.b * 0.20; height: k.b * 0.78; radius: width / 2
            color: index === 0 ? Qt.darker(k.sirt, 1.35) : Qt.darker(k.sirt, 1.1)
            transformOrigin: Item.Bottom
            rotation: (index === 0 ? -1 : 1) * 10 + 70 * Math.sin(k.kanatFaz + index * 0.5) - 20
            y: -k.b * 0.50 - height
            z: index === 0 ? -1 : 1
        }
    }
}
