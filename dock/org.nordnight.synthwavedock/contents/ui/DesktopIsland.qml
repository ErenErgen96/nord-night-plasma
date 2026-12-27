import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Masaüstünü göster: küçük bir neon ekran. Fare gelince içindeki pencere aşağı kayar,
// arkadan mini gün batımı görünür. Tıklayınca KWin'in "Masaüstünü Göster" kısayolu çalışır.
Island {
    id: desk

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    signal clicked()

    readonly property real h: height
    contentWidth: Math.round(h * 0.78)
    lit: mouse.containsMouse

    SynthColors { id: pal }

    Item {
        id: screen
        width: Math.round(desk.h * 0.6)
        height: Math.round(width * 0.72)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Math.round(desk.h * 0.04)
        scale: mouse.pressed ? 0.9 : (mouse.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

        // ekranın içi: mini gün batımı (duvar kağıdın)
        Rectangle {
            id: inside
            anchors.fill: parent
            anchors.margins: frame.border.width
            radius: Math.max(1, frame.radius - frame.border.width)
            clip: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: pal.neon ? "#2a0d4a" : pal.deep }
                GradientStop { position: 1.0; color: pal.neon ? "#5a1458" : pal.deepAlt }
            }
            Rectangle {   // güneş
                visible: pal.neon
                width: Math.round(inside.width * 0.42)
                height: width
                radius: width / 2
                x: Math.round((inside.width - width) / 2)
                y: Math.round(inside.height * 0.62 - height / 2)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: pal.sunTop }
                    GradientStop { position: 0.7; color: pal.sunBottom }
                }
            }
            Rectangle {   // zemin
                visible: pal.neon
                y: Math.round(inside.height * 0.62)
                width: inside.width
                height: inside.height - y
                color: "#1a0630"
                Rectangle { width: parent.width; height: Math.max(1, Math.round(desk.h * 0.025)); color: pal.cyan }
            }

            // önde duran pencere: üstüne gelince aşağı kayıp kaybolur
            Rectangle {
                id: win
                width: Math.round(inside.width * 0.7)
                height: Math.round(inside.height * 0.62)
                x: Math.round((inside.width - width) / 2)
                y: mouse.containsMouse ? inside.height + 2 : Math.round(inside.height * 0.16)
                Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
                radius: Math.max(1, Math.round(desk.h * 0.03))
                color: pal.neon ? "#24103f" : pal.deepAlt
                border.width: Math.max(1, Math.round(desk.h * 0.025))
                border.color: pal.neon ? pal.hotPink : pal.a(pal.text, 0.7)
                Rectangle {   // başlık çubuğu
                    width: parent.width
                    height: Math.max(2, Math.round(parent.height * 0.22))
                    radius: parent.radius
                    color: pal.neon ? pal.pink : pal.a(pal.text, 0.7)
                }
            }
        }

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: Math.round(desk.h * 0.07)
            color: "transparent"
            border.width: Math.max(1, Math.round(desk.h * 0.035))
            border.color: pal.neon ? (mouse.containsMouse ? pal.hotPink : pal.cyan) : (mouse.containsMouse ? pal.cyan : pal.text)
            Behavior on border.color { ColorAnimation { duration: 160 } }
        }

        Rectangle {   // ayak
            anchors.top: frame.bottom
            anchors.horizontalCenter: frame.horizontalCenter
            width: Math.round(frame.width * 0.34)
            height: Math.max(1, Math.round(desk.h * 0.035))
            radius: height / 2
            color: frame.border.color
        }
    }

    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        mainText: desk.dl("Masaüstünü göster", "Show Desktop")
        subText: desk.dl("Tıkla: pencereleri kenara çek, bir daha tıkla: geri getir.", "Click: move windows aside, click again: bring them back.")
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: desk.clicked()
        }
    }
}
