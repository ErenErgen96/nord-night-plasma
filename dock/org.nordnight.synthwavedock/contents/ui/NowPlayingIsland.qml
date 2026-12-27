import QtQuick
import QtQuick.Effects
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Şu an çalan: kapak, şarkı, sanatçı, geri/oynat/ileri ve mini ekolayzer.
Island {
    id: np

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property string title: ""
    property string artist: ""
    property string artUrl: ""
    property string playerName: ""
    property bool playing: false
    property bool showEqualizer: true
    property var levels: []

    signal previous()
    signal playPause()
    signal next()
    signal raise()

    lit: playing
    readonly property real h: height
    readonly property real coverS: Math.round(h * 0.72)
    readonly property real textW: Math.round(h * 3.3)
    readonly property real btnS: Math.round(h * 0.5)
    readonly property real eqW: showEqualizer ? Math.round(h * 0.62) : 0
    readonly property real sp: Math.round(h * 0.16)

    contentWidth: coverS + sp + textW + sp + btnS * 0.8 * 2 + btnS + sp * 0.5 + (showEqualizer ? sp + eqW : 0)

    SynthColors { id: pal }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: np.sp

        // kapak
        PlasmaCore.ToolTipArea {
            width: np.coverS; height: np.coverS
            anchors.verticalCenter: parent.verticalCenter
            mainText: np.title
            subText: np.artist + (np.playerName ? "\n" + np.playerName + dl(" · tıkla: pencereyi aç", " · click: open window") : "")

            Rectangle {
                id: coverMask
                anchors.fill: parent
                radius: Math.round(width * 0.22)
                visible: false
                layer.enabled: true
            }
            Rectangle {
                id: coverFallback
                anchors.fill: parent
                radius: coverMask.radius
                visible: cover.status !== Image.Ready
                gradient: Gradient {
                    GradientStop { position: 0; color: pal.violet }
                    GradientStop { position: 1; color: pal.pink }
                }
                Text {
                    anchors.centerIn: parent
                    text: "♪"
                    color: "white"
                    font.pixelSize: parent.height * 0.55
                }
            }
            Image {
                id: cover
                anchors.fill: parent
                source: np.artUrl
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                cache: true
                // Plasma yeni açılınca kapak adresi bazen geç ya da yarım gelir: hata olursa bir kez daha dene
                property int tries: 0
                property string lastUrl: ""
                onSourceChanged: { var u = String(source); if (u !== "" && u !== lastUrl) { lastUrl = u; tries = 0; } }
                onStatusChanged: if (status === Image.Error && tries < 2 && np.artUrl !== "") retryTimer.restart()
                Timer {
                    id: retryTimer
                    interval: 3000
                    onTriggered: { cover.tries++; cover.source = ""; cover.source = Qt.binding(() => np.artUrl); }
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: cover
                maskEnabled: true
                maskSource: coverMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                visible: cover.status === Image.Ready
            }
            Rectangle {
                anchors.fill: parent
                radius: coverMask.radius
                color: "transparent"
                border.width: 1
                border.color: pal.a(pal.hotPink, 0.7)
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: np.raise()
            }
        }

        Column {
            width: np.textW
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(np.h * 0.02)
            Text {
                width: parent.width
                text: np.title || dl("Sessizlik", "Silence")
                color: pal.text
                font.pixelSize: Math.round(np.h * 0.3)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: np.artist || (np.playing ? "" : dl("duraklatıldı", "paused"))
                color: pal.hotPink
                opacity: 0.85
                font.pixelSize: Math.round(np.h * 0.23)
                elide: Text.ElideRight
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: np.sp * 0.25
            MediaButton {
                width: np.btnS * 0.8; height: np.btnS
                anchors.verticalCenter: parent.verticalCenter
                kind: "prev"
                onClicked: np.previous()
            }
            MediaButton {
                width: np.btnS; height: np.btnS
                anchors.verticalCenter: parent.verticalCenter
                kind: np.playing ? "pause" : "play"
                big: true
                onClicked: np.playPause()
            }
            MediaButton {
                width: np.btnS * 0.8; height: np.btnS
                anchors.verticalCenter: parent.verticalCenter
                kind: "next"
                onClicked: np.next()
            }
        }

        Equalizer {
            visible: np.showEqualizer
            width: np.eqW
            height: Math.round(np.h * 0.5)
            anchors.verticalCenter: parent.verticalCenter
            live: np.playing
            levels: np.levels
        }
    }
}
