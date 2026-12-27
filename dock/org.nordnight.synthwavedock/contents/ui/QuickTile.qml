import QtQuick

// Kontrol panelindeki kare kutu: simge, ad, durum. Açıkken neon dolgulu.
Rectangle {
    id: t
    SynthColors { id: pal }
    property string glyph: ""
    property string label: ""
    property string sub: ""
    property bool active: false
    property bool busy: false
    property bool available: true
    property color accent: pal.cyan
    signal clicked()
    signal rightClicked()

    width: 86; height: 80
    radius: 18
    opacity: available ? 1 : 0.45
    color: active ? Qt.rgba(accent.r, accent.g, accent.b, m.containsMouse ? 0.32 : 0.24)
                  : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.05))
    border.width: 1.5
    border.color: active ? accent : pal.a(pal.textDim, 0.28)
    scale: m.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Behavior on color { ColorAnimation { duration: 150 } }

    NeonGlyph {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 24; height: 24
        color: t.active ? "white" : t.accent
        lineWidth: 2
        path: t.glyph
        opacity: t.busy ? 0.5 : 1
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 42
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        text: t.label
        color: pal.text
        font.pixelSize: 12
        font.weight: Font.DemiBold
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 9
        elide: Text.ElideRight
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 58
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        text: t.busy ? "…" : t.sub
        color: t.active ? "#ffffff" : pal.textDim
        opacity: t.active ? 0.85 : 1
        font.pixelSize: 10
        elide: Text.ElideRight
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        enabled: t.available
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => mouse.button === Qt.RightButton ? t.rightClicked() : t.clicked()
    }
}
