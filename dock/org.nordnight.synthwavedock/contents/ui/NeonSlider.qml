import QtQuick

// Neon kaydırıcı (0..1). Sürüklerken moved, bırakınca released. Tekerlek ±%5.
Item {
    id: s
    SynthColors { id: pal }
    property real value: 0
    readonly property bool pressed: ma.pressed
    signal moved(real v)
    signal released(real v)
    height: 22

    property real shown: value
    onValueChanged: if (!ma.pressed) shown = value

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 8
        radius: 4
        color: Qt.rgba(1, 1, 1, 0.1)
        Rectangle {
            height: parent.height
            radius: 4
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, s.shown)))
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: pal.sunMid }
                GradientStop { position: 1; color: pal.sunTop }
            }
        }
    }
    Rectangle {
        width: 20; height: 20; radius: 10
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(s.width - width, s.width * s.shown - width / 2))
        color: "white"
        border.width: 2
        border.color: pal.gold
        scale: ma.pressed ? 1.15 : (ma.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 90 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(mx) { return Math.max(0, Math.min(1, (mx - 6) / s.width)); }
        onPressed: mouse => { s.shown = at(mouse.x); s.moved(s.shown); }
        onPositionChanged: mouse => { if (pressed) { s.shown = at(mouse.x); s.moved(s.shown); } }
        onReleased: mouse => { s.shown = at(mouse.x); s.released(s.shown); }
        property real acc: 0
        onWheel: wheel => {
            acc += wheel.angleDelta.y;
            var steps = 0;
            while (acc >= 120) { acc -= 120; steps++; }
            while (acc <= -120) { acc += 120; steps--; }
            if (steps !== 0) {
                s.shown = Math.max(0, Math.min(1, Math.round((s.shown + steps * 0.05) * 20) / 20));
                wheelTimer.restart();
                s.moved(s.shown);
            }
        }
    }
    // tekerlek bırakılınca son değeri bir kez daha gönder (ddcutil yalnız bırakınca yazar)
    Timer { id: wheelTimer; interval: 500; onTriggered: s.released(s.shown) }
}
