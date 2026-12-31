import QtQuick
import "Parcalar.js" as T

// Camın dışında duran hayvan: soğuk dışarı ışığı ve içeriden vuran ateş ışığı.
Item {
    id: c
    property var oda: null
    property string ad: ""
    property real px: 0.5; property real py: 1; property real boy: 1       // pencerenin içinde (0..1); boy: yüksekliğe göre
    property real gor: 0
    property int ayna: 1
    property real koyu: 0.5
    readonly property var o: T.P[ad] || [1, 1, 0, 0, 100]
    readonly property real k: parent ? parent.height * boy / o[1] : 1
    visible: gor > 0.01
    x: parent ? parent.width * px : 0; y: parent ? parent.height * py : 0
    // parca.frag ile aynı: sahte bir karakter
    readonly property var is: oda ? oda.isik : null
    Item {
        transform: Scale { xScale: c.ayna }
        ShaderEffect {
            x: -c.o[2] * c.k; y: -c.o[1] * c.k; width: c.o[0] * c.k; height: c.o[1] * c.k
            property var alb: c.oda ? c.oda.resimler.al(c.ad) : null
            property var nor: c.oda ? c.oda.resimler.al(c.ad + "_n") : null
            property vector4d kare: Qt.vector4d(-1.0, 2.1, 1.5, 1.2)
            property real derinlik: 8.75; property real ters: 0; property real parlakE: 1; property real aynali: c.ayna
            readonly property real g: c.oda ? c.oda.gece : 1
            property vector4d is1: Qt.vector4d(1.6, 0.9, 7.0, c.oda ? c.oda.atesI * 1.9 : 0); property vector4d rn1: Qt.vector4d(1, 0.52, 0.22, 1)
            property vector4d is2: Qt.vector4d(-0.9, 1.4, 7.2, c.oda ? c.oda.lamba * 0.3 : 0); property vector4d rn2: Qt.vector4d(1, 0.62, 0.3, 1)
            property vector4d is3: Qt.vector4d(0, 0, 0, 0); property vector4d rn3: Qt.vector4d(0, 0, 0, 0)
            property vector4d ort: Qt.vector4d(0.030 * g + 0.42 * (1 - g), 0.040 * g + 0.46 * (1 - g), 0.066 * g + 0.52 * (1 - g), 1)
            property vector4d arka: Qt.vector4d(0.10 * g + 0.4 * (1 - g), 0.16 * g + 0.42 * (1 - g), 0.26 * g + 0.46 * (1 - g), 1)
            property vector4d ust: Qt.vector4d(0.03 * g + 0.30 * (1 - g), 0.035 * g + 0.30 * (1 - g), 0.05 * g + 0.30 * (1 - g), 1)
            vertexShader: Qt.resolvedUrl("shaders/parca.vert.qsb")
            fragmentShader: Qt.resolvedUrl("shaders/parca.frag.qsb")
        }
    }
}
