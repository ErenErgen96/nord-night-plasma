import QtQuick
import QtQuick.Effects

// v21: WideTile'ın kardeşi. Soldaki yuvarlak bir sayı, küçük bir resim ya da simge gösterir;
// kutunun tamamı alt sayfayı açar (aç/kapa anahtarı yok).
Rectangle {
    id: t
    SynthColors { id: pal }
    property string glyph: ""
    property string label: ""
    property string sub: ""
    property color subColor: pal.textDim
    property color accent: pal.cyan
    property string knobText: ""        // doluysa simge yerine bu yazılır (ör. 407)
    property string knobImage: ""       // doluysa küçük resim (pano: son kopyalanan görüntü)
    property bool lit: false            // yuvarlak dolu renkli dursun
    property bool busy: false
    property string retroFont: ""
    signal open()

    height: 64
    radius: 18
    color: m.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
    border.width: 1.5
    border.color: lit ? Qt.rgba(accent.r, accent.g, accent.b, 0.7) : pal.a(pal.textDim, 0.28)

    MouseArea {
        id: m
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
        color: t.lit ? Qt.rgba(t.accent.r, t.accent.g, t.accent.b, m.containsMouse ? 0.42 : 0.3)
                     : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07))
        border.width: 1.5
        border.color: t.lit ? t.accent : pal.a(pal.textDim, 0.45)
        scale: m.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }

        NeonGlyph {
            visible: t.knobText === "" && t.knobImage === ""
            anchors.centerIn: parent
            width: 20; height: 20
            color: t.lit ? "white" : t.accent
            lineWidth: 2
            path: t.glyph
        }
        Text {
            visible: t.knobText !== "" && t.knobImage === ""
            anchors.centerIn: parent
            text: t.knobText
            color: t.lit ? "white" : t.accent
            font.family: t.retroFont
            font.weight: Font.DemiBold
            font.pixelSize: t.knobText.length >= 4 ? 11 : t.knobText.length === 3 ? 13 : 16
        }
        // yuvarlak kırpılmış küçük resim
        Image {
            id: thumb
            visible: false
            anchors.fill: parent
            anchors.margins: 3
            source: t.knobImage !== "" ? "file://" + t.knobImage : ""
            sourceSize.width: 96
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
        Rectangle {
            id: thumbMask
            visible: false
            layer.enabled: true
            anchors.fill: thumb
            radius: width / 2
            color: "black"
        }
        MultiEffect {
            visible: t.knobImage !== "" && thumb.status === Image.Ready
            anchors.fill: thumb
            source: thumb
            maskEnabled: true
            maskSource: thumbMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        // sayarken dönen ince yay
        Rectangle {
            visible: t.busy
            anchors.fill: parent
            anchors.margins: -3
            radius: width / 2
            color: "transparent"
            border.width: 1.5
            border.color: pal.a(t.accent, 0.25)
            Rectangle {
                width: 6; height: 6; radius: 3
                color: t.accent
                x: parent.width / 2 - 3 + (parent.width / 2 - 1) * Math.cos(spinA.value)
                y: parent.height / 2 - 3 + (parent.height / 2 - 1) * Math.sin(spinA.value)
                QtObject { id: spinA; property real value: 0 }
                SequentialAnimation {
                    running: t.busy && t.visible
                    loops: Animation.Infinite
                    NumberAnimation { target: spinA; property: "value"; from: 0; to: Math.PI * 2; duration: 1100 }
                }
            }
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
            color: t.subColor
            font.pixelSize: 11
            elide: Text.ElideRight
            textFormat: Text.PlainText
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
