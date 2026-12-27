import QtQuick

// Basla zıplayan mini ekolayzer. Müzik durunca çubuklar incecik bir neon çizgiye iner
// ve hiçbir animasyon çalışmaz.
Item {
    id: eq

    property var levels: []
    property bool live: false
    property int count: 7

    readonly property real barW: Math.max(2, Math.round(width / (count * 1.75)))
    readonly property real gap: (width - barW * count) / Math.max(1, count - 1)

    SynthColors { id: pal }

    Repeater {
        model: eq.count
        Item {
            id: slot
            required property int index
            x: Math.round(index * (eq.barW + eq.gap))
            width: eq.barW
            height: eq.height
            readonly property real v: eq.live && eq.levels.length > index ? eq.levels[index] : 0

            Rectangle {
                id: bar
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Math.round((slot.height - height) / 2)   // ortadan iki yana açılır
                width: parent.width
                radius: width / 2
                height: Math.max(2, Math.round(slot.height * (0.12 + 0.88 * Math.pow(slot.v, 0.8))))
                gradient: Gradient {
                    GradientStop { position: 0.0; color: pal.eq1 }
                    GradientStop { position: 0.5; color: pal.eq2 }
                    GradientStop { position: 1.0; color: pal.eq3 }
                }
                opacity: eq.live ? (pal.neon ? 1 : 0.85) : 0.45
                Behavior on height {
                    enabled: eq.live
                    NumberAnimation { duration: 70; easing.type: Easing.OutQuad }
                }
            }
        }
    }
}
