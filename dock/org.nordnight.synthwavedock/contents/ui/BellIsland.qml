import QtQuick
import QtQuick.Shapes
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Bildirim zili: neon zil, okunmamış sayısı için pembe rozet.
// Yeni bildirim gelince bir kez sallanır; boşta hiç animasyon yok.
Island {
    id: bell
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property int unread: 0
    property int total: 0
    property bool dnd: false
    signal clicked(Item item)

    readonly property real h: height
    contentWidth: Math.round(h * 0.62)
    lit: mouse.containsMouse

    SynthColors { id: pal }

    onUnreadChanged: if (unread > 0) ring.restart()

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        mainText: dl("Bildirimler", "Notifications")
        subText: bell.unread > 0 ? dl(bell.unread + " yeni bildirim", bell.unread + (bell.unread === 1 ? " new notification" : " new notifications"))
            : bell.total > 0 ? dl(bell.total + " bildirim, yeni yok", bell.total + (bell.total === 1 ? " notification, none new" : " notifications, none new"))
            : dl("Bildirim yok", "No notifications")
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bell.clicked(bell)
        }
    }

    Item {
        id: glyph
        width: Math.round(bell.h * 0.46)
        height: width
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Math.round(bell.h * 0.02)
        transformOrigin: Item.Top
        scale: mouse.pressed ? 0.88 : (mouse.containsMouse ? 1.1 : 1)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

        SequentialAnimation {
            id: ring
            NumberAnimation { target: glyph; property: "rotation"; to: 16; duration: 90 }
            NumberAnimation { target: glyph; property: "rotation"; to: -14; duration: 120 }
            NumberAnimation { target: glyph; property: "rotation"; to: 9; duration: 110 }
            NumberAnimation { target: glyph; property: "rotation"; to: -5; duration: 100 }
            NumberAnimation { target: glyph; property: "rotation"; to: 0; duration: 90 }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: Math.max(1.5, glyph.width / 11)
                strokeColor: bell.unread > 0 ? pal.hotPink : pal.cyan
                fillColor: bell.unread > 0 ? pal.a(pal.pink, 0.18) : "transparent"
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                scale: Qt.size(glyph.width / 24, glyph.height / 24)
                PathSvg { path: "M6 17 L6 11 C6 7.2 8.6 4.5 12 4.5 C15.4 4.5 18 7.2 18 11 L18 17 L20 19 L4 19 Z M12 2.5 L12 4.5 M10 21.5 C10.6 22.4 13.4 22.4 14 21.5" }
            }
            ShapePath {   // rahatsız etme: çapraz çizgi
                strokeWidth: bell.dnd ? Math.max(1.5, glyph.width / 11) : 0
                strokeColor: pal.red
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                scale: Qt.size(glyph.width / 24, glyph.height / 24)
                PathSvg { path: bell.dnd ? "M3 3 L21 21" : "" }
            }
        }
    }

    Rectangle {   // rozet
        visible: bell.unread > 0
        x: glyph.x + glyph.width - width * 0.45
        y: glyph.y - height * 0.35
        height: Math.round(bell.h * 0.3)
        width: Math.max(height, badgeText.implicitWidth + height * 0.5)
        radius: height / 2
        color: pal.pink
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.6)
        Text {
            id: badgeText
            anchors.centerIn: parent
            text: bell.unread > 99 ? "99+" : bell.unread
            color: pal.neon ? "white" : pal.night
            font.pixelSize: Math.round(parent.height * 0.66)
            font.bold: true
        }
    }
}
