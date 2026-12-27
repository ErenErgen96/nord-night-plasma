import QtQuick

// Kontrol panelindeki alt sayfalarda "geri" oku.
Rectangle {
    id: b
    SynthColors { id: pal }
    signal clicked()
    width: 32; height: 32; radius: 16
    color: m.containsMouse ? pal.a(pal.cyan, 0.18) : Qt.rgba(1, 1, 1, 0.06)
    border.width: 1.5
    border.color: pal.a(pal.cyan, 0.6)
    NeonGlyph {
        anchors.centerIn: parent
        width: 18; height: 18
        color: pal.cyan
        lineWidth: 2.2
        path: "M15 5 L8 12 L15 19"
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
