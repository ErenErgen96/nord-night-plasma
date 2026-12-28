import QtQuick

// Nord Gece v7: küçük bir kuş, yandan. (0,0) noktası ayaklarının ortası; "b" gövde boyu (piksel).
// Şakrak kuşu, karga, serçe ve dock'a konan kuşlar bunu kullanır; renkleri ve oranları değişir.
// ucuyor: kanatlar çırpar (kanatFaz radyan), ayaklar toplanır. gagala 0..1: başı yere iner (yem
// gagalar). gagaAcik 0..1: ötüyor / gaklıyor. kabarik: soğukta tüylerini kabartmış, top gibi.
// v8.1: gövde, kuyruk, gaga ve kanatlar baştan çizildi (Kanat.qml ile gerçekten çırpar).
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
    property color yanak: basRenk         // başın alt yarısı (şakrakta göğsünün renginde)
    property color kanat: Qt.darker(sirt, 1.30)
    property color bant: kanat            // kapalı kanattaki açık bant
    property color gaga: "#2a2c31"
    property color ayak: "#2a2c31"
    property color goz: "#0e1013"
    property real gagaBoy: 1              // karga: 1.8
    property real ince: 0                 // 0 yuvarlak ötücü, 1 uzun gövdeli (karga)

    transform: Scale { xScale: k.yon }
    readonly property real kb: 1 + 0.16 * kabarik
    readonly property real u: b / 10      // 10 birim = gövde boyu

    Item {
        id: g
        y: k.ucuyor ? -k.u * 0.6 : 0
        rotation: k.ucuyor ? -4 : 0
        component Kan: Kanat {
            u: k.u; boy: 2.8; faz: k.kanatFaz; genlik: 1.05; egik: 0.22
            ic: "M1.7 .3C2 -.9 2 -1.9 1.7 -2.8L-1.9 -2.8C-2.5 -2.3 -2.3 -1.8 -1.9 -1.5C-2.3 -1.1 -2 -.2 -1.3 .3Z"
            dis: "M1.7 0C1.5 -1.9 .5 -4 -1.1 -5.6C-1.6 -5.9 -1.9 -5.4 -1.7 -5C-2.3 -5 -2.4 -4.4 -2.2 -4C-2.7 -3.8 -2.7 -3.1 -2.3 -2.7C-2.8 -2.4 -2.7 -1.7 -2.3 -1.3C-2.7 -.9 -2.4 -.2 -1.9 0Z"
        }
        Loader { active: k.ucuyor; x: k.u * 0.9; y: -k.u * 5.6; sourceComponent: Component { Kan { renk: Qt.darker(k.sirt, 1.45); renkUc: Qt.darker(k.kanat, 1.25); faz: k.kanatFaz + 0.2 } } }   // uzaktaki kanat
        // ayaklar
        Sekil { visible: !k.ucuyor; u: k.u; renk: k.ayak; cizgi: 0.42; d: "M-.5 -2L-.3 -.1M-.3 -.1l1 0M-.3 -.1l-.5 .05M.9 -2L1.1 -.1M1.1 -.1l1 0M1.1 -.1l-.5 .05" }
        // kuyruk: ucu hafif çatallı
        Item {
            x: -k.u * 3.4 * k.kb; y: -k.u * 4.0
            rotation: -k.kuyrukAci - 14 + (k.ucuyor ? 6 : 0)
            transform: Scale { xScale: k.kuyrukBoy / 0.55 }
            Sekil { u: k.u; renk: k.kanat; d: "M1.4 -.9L-4.4 -.8C-4.9 -.7 -4.9 -.3 -4.6 -.05C-4.9 .3 -4.8 .6 -4.3 .65L1.2 1Z" }
        }
        // gövde: yumurta gibi, göğsü dolgun
        Item {
            y: -k.u * 1.5
            transform: Scale { yScale: k.kb * (1 - 0.10 * k.ince); xScale: k.kb * (1 + 0.06 * k.ince) }
            Sekil { u: k.u; renk: k.sirt; d: "M-4.9 -2.4C-4.2 -4.6 -1.2 -6.1 1.4 -6C3.7 -5.9 4.9 -4.2 4.4 -2.2C3.9 -.2 1.9 .6 -.2 .4C-2.4 .2 -4.4 -.9 -4.9 -2.4Z" }
            Sekil { u: k.u; renk: k.gogus; d: "M1.2 -5.6C3.6 -5.8 4.9 -4.2 4.4 -2.2C3.9 -.2 1.9 .6 -.2 .4C-1.4 .3 -2.5 0 -3.3 -.6C-1.7 -.7 -.2 -1.5 .4 -3Z" }
        }
        // kapalı kanat
        Item {
            visible: !k.ucuyor
            x: -k.u * 0.2; y: -k.u * 4.9 * k.kb
            Sekil { u: k.u; renk: k.kanat; d: "M1.9 -.9C2.1 .4 1.2 1.6 -.4 2C-2.3 2.5 -4.4 2.4 -5.9 2.2C-4.6 1.2 -3.6 .1 -2.3 -.7C-1 -1.5 1.4 -1.8 1.9 -.9Z" }
            Sekil { visible: k.bant !== k.kanat; u: k.u; renk: k.bant; cizgi: 0.62; d: "M.9 .9C-.1 .6 -.9 0 -1.4 -.7" }
        }
        // baş: gagalarken öne ve aşağı iner
        Item {
            x: k.u * (2.9 + 1.4 * k.gagala); y: -k.u * (6.9 * k.kb - 4.0 * k.gagala)
            rotation: 48 * k.gagala - 14 * k.gagaAcik
            // gaga
            Item {
                transform: Scale { xScale: k.gagaBoy; origin.x: k.u * 1.6 }
                Sekil { u: k.u; renk: k.gaga; rotation: -9 * k.gagaAcik; d: "M1.5 -.85C2.5 -.85 3.4 -.45 3.7 .05L1.5 .15Z" }
                Sekil { u: k.u; renk: Qt.lighter(k.gaga, 1.25); rotation: 16 * k.gagaAcik; d: "M1.5 .05L3.3 .1C2.9 .55 2.2 .75 1.5 .7Z" }
            }
            Sekil { u: k.u; renk: k.yanak; d: "M-2.3 .5C-2.5 -1.3 -1.4 -2.5 .2 -2.5C1.7 -2.5 2.4 -1.3 2.3 0C2.2 1.4 1.2 2.4 -.1 2.4C-1.3 2.4 -2.2 1.7 -2.3 .5Z" }
            Sekil { u: k.u; renk: k.basRenk; d: "M-2.35 .1C-2.4 -1.5 -1.3 -2.6 .2 -2.6C1.7 -2.6 2.6 -1.4 2.4 .3C2.3 .8 2 1.1 1.7 1C1.6 .2 1 -.3 .2 -.2C-.8 -.1 -1.6 .2 -2.35 .1Z" }
            Rectangle {
                x: k.u * 0.95 - width / 2; y: -k.u * 0.65 - height / 2; width: Math.max(1.2, k.u * 0.85); height: width; radius: width / 2; color: k.goz
                Rectangle { visible: k.u > 1.2; x: parent.width * 0.5; y: parent.height * 0.12; width: parent.width * 0.32; height: width; radius: width / 2; color: "#ffffff"; opacity: 0.8 }
            }
        }
        Loader { active: k.ucuyor; x: k.u * 0.3; y: -k.u * 5.2; sourceComponent: Component { Kan { renk: k.sirt; renkUc: k.kanat } } }   // yakındaki kanat
    }
}
