import QtQuick

// Mor kenarlı yuvarlak düğme ("Ağ ayarları" gibi).
Rectangle {
    id: b
    SynthColors { id: pal }
    property string text: ""
    signal clicked()
    width: label.implicitWidth + 32
    height: 34
    radius: 17
    opacity: enabled ? 1 : 0.45
    color: m.containsMouse ? pal.a(pal.violet, 0.3) : pal.a(pal.violet, 0.15)
    border.width: 1.5
    border.color: pal.violet
    Text {
        id: label
        anchors.centerIn: parent
        text: b.text
        color: pal.text
        font.pixelSize: 13
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        enabled: b.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
