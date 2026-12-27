import QtQuick

// Geniş kutu (Wi-Fi, Bluetooth): soldaki yuvarlak simge aç/kapat, gerisi alt sayfayı açar.
Rectangle {
    id: t
    SynthColors { id: pal }
    property string glyph: ""
    property string label: ""
    property string sub: ""
    property bool active: false
    property bool available: true
    property color accent: pal.cyan
    signal toggle()
    signal open()

    height: 64
    radius: 18
    color: openMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
    border.width: 1.5
    border.color: active ? Qt.rgba(accent.r, accent.g, accent.b, 0.7) : pal.a(pal.textDim, 0.28)

    MouseArea {
        id: openMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: t.open()
    }
    Rectangle {
        id: knob
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 42; height: 42; radius: 21
        opacity: t.available ? 1 : 0.45
        color: t.active ? Qt.rgba(t.accent.r, t.accent.g, t.accent.b, knobMouse.containsMouse ? 0.45 : 0.32)
                        : (knobMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07))
        border.width: 1.5
        border.color: t.active ? t.accent : pal.a(pal.textDim, 0.45)
        scale: knobMouse.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        NeonGlyph {
            anchors.centerIn: parent
            width: 20; height: 20
            color: t.active ? "white" : t.accent
            lineWidth: 2
            path: t.glyph
        }
        MouseArea {
            id: knobMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: t.available
            cursorShape: Qt.PointingHandCursor
            onClicked: t.toggle()
        }
    }
    Column {
        x: 62
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 62 - 26
        Text {
            text: t.label
            color: pal.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            text: t.sub
            color: pal.textDim
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }
    NeonGlyph {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 14; height: 14
        color: pal.textDim
        path: "M9 5 L16 12 L9 19"
    }
}
