import QtQuick

// Fırtınada açılan arka kapı: altı açı karesi, arkasında kar fırtınası ve gecenin soğuk ışığı.
Item {
    id: k
    property var oda; property var s; property real acik: 0
    anchors.fill: parent
    readonly property var acilar: [5, 10, 18, 26, 35, 44, 52, 60, 66, 72, 76, 80]
    readonly property int kare: { var a = acik * 80, i = 0; while (i < 11 && a > (acilar[i] + acilar[i + 1]) / 2) i++; return i; }
    readonly property bool gorunur: acik > 0.030
    Rectangle {   // dışarısı
        visible: k.gorunur && yam.hazir
        x: 0.6090 * k.width; y: 0.350 * k.height; width: 0.0850 * k.width; height: 0.352 * k.height; clip: true
        readonly property real g: k.oda.gece
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.66 - 0.53 * k.oda.gece, 0.72 - 0.56 * k.oda.gece, 0.80 - 0.57 * k.oda.gece, 1) }
            GradientStop { position: 0.74; color: Qt.rgba(0.78 - 0.56 * k.oda.gece, 0.82 - 0.55 * k.oda.gece, 0.88 - 0.52 * k.oda.gece, 1) }
            GradientStop { position: 0.80; color: k.s.mev.kar > 0.4 ? Qt.rgba(0.90 - 0.50 * k.oda.gece, 0.92 - 0.48 * k.oda.gece, 0.95 - 0.40 * k.oda.gece, 1) : Qt.rgba(0.40 - 0.28 * k.oda.gece, 0.42 - 0.29 * k.oda.gece, 0.32 - 0.20 * k.oda.gece, 1) }
            GradientStop { position: 1; color: k.s.mev.kar > 0.4 ? Qt.rgba(0.80 - 0.45 * k.oda.gece, 0.84 - 0.44 * k.oda.gece, 0.90 - 0.38 * k.oda.gece, 1) : Qt.rgba(0.32 - 0.23 * k.oda.gece, 0.34 - 0.24 * k.oda.gece, 0.26 - 0.17 * k.oda.gece, 1) }
        }
        Repeater { model: k.gorunur ? 46 : 0
            Rectangle { required property int index; readonly property real r: (index * 7919 % 997) / 997; readonly property real r2: (index * 4801 % 991) / 991; readonly property real p: (k.oda.t * (0.55 + 0.5 * r) + r2 * 7) % 1
                width: parent.height * (k.s.mev.kar > 0.4 ? 0.012 + 0.010 * r : 0.002); height: k.s.mev.kar > 0.4 ? width : parent.height * 0.06; radius: width / 2; rotation: k.s.mev.kar > 0.4 ? 0 : 35
                x: parent.width * (1.2 - 1.5 * p); y: parent.height * (((index * 3557 + 211) % 983) / 983 * 1.1 - 0.15 + p * 0.35); color: "#dfe6f2"; opacity: 0.75 * Math.sin(Math.PI * p) } }
    }
    Yama { id: yam; oda: k.oda; ad: "kapi"; yer: Qt.rect(0.600, 0.335, 0.104, 0.440); kareN: 12; kare: k.kare; gor: k.gorunur ? 1 : 0; iste: k.gorunur || (k.s.yonO && k.s.yonO.olay === "firtina") }
}
