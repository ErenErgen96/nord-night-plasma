import QtQuick

// Nord Gece v4: kulübenin kar motosikleti. (0,0) kızağın (ski) altının ortası; burnu yon yönüne bakar.
// far: farın ışığı açık mı. kizak: arkasında küçük bir yük kızağı; yuk: kızakta çuval ve kutular.
Item {
    id: m
    width: 0; height: 0
    property real eh: 1000
    property int yon: 1
    property bool far: false
    property bool kizak: false
    property bool yuk: false
    property real t: 0
    property real titre: 0               // motor çalışırken hafif titreme (0..1)
    property color govde: "#5d3438"
    property color koyu: "#1b1e24"
    property color metal: "#4c535e"
    property color tahta: "#5a4a3d"
    readonly property real u: eh * 0.001

    transform: Scale { xScale: m.yon }

    // farın ışığı: önüne doğru genişleyen sıcak bir koni (bir kez çizilir)
    Canvas {
        id: isik
        visible: m.far
        width: m.u * 70; height: m.u * 18
        x: m.u * 11; y: -m.u * 13 - height / 2
        opacity: 0.55 + 0.05 * Math.sin(m.t * 9)
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var g = ctx.createLinearGradient(0, 0, width, 0);
            g.addColorStop(0.0, Qt.rgba(1.0, 0.93, 0.75, 0.55));
            g.addColorStop(1.0, Qt.rgba(1.0, 0.93, 0.75, 0.0));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.moveTo(0, height * 0.42);
            ctx.lineTo(width, 0);
            ctx.lineTo(width, height);
            ctx.lineTo(0, height * 0.58);
            ctx.closePath();
            ctx.fill();
        }
    }

    Item {
        y: -m.titre * m.u * 0.6 * Math.abs(Math.sin(m.t * 37))
        // arkadaki yük kızağı
        Item {
            visible: m.kizak
            Rectangle { x: -m.u * 42; y: -m.u * 2.2; width: m.u * 20; height: m.u * 1.6; radius: height / 2; color: m.metal }
            Rectangle { x: -m.u * 41; y: -m.u * 6; width: m.u * 18; height: m.u * 4; color: m.tahta }
            Rectangle { x: -m.u * 23; y: -m.u * 4.5; width: m.u * 5; height: m.u * 0.8; color: m.koyu }      // çeki demiri
            Rectangle { visible: m.yuk; x: -m.u * 40; y: -m.u * 12; width: m.u * 7; height: m.u * 6.5; radius: m.u * 0.6; color: Qt.lighter(m.tahta, 1.35) }
            Rectangle { visible: m.yuk; x: -m.u * 32; y: -m.u * 13.5; width: m.u * 7; height: m.u * 8; radius: m.u * 3; color: "#8a7f6c" }  // çuval
            Rectangle { visible: m.yuk; x: -m.u * 39; y: -m.u * 16; width: m.u * 5; height: m.u * 4; radius: m.u * 0.5; color: Qt.lighter(m.tahta, 1.15) }
        }
        // ski (öne kıvrık)
        Rectangle { x: -m.u * 2; y: -m.u * 1.6; width: m.u * 16; height: m.u * 1.4; radius: height / 2; color: m.metal }
        Rectangle { x: m.u * 12.5; y: -m.u * 3.2; width: m.u * 1.4; height: m.u * 2.5; radius: width / 2; color: m.metal; rotation: 35 }
        // palet
        Rectangle { x: -m.u * 18; y: -m.u * 6; width: m.u * 16; height: m.u * 5; radius: m.u * 2.2; color: m.koyu }
        // gövde
        Rectangle { x: -m.u * 18; y: -m.u * 12; width: m.u * 30; height: m.u * 7; radius: m.u * 3; color: m.govde }
        Rectangle { x: m.u * 4; y: -m.u * 14.5; width: m.u * 10; height: m.u * 6; radius: m.u * 3; color: m.govde }   // burun
        // sele
        Rectangle { x: -m.u * 16; y: -m.u * 14; width: m.u * 16; height: m.u * 3; radius: m.u * 1.4; color: m.koyu }
        // gidon ve ön cam
        Rectangle { x: m.u * 3; y: -m.u * 19; width: m.u * 1.2; height: m.u * 6; color: m.koyu; rotation: -15 }
        Rectangle { x: m.u * 5.5; y: -m.u * 20; width: m.u * 4; height: m.u * 6; radius: m.u * 1; color: Qt.rgba(0.55, 0.62, 0.70, 0.45); rotation: 20 }
        // far camı
        Rectangle {
            x: m.u * 11.5; y: -m.u * 13.8; width: m.u * 2.2; height: m.u * 1.8; radius: m.u * 0.8
            color: m.far ? "#fff2d0" : "#3a3f48"
        }
    }
}
