import QtQuick

// Küçük neon aç/kapa anahtarı.
Rectangle {
    id: sw
    SynthColors { id: pal }
    property bool checked: false
    signal toggled()
    width: 52; height: 28; radius: 14
    opacity: enabled ? 1 : 0.45
    color: checked ? pal.a(pal.cyan, 0.25) : Qt.rgba(1, 1, 1, 0.08)
    border.width: 1.5
    border.color: checked ? pal.cyan : pal.a(pal.textDim, 0.5)
    Rectangle {
        width: 20; height: 20; radius: 10
        y: 4
        x: sw.checked ? sw.width - width - 4 : 4
        color: sw.checked ? pal.cyan : pal.textDim
        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: sw.enabled
        onClicked: sw.toggled()
    }
}
