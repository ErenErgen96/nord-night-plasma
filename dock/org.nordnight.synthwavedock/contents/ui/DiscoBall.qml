import QtQuick
import QtQuick.Shapes

// İpte asılı dönen disko topu. Dönme hissi: her kuşak (satır) kendi içinde yana kayan
// küçük aynalar. Kendisi zamanlayıcı çalıştırmaz; phase dışarıdan artar.
Item {
    id: ball
    property real phase: 0            // tur sayısı gibi düşün: 1 = aynalar bir tur kaydı
    property real stringLen: 8
    property bool dancing: false
    readonly property real d: width
    readonly property real r: d / 2
    readonly property int rows: 7
    readonly property int cols: 9      // ekvatorda görünen ayna sayısı
    readonly property real tile: d / cols
    height: stringLen + d

    SynthColors { id: pal }
    // gümüş-lila aynalar, arada pembe ve camgöbeği parıltı
    readonly property var colors: ["#efeaff", "#cfc6f2", "#a99dd8", "#8475c0", "#e2dcff", "#b8acec",
                                   "#ff9be0", "#9af4f6", "#f6f2ff", "#9d8fd2"]
    function hash(a, b) {
        var h = (a * 73856093) ^ (b * 19349663);
        h = (h ^ (h >>> 13)) * 1274126177;
        return Math.abs(h ^ (h >>> 16));
    }

    // ip
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 1.5
        height: ball.stringLen + 2
        color: Qt.rgba(0.77, 0.6, 0.91, 0.7)
    }

    Item {
        id: sphere
        y: ball.stringLen
        width: ball.d; height: ball.d

        // hale (müzik çalarken biraz daha parlak)
        Rectangle {
            anchors.centerIn: parent
            width: ball.d * 1.5; height: width
            radius: width / 2
            color: pal.hotPink
            opacity: ball.dancing ? 0.16 : 0.08
        }

        Repeater {
            model: ball.rows
            delegate: Item {
                id: band
                readonly property int row: index
                readonly property real bh: ball.d / ball.rows
                readonly property real cy: (index + 0.5) * bh - ball.r
                readonly property real half: Math.sqrt(Math.max(0, ball.r * ball.r - cy * cy))
                // kutuplara doğru aynalar daralır, kayma da yavaşlar (küre izlenimi)
                readonly property real tw: Math.max(3, ball.tile * (0.55 + 0.45 * half / ball.r))
                readonly property real scroll: ball.phase * ball.cols * tw
                readonly property int first: Math.floor(scroll / tw)
                x: ball.r - half
                y: index * bh
                width: half * 2
                height: bh - 0.8
                clip: true
                Repeater {
                    model: Math.ceil(band.width / band.tw) + 2
                    delegate: Rectangle {
                        readonly property int k: band.first + index
                        x: index * band.tw - (band.scroll - band.first * band.tw)
                        width: band.tw - 0.8
                        height: band.height
                        radius: 0.6
                        color: ball.colors[ball.hash(k, band.row + 7) % ball.colors.length]
                    }
                }
            }
        }

        // gölge: kenarlar koyu, sol üst parlak
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 1.2
                strokeColor: Qt.rgba(0.64, 0.29, 1, 0.8)
                fillGradient: RadialGradient {
                    centerX: ball.r * 0.75; centerY: ball.r * 0.7
                    centerRadius: ball.r * 1.25
                    focalX: ball.r * 0.6; focalY: ball.r * 0.55
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.18) }
                    GradientStop { position: 0.55; color: Qt.rgba(0.08, 0.03, 0.16, 0.05) }
                    GradientStop { position: 1.0; color: Qt.rgba(0.05, 0.01, 0.12, 0.75) }
                }
                PathAngleArc { centerX: ball.r; centerY: ball.r; radiusX: ball.r; radiusY: ball.r; startAngle: 0; sweepAngle: 360 }
            }
        }
        // parıltı yıldızı: ara ara yanar
        Item {
            x: ball.r * 0.5; y: ball.r * 0.42
            width: ball.d * 0.34; height: width
            opacity: Math.max(0, Math.sin(ball.phase * 6.283 * 3)) * 0.95
            rotation: ball.phase * 90
            Rectangle { anchors.centerIn: parent; width: parent.width; height: 1.5; radius: 1; color: "white" }
            Rectangle { anchors.centerIn: parent; width: 1.5; height: parent.height; radius: 1; color: "white" }
            Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: "white" }
        }
    }
}
