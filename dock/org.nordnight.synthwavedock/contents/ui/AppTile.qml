import QtQuick
import org.kde.kirigami as Kirigami

// Menüdeki tek uygulama: simge ve iki satıra kadar ad. Seçiliyse neon çerçeve.
Item {
    id: tile
    property var app: null
    property int iconSize: 44
    property bool showName: true
    property int nameLines: 2
    property bool selected: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    SynthColors { id: pal }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 14
        color: tile.selected ? pal.a(pal.pink, 0.16) : (mouse.containsMouse ? pal.a(pal.cyan, 0.1) : "transparent")
        border.width: tile.selected || mouse.containsMouse ? 1.5 : 0
        border.color: tile.selected ? pal.hotPink : pal.a(pal.cyan, 0.6)
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    Kirigami.Icon {
        id: icon
        width: tile.iconSize; height: tile.iconSize
        anchors.horizontalCenter: parent.horizontalCenter
        y: 8 - (mouse.containsMouse ? 2 : 0)
        source: tile.app ? tile.app.icon : ""
        scale: mouse.pressed ? 0.9 : (mouse.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutBack } }
        Behavior on y { NumberAnimation { duration: 110 } }
    }
    Text {
        visible: tile.showName
        anchors.top: icon.bottom
        anchors.topMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 8
        text: tile.app ? tile.app.name : ""
        color: tile.selected ? "white" : pal.text
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        maximumLineCount: tile.nameLines
        elide: Text.ElideRight
        lineHeight: 0.9
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
    }
}
