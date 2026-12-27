import QtQuick
import QtQuick.Shapes

// Tek bir "adacık": yarı saydam mor gece dolgusu, pembeden camgöbeğine neon kenar.
Item {
    id: island

    property real fillOpacity: 0.78
    property real borderWidth: Math.max(1, Math.round(height / 34))
    property real radius: Math.round(height * pal.radius)
    property real pad: Math.round(height * 0.17)
    property real contentWidth: 0
    property bool lit: false          // müzik çalarken kenar biraz daha parlak
    property real flash: 0            // 0..1: Kroko kuyruğunu vurunca kenar neon çakar
    property bool bare: false         // true: arka plan ve kenar yok (başka bir pencerenin içine gömülünce)
    default property alias content: box.data

    implicitWidth: Math.round(contentWidth + pad * 2)
    implicitHeight: 48

    SynthColors { id: pal }

    // dış hale (sadece parlarken)
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: island.radius + 2
        color: "transparent"
        border.width: 2
        border.color: Qt.rgba(1, 0.18, 0.66, 0.22)
        visible: island.lit && !island.bare && pal.neon
    }

    // neon çakma (kuyruk vuruşu)
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: island.radius + 3
        color: "transparent"
        border.width: 3
        border.color: Qt.rgba(0.18, 0.89, 0.9, 0.55)
        opacity: island.flash
        visible: island.flash > 0.01 && !island.bare && pal.neon
    }

    // dolgu: synthwave'de mor gece, sade temalarda temanın zemini.
    // Açılır pencereler (fillOpacity >= 0.9) sade temalarda daha koyu: arkalarında bulanıklık yok.
    readonly property real fillA: Math.min(1, fillOpacity * (fillOpacity >= 0.9 ? pal.panelMul : pal.islandMul))
    Rectangle {
        visible: !island.bare
        anchors.fill: parent
        anchors.margins: island.borderWidth * 0.5
        radius: island.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: pal.a(pal.islandTop, pal.islandTop.a * island.fillA) }
            GradientStop { position: 1.0; color: pal.a(pal.islandBottom, pal.islandBottom.a * island.fillA) }
        }
    }

    // üstte ince parlama
    Rectangle {
        x: island.radius * 0.8
        width: parent.width - 2 * x
        y: island.borderWidth + 1
        height: 1
        color: pal.highlight
        visible: !island.bare && pal.highlight.a > 0
    }

    // sade temalar: ince düz kenar
    Rectangle {
        visible: !island.bare && !pal.neon
        anchors.fill: parent
        radius: island.radius
        color: "transparent"
        border.width: 1
        border.color: pal.a(pal.border, pal.borderAlpha)
    }

    Shape {
        visible: !island.bare && pal.neon
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: island.width; y2: island.height
                GradientStop { position: 0.0; color: pal.pink }
                GradientStop { position: 0.55; color: pal.violet }
                GradientStop { position: 1.0; color: pal.cyan }
            }
            PathRectangle {
                x: 0; y: 0
                width: island.width; height: island.height
                radius: island.radius
            }
            PathRectangle {
                x: island.borderWidth; y: island.borderWidth
                width: island.width - 2 * island.borderWidth
                height: island.height - 2 * island.borderWidth
                radius: Math.max(0, island.radius - island.borderWidth)
            }
        }
    }

    Rectangle {   // çakma anında kenarın üstünde beyaz-pembe parıltı
        anchors.fill: parent
        radius: island.radius
        color: "transparent"
        border.width: island.borderWidth + 1
        border.color: pal.hotPink
        opacity: island.flash
        visible: island.flash > 0.01 && !island.bare && pal.neon
    }

    Item {
        id: box
        anchors.fill: parent
        anchors.leftMargin: island.pad
        anchors.rightMargin: island.pad
    }
}
