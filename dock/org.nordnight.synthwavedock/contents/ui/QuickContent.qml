import QtQuick

// Ses ve Bluetooth için küçük açılır menü: başlık ve birkaç satır.
Island {
    id: qm
    property string title: ""
    property var entries: []          // [{ id, text, glyph }]
    property string retroFont: ""
    signal triggered(string id)
    signal closeRequested()

    width: 260
    height: 56 + entries.length * 40 + 10
    radius: 20
    borderWidth: 2
    pad: 0
    fillOpacity: 0.95

    SynthColors { id: pal }

    Text {
        x: 18; y: 16
        text: qm.title
        color: pal.cyan
        font.family: qm.retroFont
        font.weight: pal.weight
        font.pixelSize: 14
        font.letterSpacing: 2
    }
    Column {
        x: 8; y: 46
        width: qm.width - 16
        Repeater {
            model: qm.entries
            delegate: Item {
                width: parent.width
                height: 40
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: m.containsMouse ? pal.a(pal.cyan, 0.12) : "transparent"
                }
                NeonGlyph {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18
                    color: pal.hotPink
                    path: modelData.glyph || ""
                }
                Text {
                    x: 42
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.text
                    color: pal.text
                    font.pixelSize: 14
                }
                MouseArea {
                    id: m
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { qm.closeRequested(); qm.triggered(modelData.id); }
                }
            }
        }
    }
    Keys.onEscapePressed: qm.closeRequested()
}
