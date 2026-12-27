import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "KrokoMoves.js" as Moves
import "Dil.js" as Dil

// Kroko'nun sahnesi: retro gün batımı, neon ufuk çizgisi ve ızgara zemin.
Island {
    id: stage

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property bool dancing: false
    property int beatNo: 0
    property real bass: 0
    property int beatMs: 480
    property bool frozen: false

    signal launcherRequested(Item item)
    signal slam()

    // ---------- drop hareketleri: torba usulü ----------
    // 6 hareket karıştırılıp tek tek çekilir, torba bitince yeniden karıştırılır.
    // Hafif drop moonwalk/zincire, sert drop gözlük/kuyruğa meyleder. ~20 drop'ta bir kombo.
    property var _bagState: ({ bag: [], last: "" })
    property int _drops: 0
    property int _sinceCombo: 0

    function drop(strength) {
        if (!pal.mascot) return;     // sade temalarda Kroko yok
        _drops++;
        _sinceCombo++;
        if (_drops > 2 && _sinceCombo > 5 && Math.random() < 0.05) {
            _sinceCombo = 0;
            combo();
        } else {
            kroko.playMove(Moves.draw(_bagState, strength));
        }
    }
    function combo() {
        comboBadge.show();
        kroko.playCombo();
    }

    readonly property real h: height
    contentWidth: Math.round(h * (pal.mascot ? 1.7 : 0.78))
    lit: pal.mascot && (dancing || kroko.moving)

    SynthColors { id: pal }

    readonly property real horizon: Math.round(h - radius)
    readonly property real bw: borderWidth

    // güneş
    Item {
        id: sun
        visible: pal.mascot
        width: Math.round(stage.h * 0.62)
        height: width
        x: Math.round((parent.width - width) / 2 - stage.h * 0.18)
        y: Math.round(stage.horizon - height * 0.78)
        scale: stage.dancing ? 1 + Math.min(0.12, stage.bass * 0.12) : 1
        Behavior on scale { enabled: stage.dancing; NumberAnimation { duration: 80 } }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: pal.sunTop }
                GradientStop { position: 0.5; color: pal.sunMid }
                GradientStop { position: 0.85; color: pal.sunBottom }
            }
            opacity: stage.dancing ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: 400 } }
        }
        Repeater {   // gün batımı şeritleri
            model: 3
            Rectangle {
                required property int index
                x: 0
                width: sun.width
                y: Math.round(sun.height * (0.5 + index * 0.11))
                height: Math.max(1, Math.round(sun.height * (0.025 + index * 0.02)))
                color: Qt.rgba(0.13, 0.05, 0.26, 1)
            }
        }
    }

    // zemin
    Rectangle {
        visible: pal.mascot
        x: -stage.pad + stage.bw
        y: stage.horizon
        width: stage.width - 2 * stage.bw
        height: stage.height - stage.horizon - stage.bw
        bottomLeftRadius: Math.max(0, stage.radius - stage.bw)
        bottomRightRadius: Math.max(0, stage.radius - stage.bw)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.20, 0.04, 0.30, 0.95) }
            GradientStop { position: 1.0; color: Qt.rgba(0.06, 0.02, 0.13, 0.95) }
        }
        Rectangle {   // ufuk
            width: parent.width; height: 1
            color: pal.hotPink
            opacity: stage.dancing ? 1 : 0.6
        }
        Repeater {   // ızgara yatay çizgiler
            model: 2
            Rectangle {
                required property int index
                width: parent.width
                y: Math.round(parent.height * (index === 0 ? 0.36 : 0.72))
                height: 1
                color: pal.violet
                opacity: 0.45
            }
        }
        Repeater {   // ızgara dikey (perspektif) çizgiler
            model: 7
            Rectangle {
                required property int index
                readonly property real t: (index - 3) / 3
                x: parent.width / 2 + t * parent.width * 0.16
                y: 0
                width: 1
                height: parent.height * 1.4
                color: pal.violet
                opacity: 0.4
                transformOrigin: Item.Top
                rotation: -t * 52
            }
        }
        clip: true
    }

    Kroko {
        id: kroko
        objectName: "kroko"
        visible: pal.mascot
        height: Math.round(stage.h * 0.98)
        width: height
        x: Math.round((parent.width - width) / 2 + stage.h * 0.06)
        y: Math.round(stage.h * 0.02)
        dancing: stage.dancing
        beatNo: stage.beatNo
        bass: stage.bass
        beatMs: stage.beatMs
        frozen: stage.frozen
        peek: tipMouse.containsMouse
        onSlam: stage.slam()
        onMoveStarted: name => stage.line = Moves.moveName(name, stage.ing) + "!"
    }

    // nadir kombo: Kroko'nun üstünde bir an "KOMBO!" yazısı
    Text {
        id: comboBadge
        visible: pal.mascot
        function show() { badgeAnim.restart(); }
        anchors.horizontalCenter: kroko.horizontalCenter
        y: Math.round(stage.h * 0.04)
        text: dl("KOMBO!", "COMBO!")
        font.pixelSize: Math.max(8, Math.round(stage.h * 0.2))
        font.bold: true
        font.letterSpacing: 1
        color: pal.sunTop
        style: Text.Outline
        styleColor: pal.pink
        opacity: 0
        scale: 0.6
        SequentialAnimation {
            id: badgeAnim
            ParallelAnimation {
                NumberAnimation { target: comboBadge; property: "opacity"; to: 1; duration: 140 }
                NumberAnimation { target: comboBadge; property: "scale"; from: 0.5; to: 1.15; duration: 260; easing.type: Easing.OutBack }
            }
            PauseAnimation { duration: 700 }
            NumberAnimation { target: comboBadge; property: "opacity"; to: 0; duration: 400 }
        }
    }

    readonly property var danceLines: ing ? [
        "This song is so me!",
        "The shades aren't for the sun, they're for the charisma.",
        "The eighties never ended, they just stayed with us.",
        "More bass, please!",
        "I used to dance like this in Miami.",
        "Middle-click and I'll do a spin.",
        "When the drop hits, I'll pull a trick. Watch!",
        "Double-click and I'll bust a move."
    ] : [
        "Bu şarkı tam benlik!",
        "Gözlüğü güneş için değil, karizma için takıyorum.",
        "Seksenler hiç bitmedi, sadece bize kaldı.",
        "Biraz daha bas lütfen!",
        "Miami'de de böyle dans ederdim.",
        "Orta tıkla, bir piruet atayım.",
        "Drop gelince bir numara yapacağım, izle.",
        "Çift tıkla, bir hareket çekeyim."
    ]
    readonly property var sleepLines: ing ? [
        "No music, Kroko is asleep. Play a song to get Kroko dancing.",
        "Zzz… dreaming of Miami.",
        "Shades on my forehead, sleep in my eyes.",
        "Modern Talking is all it takes to wake me up."
    ] : [
        "Müzik yok, Kroko uyuyor. Bir şarkı aç, kalkıp dans etsin.",
        "Zzz… rüyamda Miami'deyim.",
        "Gözlüğüm alnımda, uykum gözümde.",
        "Beni uyandırmak için Modern Talking yeter."
    ]
    property string line: sleepLines[0]

    // sade temalar: Kroko yerine sakin bir "uygulamalar" simgesi (2x2 yuvarlak kare)
    Item {
        id: grid
        visible: !pal.mascot
        readonly property real cell: Math.round(stage.h * 0.15)
        readonly property real gap: Math.round(stage.h * 0.07)
        width: cell * 2 + gap
        height: width
        anchors.centerIn: parent
        scale: tipMouse.pressed ? 0.92 : 1
        Repeater {
            model: 4
            Rectangle {
                required property int index
                x: (index % 2) * (grid.cell + grid.gap)
                y: Math.floor(index / 2) * (grid.cell + grid.gap)
                width: grid.cell; height: grid.cell
                radius: Math.round(grid.cell * 0.32)
                color: "transparent"
                border.width: Math.max(1, Math.round(stage.h * 0.03))
                border.color: tipMouse.containsMouse ? pal.cyan : pal.text
                opacity: index === 3 && !tipMouse.containsMouse ? 0.55 : 0.92
            }
        }
    }

    PlasmaCore.ToolTipArea {
        id: tip
        anchors.fill: parent
        mainText: pal.mascot ? dl("Kroko · tıkla: uygulamalar · çift tık: dans hareketi", "Kroko · click: apps · double-click: dance move") : dl("Uygulamalar", "Apps")
        subText: pal.mascot ? stage.line : ""
        MouseArea {
            id: tipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                var list = stage.dancing ? stage.danceLines : stage.sleepLines;
                stage.line = list[Math.floor(Math.random() * list.length)];
            }
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            // Tek tık menüyü açar, çift tık bir drop hareketi yapar (deneme için).
            // Shift + çift tık: kombo. Tek tık, çift tık olmadığı anlaşılınca (~0.25 sn) işler.
            onClicked: mouse => {
                if (!pal.mascot) {   // sade tema: tek tık, beklemeden menü
                    if (mouse.button === Qt.LeftButton) stage.launcherRequested(stage);
                    return;
                }
                if (mouse.button === Qt.MiddleButton) {
                    kroko.spin();
                } else if (clickTimer.running) {
                    clickTimer.stop();
                    if (mouse.modifiers & Qt.ShiftModifier)
                        stage.combo();
                    else
                        kroko.playMove(Moves.draw(stage._bagState, -1));
                } else {
                    kroko.hop();
                    clickTimer.restart();
                }
            }
            Timer {
                id: clickTimer
                interval: 250
                onTriggered: stage.launcherRequested(stage)
            }
        }
    }
}
