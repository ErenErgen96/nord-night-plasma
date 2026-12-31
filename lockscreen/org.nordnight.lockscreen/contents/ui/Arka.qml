import QtQuick

// Arka pencereden görünen dışarısı: masaüstündeki duvar kağıdında kulübenin arkasında kalan orman, tepeler,
// dağlar ve gökyüzü; aynı mevsim, saat ve hava. Kar ya da yağmur yağar, ay geçer, tren uzaktan geçer.
Item {
    id: a
    readonly property real tipi: s && s.yonO ? s.yonO.tipi : 0
    property var s: null                  // Sahne: gece, mevA, mevB, bulut, t, yagis, ay...
    property bool canli: true
    property real tren: -1                // 0..1: trenin yolu, -1 yok
    readonly property real gece: s ? s.gece : 1
    clip: true
    readonly property real vw: width * 1.45
    readonly property real vh: vw * 9 / 16
    ShaderEffect {
        width: a.vw; height: a.vh
        x: -a.vw * 0.20; y: -a.vh * 0.02
        property real time: a.s ? a.s.t : 0
        property real enerji: 0; property real nabiz: 0; property real nabizX: 1; property real nabizYas: 10
        property real aspect: 16 / 9
        property real gece: a.gece
        property real bulut: a.s ? a.s.bulut : 0
        property real aurora: a.s ? a.s.aurora : 1
        property real stars: gece * Math.max(0, 1 - bulut * 1.3)
        property real parlak: 1.0
        property real aurT: a.s ? a.s.aurT : 0
        property real yazK: a.s ? a.s.mev.yazK : 0
        property vector4d kay: Qt.vector4d(0, 0, 1, 1)
        fragmentShader: Qt.resolvedUrl("shaders/sky.frag.qsb")
    }
    Ay {
        visible: opacity > 0.02
        opacity: a.s ? Math.max(0, (a.gece - 0.25) / 0.75) * (1 - 0.85 * a.s.bulut) : 0
        width: a.height * 0.105; height: width
        x: a.s ? a.width * (-0.30 + 1.6 * a.s.ayP) - width / 2 : 0
        y: a.s ? a.height * (0.52 - 0.40 * Math.sin(Math.PI * Math.max(0, Math.min(1, a.s.ayP)))) - height / 2 : 0
        renk: "#eceff4"; golge: "#3b4252"; parilti: 0.3
    }
    Image { id: onc; visible: false; asynchronous: true; smooth: true; mipmap: true; cache: false; source: Qt.resolvedUrl("resim/oncam.png") }
    Image { id: orm; visible: false; asynchronous: true; smooth: true; mipmap: true; cache: false; source: Qt.resolvedUrl("resim/orman.png") }
    Image { id: klb; visible: false; asynchronous: true; smooth: true; mipmap: true; cache: false; source: Qt.resolvedUrl("resim/kulube.png") }
    component Kara: ShaderEffect {
        property real aspect: a.height > 0 ? a.width / a.height : 1.2
        property real gece: a.gece
        property real bulut: a.s ? a.s.bulut : 0
        property real parlak: 1.0
        property real pxU: 1 / Math.max(1, a.height)
        property real yH: 0.665
        property real cabX: 0.2
        property real bandY0: 0; property real bandY1: 1; property real yalnizOrman: 0; property real bandX0: 0; property real bandX1: 1; property real yiginDagik: 0
        property vector4d mevA: a.s ? a.s.mevA : Qt.vector4d(1, 1, 0, 0)
        property vector4d mevB: a.s ? a.s.mevB : Qt.vector4d(0, 0, 0, 1)
        // kıyı çizgisi (0,665) pencerenin %80'ine gelsin: kayma = 0,80 - 0,665 * büyütme
        property vector4d kY: Qt.vector4d(0, 0, 1, 0)
        property vector4d kK: Qt.vector4d(0.5 - 0.560 * 9.0, 0.815 - 0.665 * 9.0, 9.0, 1)
        property vector4d kA: Qt.vector4d(0.5 - 0.545 * 6.2, 0.795 - 0.665 * 6.2, 6.2, 1)
        property vector4d kT: Qt.vector4d(0.5 - 0.66 * 2.6, 0.80 - 0.665 * 2.6, 2.6, 1)
        property vector4d kD: Qt.vector4d(0.5 - 0.70 * 1.75, 0.79 - 0.665 * 1.75, 1.75, 1)
        property real dolu: 1
        property real evYok: 1
        property var onCamTex: onc; property var ormanTex: orm; property var kulubeTex: klb
        fragmentShader: Qt.resolvedUrl("shaders/manzara.frag.qsb")
    }
    Item {   // kara: yalnızca saat, hava, mevsim değişince yeniden çizilir
        anchors.fill: parent
        layer.enabled: true
        Kara { anchors.fill: parent }
    }
    // tren: ağaçların arkasından, tepenin dibinden geçer (ağaçlar bir kez daha önüne çizilir)
    Item {
        visible: a.tren >= 0
        anchors.fill: parent
        Item {
            readonly property real b: a.height * 0.0145
            x: a.width * (1.15 - 2.6 * a.tren); y: a.height * 0.765
            Repeater {
                model: 7
                Item {
                    required property int index
                    x: index * parent.b * 17.4
                    Rectangle { y: -parent.parent.b * 5.4; width: parent.parent.b * 16.4; height: parent.parent.b * 5.0; radius: parent.parent.b * (parent.index === 0 ? 1.8 : 0.7); color: Qt.rgba(0.30 - 0.19 * a.gece, 0.17 - 0.09 * a.gece, 0.18 - 0.08 * a.gece, 1) }
                    Rectangle { y: -parent.parent.b * 5.4; width: parent.parent.b * 16.4; height: parent.parent.b * 0.8; radius: parent.parent.b * 0.4; color: Qt.rgba(0.62 - 0.32 * a.gece, 0.66 - 0.33 * a.gece, 0.72 - 0.34 * a.gece, 1) }
                    Repeater { model: parent.index === 0 ? 2 : 5
                        Rectangle { required property int index; readonly property real bb: parent.parent.b; x: bb * (1.7 + index * 2.8); y: -bb * 3.9; width: bb * 1.7; height: bb * 1.6; radius: bb * 0.3; color: Qt.rgba(1.0 - 0.45 * (1 - a.gece), 0.80 - 0.25 * (1 - a.gece), 0.46 + 0.15 * (1 - a.gece), 1) } }
                }
            }
        }
        Item { anchors.fill: parent; layer.enabled: a.tren >= 0; Kara { anchors.fill: parent; yalnizOrman: 1 } }
    }
    Rectangle { anchors.fill: parent; visible: opacity > 0.01; opacity: 0.62 * a.tipi; color: Qt.rgba(0.80 - 0.62 * a.gece, 0.84 - 0.62 * a.gece, 0.90 - 0.60 * a.gece, 1) }   // tipinin perdesi
    Yagis {
        tipi: a.tipi; tipiT: a.s && a.s.yonO ? a.s.yonO.tipiT : 0
        anchors.fill: parent
        tur: a.s ? a.s.yagis : ""
        t: a.s ? a.s.t : 0
        renk: a.gece > 0.5 ? "#b9c3d6" : "#eef2f8"
    }
}
