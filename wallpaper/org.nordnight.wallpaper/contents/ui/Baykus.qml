import QtQuick

// Nord Gece v8.1: baykuş. (0,0) ayaklarının ortası; "b" gövde boyu (piksel), başıyla ~1,6 b.
// Konunca bize bakar: yüz çemberi, kapalı kanatlar, tüylü ayaklar; başını "don" kadar çevirir
// (-1 sola, 0 bize, 1 sağa, 1,15'ten ötesi arkasına). Uçarken yandan görünür: öne yatık gövde, kısa
// yelpaze kuyruk, geniş ve yuvarlak uçlu kanatlar. guc 1 çırpar, 0 süzülür; konma 0..1 inişte doğrulur,
// ayaklarını uzatır. Kar baykuşu ile kuru ağaçtaki kulaklı baykuş aynı çizimi başka renklerle kullanır.
Item {
    id: k
    width: 0; height: 0
    property real b: 30
    property int yon: 1
    property bool ucuyor: false
    property real faz: 0
    property real guc: 1
    property real konma: 0
    property real don: 0
    property bool kirp: false
    property bool kulakli: false         // kulak tüyleri (kuru ağaçtaki)
    property bool kuyruk: false          // konunca dalın altından görünen kuyruk
    property color renk: "#efefec"
    property color golge: Qt.darker(renk, 1.12)      // kapalı kanatlar, kuyruk, uzaktaki kanat
    property color yuz: Qt.lighter(renk, 1.04)
    property color desen: "#606468"
    property color goz: "#f2cc4a"
    property real gozIsik: 1
    property color gaga: "#33322f"

    readonly property real u: b / 10
    property real uc: ucuyor ? 1 : 0     // konarken ve kalkarken iki görünüş kısa sürede birbirine karışır
    Behavior on uc { NumberAnimation { duration: 180 } }

    // ====================== konmuş (bize dönük) ======================
    Item {
        visible: k.uc < 0.99
        opacity: 1 - k.uc
        readonly property bool yuzVar: Math.abs(k.don) < 1.15
        readonly property real kay: Math.max(-1.15, Math.min(1.15, k.don)) * 1.45      // yüzün kayması (u)
        id: kon
        Sekil { visible: k.kuyruk; u: k.u; renk: k.golge; d: "M-1.5 -2L-1.2 2.6C-.6 3.2 .6 3.2 1.2 2.6L1.5 -2Z" }
        // ayaklar: tüylü, uçlarında tırnaklar
        Sekil { u: k.u; renk: k.desen; cizgi: 0.38; d: "M-2 -.2l-.25 .45M-1.35 -.1v.5M-.7 -.2l.25 .45M2 -.2l.25 .45M1.35 -.1v.5M.7 -.2l-.25 .45" }
        // gövde: armut gibi, altta daralır
        Sekil { u: k.u; renk: k.renk; d: "M-3.7 -9.8C-4.9 -6.4 -4.3 -2.4 -2.2 -.4C-1.5 .2 -.7 .1 0 -.3C.7 .1 1.5 .2 2.2 -.4C4.3 -2.4 4.9 -6.4 3.7 -9.8C2.6 -12 -2.6 -12 -3.7 -9.8Z" }
        // göğüsteki kısa bantlar
        Sekil { u: k.u; renk: k.desen; cizgi: 0.34
                d: "M-1.9 -7.4q.45 .35 .9 0M-.4 -7.6q.45 .35 .9 0M1.1 -7.4q.45 .35 .9 0M-1.5 -5.9q.4 .35 .8 0M.7 -5.9q.4 .35 .8 0M-.4 -5.2q.4 .35 .8 0M-1.4 -4.1q.35 .3 .7 0M.7 -4.1q.35 .3 .7 0M-.3 -3.1q.3 .3 .6 0" }
        // kapalı kanatlar: omuzdan aşağı, uçları altta sivrilir
        Sekil { u: k.u; renk: k.golge; d: "M-3.2 -10.3C-5.2 -8.6 -5.5 -4.6 -4 -1.7C-3.6 -.9 -3 -.3 -2.4 .1C-2.3 -1.4 -2.5 -2.2 -2.4 -3.4C-2.3 -5.9 -2.4 -8.4 -3.2 -10.3Z" }
        Sekil { u: k.u; renk: k.golge; d: "M3.2 -10.3C5.2 -8.6 5.5 -4.6 4 -1.7C3.6 -.9 3 -.3 2.4 .1C2.3 -1.4 2.5 -2.2 2.4 -3.4C2.3 -5.9 2.4 -8.4 3.2 -10.3Z" }
        Sekil { u: k.u; renk: k.desen; cizgi: 0.40
                d: "M-4.4 -7.8q.5 .45 1.1 .1M-4.6 -6.2q.55 .45 1.3 .1M-4.5 -4.6q.55 .45 1.4 .1M-4.1 -3.1q.5 .4 1.2 .1M4.4 -7.8q-.5 .45 -1.1 .1M4.6 -6.2q-.55 .45 -1.3 .1M4.5 -4.6q-.55 .45 -1.4 .1M4.1 -3.1q-.5 .4 -1.2 .1" }
        // baş
        Item {
            y: -k.u * 9.4
            rotation: k.don * 3
            Sekil { visible: k.kulakli; u: k.u; renk: k.renk; d: "M-3.4 -4.2C-3.7 -5.8 -3.8 -7 -3.5 -8.2C-2.5 -7.5 -1.6 -6.6 -1 -5.6ZM3.4 -4.2C3.7 -5.8 3.8 -7 3.5 -8.2C2.5 -7.5 1.6 -6.6 1 -5.6Z" }
            Sekil { u: k.u; renk: k.renk; d: "M-3.75 -2.9C-3.8 -5.4 -2.2 -6.9 0 -6.9C2.2 -6.9 3.8 -5.4 3.75 -2.9C3.7 -.8 2.2 .5 0 .5C-2.2 .5 -3.7 -.8 -3.75 -2.9Z" }
            // başın üstündeki (arkaya dönünce ensesindeki) benekler
            Sekil { u: k.u; renk: k.desen; cizgi: 0.32
                    d: kon.yuzVar ? "M-1.3 -6.1h.3M-.15 -6.35h.3M1 -6.1h.3" : "M-1.9 -4.9h.4M-.6 -5.4h.4M.8 -5.2h.4M1.9 -4.4h.3M-1.2 -3.6h.4M.3 -3.9h.4M1.3 -2.9h.4M-2.2 -2.6h.3M-.4 -2.3h.4" }
            Item {   // yüz: baş dönünce o yana kayar ve daralır
                visible: kon.yuzVar
                x: kon.kay * k.u
                transform: Scale { xScale: 1 - 0.30 * Math.min(1, Math.abs(k.don)) }
                Sekil { u: k.u; renk: k.yuz; d: "M0 -4.9C-.9 -5.5 -2.9 -5 -3.05 -2.9C-3.1 -1.2 -1.6 -.1 0 -.1C1.6 -.1 3.1 -1.2 3.05 -2.9C2.9 -5 .9 -5.5 0 -4.9Z" }
                Sekil { visible: k.kulakli; u: k.u; renk: k.desen; cizgi: 0.42; d: "M-2.9 -4.6C-2 -5.2 -.7 -4.9 0 -3.7C.7 -4.9 2 -5.2 2.9 -4.6" }     // çatık kaşlar
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        readonly property real c: Math.max(1.6, k.u * 1.55)
                        x: (index === 0 ? -1.38 : 1.38) * k.u - c / 2; y: -k.u * 3.15 - height / 2
                        width: c; height: k.kirp ? Math.max(1, k.u * 0.28) : c; radius: height / 2
                        color: k.goz; opacity: k.gozIsik
                        Rectangle { visible: !k.kirp; anchors.centerIn: parent; width: parent.width * 0.52; height: width; radius: width / 2; color: "#121212"; opacity: 0.95 }
                        Rectangle { visible: !k.kirp && k.u > 1.6; x: parent.width * 0.52; y: parent.height * 0.24; width: parent.width * 0.17; height: width; radius: width / 2; color: "#ffffff"; opacity: 0.85 }
                    }
                }
                Sekil { u: k.u; renk: k.gaga; d: "M-.42 -2.5C-.2 -2.8 .2 -2.8 .42 -2.5C.4 -1.8 .2 -1.3 0 -1C-.2 -1.3 -.4 -1.8 -.42 -2.5Z" }
            }
        }
    }

    // ====================== uçarken (yandan) ======================
    Item {
        visible: k.uc > 0.01
        opacity: k.uc
        y: -k.u * 4.5 + k.u * 0.7 * k.guc * -Math.cos(k.faz)       // inişte kanat vururken gövde yükselir
        transform: Scale { xScale: k.yon }
        Item {
            rotation: -4 - 38 * k.konma
            component Kan: Kanat {
                u: k.u; boy: 4.6; faz: k.faz; guc: k.guc; genlik: 1.0; suzul: 0.62
                ic: "M2.2 .5C2.6 -1.6 2.7 -3.2 2.5 -4.6L-3.4 -4.6C-4.1 -4.2 -4.2 -3.6 -3.6 -3.2C-4.2 -2.8 -4.2 -2 -3.5 -1.6C-3.9 -1.1 -3.7 0 -2.8 .5Z"
                dis: "M2.5 0C2.5 -2.5 1.9 -5.2 .7 -7.2C.3 -7.9 -.5 -7.8 -.6 -7.1C-1.2 -7.4 -1.8 -7 -1.8 -6.3C-2.5 -6.4 -3 -5.8 -2.8 -5.1C-3.5 -5 -3.8 -4.3 -3.5 -3.6C-4.2 -3.3 -4.3 -2.4 -3.8 -1.9C-4.3 -1.4 -4.2 -.4 -3.4 0Z"
                desenIc: "M1.4 -1.2q-1 .5 -2 .1M-1.8 -1.3q-.7 .3 -1.2 .1M1.5 -2.7q-1.1 .5 -2.2 .1M-2 -2.8q-.7 .3 -1.2 .1M1.4 -4q-1.1 .4 -2.2 .1M-2 -4.1q-.5 .2 -1 .1"
                desenDis: "M1.5 -1.3q-1.1 .4 -2.2 0M-1.9 -1.4q-.8 .2 -1.3 0M1.2 -2.9q-1.1 .4 -2.1 0M-2 -3q-.6 .2 -1 0M.8 -4.5q-1 .4 -1.9 0M.2 -6q-.6 .2 -1.1 0"
                desenKalin: 0.42; renkDesen: k.desen
            }
            // uzaktaki kanat (koyu)
            Kan { x: k.u * 2.9; y: -k.u * 1.5; renk: Qt.darker(k.golge, 1.12); renkUc: Qt.darker(k.golge, 1.16); desenKalin: 0.30; faz: k.faz + 0.15 }
            // kuyruk: kısa yelpaze, bantlı
            Item {
                x: -k.u * 4.2; y: k.u * 0.6
                rotation: 6 + 26 * k.konma
                Sekil { u: k.u; renk: k.golge; d: "M.6 -1.1L-3.6 -1.7C-4.3 -1.6 -4.3 -1.1 -4 -.9C-4.5 -.6 -4.5 0 -4.1 .3C-4.4 .7 -4.2 1.2 -3.6 1.3L.6 1Z" }
                Sekil { u: k.u; renk: k.desen; cizgi: 0.40; d: "M-1.4 -1.1q.3 1 0 2M-2.8 -1.3q.3 1.2 0 2.3" }
            }
            // ayaklar: uçarken toplu, konarken öne uzanır
            Item {
                x: -k.u * (1.8 - 2.6 * k.konma); y: k.u * 1.6
                rotation: 78 - 100 * k.konma
                Sekil { u: k.u; renk: k.yuz; d: "M-.8 -.6C-.9 .6 -.7 1.8 -.4 2.6L.5 2.6C.8 1.8 .9 .6 .8 -.6Z" }
                Sekil { u: k.u; renk: k.gaga; cizgi: 0.36; d: "M-.3 2.6l-.4 .8M.1 2.7v.9M.5 2.6l.4 .8" }
            }
            // gövde: başa doğru dolgun, kuyruğa doğru incelir
            Sekil { u: k.u; renk: k.renk; d: "M4.6 -2.4C2.6 -3.2 -.6 -2.9 -3 -1.6C-4.2 -1 -5.2 -.6 -5.6 0C-5 .9 -3.6 1.6 -1.8 2.1C.8 2.8 3.6 2.4 5 .6Z" }
            Sekil { u: k.u; renk: k.desen; cizgi: 0.34; d: "M-2.4 .9q.4 .35 .8 .1M-.9 1.3q.4 .35 .8 .1M.7 1.5q.4 .35 .8 .1M-1.6 -.1q.4 .3 .8 .1M2 .9q.4 .3 .8 0M.1 .3q.4 .3 .8 .1" }
            // baş: gövde yatınca da ileriye bakar
            Item {
                x: k.u * 5.0; y: -k.u * 1.3
                rotation: 4 + 34 * k.konma
                Sekil { visible: k.kulakli; u: k.u; renk: k.renk; d: "M-.6 -2.7C-1.4 -3.6 -2.2 -4.2 -3 -4.4C-2.9 -3.3 -2.4 -2.4 -1.8 -1.8Z" }
                Sekil { u: k.u; renk: k.renk; d: "M-3 .2C-3.1 -1.9 -1.5 -3.2 .4 -3.1C2.2 -3 3 -1.9 3 -.3C3 1.6 1.7 2.7 0 2.7C-1.8 2.7 -2.9 1.7 -3 .2Z" }
                Sekil { u: k.u; renk: k.yuz; d: "M2.9 -1.2C2.4 -2.5 .6 -2.3 .3 -.6C.1 1 1.3 2.2 2.3 1.8C2.9 1.4 3.1 .1 2.9 -1.2Z" }
                Rectangle {
                    x: k.u * 1.75 - width / 2; y: -k.u * 0.65 - height / 2
                    width: Math.max(1.6, k.u * 1.15); height: width; radius: width / 2
                    color: k.goz; opacity: Math.max(0.5, k.gozIsik)
                    Rectangle { x: parent.width * 0.32; y: parent.height * 0.22; width: parent.width * 0.55; height: width; radius: width / 2; color: "#121212" }
                }
                Sekil { u: k.u; renk: k.gaga; d: "M2.6 -.1C3.3 0 3.6 .5 3.4 1.2C3 1.1 2.6 .8 2.4 .4Z" }
            }
            // yakındaki kanat
            Kan { x: k.u * 1.4; y: -k.u * 0.7; renk: k.renk; renkUc: Qt.tint(k.renk, Qt.rgba(k.golge.r, k.golge.g, k.golge.b, 0.55)) }
        }
    }
}
