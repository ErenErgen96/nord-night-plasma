import QtQuick
import QtQuick.Shapes
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Ses, ağ ve Bluetooth: üç neon simge. Veriyi main.qml verir, bu dosya sadece çizer.
// v18: dişlinin soluna ekran görüntüsü düğmesi (sol tık tüm ekran, sağ tık alan, orta tık klasör).
Island {
    id: sys

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    // ses
    property bool volumeKnown: false
    property real volume: 0          // 0..1 (1 = %100)
    property bool muted: false
    property string soundDevice: ""
    // ağ: "wifi", "wired", "off", "none", "unknown"
    property string netKind: "unknown"
    property int netStrength: 0      // 0..4
    property bool netBusy: false
    property string netText: ""
    // bluetooth: -1 yok/bilinmiyor, 0 kapalı, 1 açık, 2 bağlı
    property int btState: -1
    property int btCount: 0
    property string btText: ""

    signal volumeToggle()
    signal volumeStep(int dir)
    signal volumeMenu(Item item)
    signal netMenu(Item item)
    signal btToggle()
    signal btMenu(Item item)
    // kontrol paneli
    property bool showNetCells: false   // Wi-Fi ve Bluetooth simgeleri dock'ta da dursun mu
    property bool showGear: true
    property bool gearOpen: false
    property bool gearAlert: false      // ağ bağlantısı yok: dişlinin köşesinde kırmızı nokta
    property int gearBadge: 0           // v21: bekleyen güncelleme sayısı (0: gizli)
    signal controlPanel(Item item)
    // ekran görüntüsü (v18)
    property bool showShot: true
    property string shotState: ""       // "", "busy", "ok", "fail"
    property string shotInfo: ""        // son dosyanın adı ya da hatanın nedeni
    signal shotFull()
    signal shotRegion()
    signal shotFolder()

    readonly property real h: height
    readonly property real cell: Math.round(h * 0.74)
    readonly property real glyph: Math.round(h * 0.5)
    readonly property real stroke: Math.max(1.5, h * 0.045)
    contentWidth: cell * (1 + (showNetCells ? 2 : 0) + (showShot ? 1 : 0) + (showGear ? 1 : 0))

    SynthColors { id: pal }
    readonly property color dim: pal.a(pal.textDim, 0.45)

    // ses düzeyi değişince kısa süre yüzde göster
    property bool showPct: false
    Timer { id: pctTimer; interval: 1200; onTriggered: sys.showPct = false }
    onVolumeChanged: if (volMouse.containsMouse) { showPct = true; pctTimer.restart(); }

    Row {
        anchors.fill: parent

        // ---------- ses ----------
        Item {
            id: volCell
            width: sys.cell; height: sys.h
            PlasmaCore.ToolTipArea {
                anchors.fill: parent
                mainText: !sys.volumeKnown ? sys.dl("Ses", "Volume") : (sys.muted ? sys.dl("Ses kapalı", "Muted") : sys.dl("Ses %" + Math.round(sys.volume * 100), "Volume " + Math.round(sys.volume * 100) + "%"))
                subText: (sys.soundDevice ? sys.soundDevice + "\n" : "") + sys.dl("Tıkla: sessize al · Tekerlek: ses · Sağ tık: ayarlar", "Click: mute · Scroll: volume · Right-click: settings")
                MouseArea {
                    id: volMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    property int acc: 0
                    onClicked: mouse => mouse.button === Qt.RightButton ? sys.volumeMenu(volCell) : sys.volumeToggle()
                    onWheel: wheel => {
                        acc += wheel.angleDelta.y;
                        while (acc >= 120) { acc -= 120; sys.volumeStep(1); }
                        while (acc <= -120) { acc += 120; sys.volumeStep(-1); }
                    }
                }
            }
            Item {
                width: sys.glyph; height: sys.glyph
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round((sys.h - height) / 2 - sys.h * 0.06)
                scale: volMouse.pressed ? 0.88 : (volMouse.containsMouse ? 1.12 : 1)
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                visible: !sys.showPct

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: sys.stroke
                        strokeColor: sys.muted || !sys.volumeKnown ? sys.dim : pal.cyan
                        fillColor: sys.muted || !sys.volumeKnown ? "transparent" : pal.a(pal.cyan, 0.25)
                        joinStyle: ShapePath.RoundJoin
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M3 9 H7 L12 4.5 V19.5 L7 15 H3 Z" }
                    }
                    ShapePath {   // dalgalar
                        strokeWidth: sys.stroke
                        strokeColor: pal.hotPink
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg {
                            path: (sys.muted || !sys.volumeKnown) ? ""
                                : (sys.volume > 0.01 ? "M15 9.5 Q17 12 15 14.5 " : "")
                                + (sys.volume > 0.34 ? "M17.5 7 Q21 12 17.5 17 " : "")
                                + (sys.volume > 0.67 ? "M20 4.5 Q25 12 20 19.5" : "")
                        }
                    }
                    ShapePath {   // sessiz: çarpı
                        strokeWidth: sys.stroke
                        strokeColor: sys.muted ? pal.red : "transparent"
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M15.5 9 L21.5 15 M21.5 9 L15.5 15" }
                    }
                }
            }
            Text {   // tekerlekle oynarken yüzde
                visible: sys.showPct
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.round(sys.h * 0.06)
                text: Math.round(sys.volume * 100)
                color: pal.text
                font.pixelSize: Math.round(sys.h * 0.3)
                font.weight: Font.DemiBold
            }
            Rectangle {   // seviye çubuğu
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(sys.h * 0.78)
                width: Math.round(sys.cell * 0.56)
                height: Math.max(2, Math.round(sys.h * 0.05))
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.12)
                visible: sys.volumeKnown
                Rectangle {
                    height: parent.height
                    radius: height / 2
                    width: Math.round(parent.width * Math.min(1, sys.volume))
                    color: sys.muted ? sys.dim : pal.pink
                    gradient: sys.muted ? null : grad
                    Gradient {
                        id: grad
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: pal.cyan }
                        GradientStop { position: 1; color: pal.hotPink }
                    }
                }
            }
        }

        // ---------- ağ ----------
        Item {
            id: netCell
            visible: sys.showNetCells
            width: sys.cell; height: sys.h
            PlasmaCore.ToolTipArea {
                anchors.fill: parent
                mainText: sys.netKind === "wired" ? sys.dl("Kablolu ağ", "Wired network")
                        : sys.netKind === "off" ? sys.dl("Wi-Fi kapalı", "Wi-Fi off")
                        : sys.netKind === "none" ? sys.dl("Bağlantı yok", "Not connected") : "Wi-Fi"
                subText: (sys.netText ? sys.netText + "\n" : "") + sys.dl("Tıkla: ağ menüsü", "Click: network menu")
                MouseArea {
                    id: netMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sys.netMenu(netCell)
                }
            }
            Item {
                width: sys.glyph; height: sys.glyph
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.round(sys.h * 0.02)
                scale: netMouse.pressed ? 0.88 : (netMouse.containsMouse ? 1.12 : 1)
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                opacity: sys.netBusy ? 0.6 : 1
                visible: sys.netKind !== "wired"

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {   // sönük arka yaylar
                        strokeWidth: sys.stroke
                        strokeColor: sys.dim
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M2 9 Q12 0 22 9 M5.5 12.5 Q12 6.5 18.5 12.5 M9 16 Q12 13.5 15 16" }
                    }
                    ShapePath {   // yanan yaylar
                        strokeWidth: sys.stroke
                        strokeColor: pal.cyan
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg {
                            path: sys.netKind !== "wifi" ? "" :
                                  (sys.netStrength >= 4 ? "M2 9 Q12 0 22 9 " : "")
                                + (sys.netStrength >= 3 ? "M5.5 12.5 Q12 6.5 18.5 12.5 " : "")
                                + (sys.netStrength >= 1 ? "M9 16 Q12 13.5 15 16" : "")
                        }
                    }
                    ShapePath {   // nokta
                        strokeWidth: 0
                        strokeColor: "transparent"
                        fillColor: sys.netKind === "wifi" ? pal.hotPink : sys.dim
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M10.2 19.5 A1.8 1.8 0 1 0 13.8 19.5 A1.8 1.8 0 1 0 10.2 19.5 Z" }
                    }
                    ShapePath {   // kapalı ya da bağlantı yok: eğik çizgi
                        strokeWidth: sys.stroke
                        strokeColor: sys.netKind === "off" || sys.netKind === "none" ? pal.red : "transparent"
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M4 3 L20 21" }
                    }
                }
            }
            Text {   // kablolu
                visible: sys.netKind === "wired"
                anchors.centerIn: parent
                text: "LAN"
                color: pal.cyan
                font.pixelSize: Math.round(sys.h * 0.24)
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }
        }

        // ---------- bluetooth ----------
        Item {
            id: btCell
            visible: sys.showNetCells
            width: sys.cell; height: sys.h
            PlasmaCore.ToolTipArea {
                anchors.fill: parent
                mainText: sys.btState < 0 ? sys.dl("Bluetooth yok", "No Bluetooth") : sys.btState === 0 ? sys.dl("Bluetooth kapalı", "Bluetooth off")
                        : sys.btState === 2 ? sys.dl("Bluetooth: " + sys.btCount + " cihaz bağlı", "Bluetooth: " + sys.btCount + (sys.btCount === 1 ? " device" : " devices") + " connected")
                        : sys.dl("Bluetooth açık", "Bluetooth on")
                subText: (sys.btText ? sys.btText + "\n" : "") + sys.dl("Tıkla: aç / kapat · Sağ tık: cihazlar ve ayarlar", "Click: on / off · Right-click: devices and settings")
                MouseArea {
                    id: btMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => (mouse.button === Qt.RightButton || sys.btState < 0) ? sys.btMenu(btCell) : sys.btToggle()
                }
            }
            Item {
                width: sys.glyph; height: sys.glyph
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.round(sys.h * 0.02)
                scale: btMouse.pressed ? 0.88 : (btMouse.containsMouse ? 1.12 : 1)
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

                Rectangle {   // bağlıyken hale
                    anchors.centerIn: parent
                    width: parent.width * 1.1; height: width
                    radius: width / 2
                    color: pal.pink
                    opacity: sys.btState === 2 ? 0.22 : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: sys.stroke
                        strokeColor: sys.btState === 2 ? pal.hotPink : sys.btState === 1 ? pal.cyan : sys.dim
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M6.5 7.5 L17 16.5 L12 21 V3 L17 7.5 L6.5 16.5" }
                    }
                }
                Rectangle {   // bağlı cihaz sayısı
                    visible: sys.btState === 2 && sys.btCount > 1
                    width: Math.round(sys.h * 0.2); height: width
                    radius: width / 2
                    x: parent.width - width * 0.6; y: -height * 0.2
                    color: pal.pink
                    Text {
                        anchors.centerIn: parent
                        text: sys.btCount
                        color: pal.neon ? "white" : pal.night
                        font.pixelSize: Math.round(parent.height * 0.72)
                        font.bold: true
                    }
                }
            }
        }

        // ---------- ekran görüntüsü (v18) ----------
        Item {
            id: shotCell
            visible: sys.showShot
            width: sys.cell; height: sys.h
            PlasmaCore.ToolTipArea {
                id: shotTip
                anchors.fill: parent
                mainText: sys.shotState === "fail" ? sys.dl("Ekran görüntüsü alınamadı", "Screenshot failed") : sys.dl("Ekran görüntüsü", "Screenshot")
                subText: (sys.shotState === "fail" && sys.shotInfo ? sys.shotInfo + "\n"
                          : sys.shotInfo ? sys.dl("Son: ", "Last: ") + sys.shotInfo + "\n" : "")
                         + sys.dl("Tıkla: tüm ekran (kaydeder, panoya kopyalar)\nSağ tık: klasörü aç · Orta tık: alan seç", "Click: full screen (saves, copies to clipboard)\nRight-click: open folder · Middle-click: select area")
                active: sys.shotState !== "busy"
                MouseArea {
                    id: shotMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onPressed: if (typeof shotTip.hideImmediately === "function") shotTip.hideImmediately()
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) sys.shotFolder();
                        else if (mouse.button === Qt.MiddleButton) sys.shotRegion();
                        else sys.shotFull();
                    }
                }
            }
            Item {
                id: shotGlyph
                width: sys.glyph; height: sys.glyph
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.round(sys.h * 0.02)
                property real pop: 1
                scale: pop * (shotMouse.pressed ? 0.88 : (shotMouse.containsMouse ? 1.12 : 1))
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                readonly property bool done: sys.shotState === "ok" || sys.shotState === "fail"

                Shape {   // köşeli çerçeve + mercek
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    opacity: shotGlyph.done ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    ShapePath {
                        strokeWidth: sys.stroke
                        strokeColor: pal.cyan
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M3.5 8 V3.5 H8 M16 3.5 H20.5 V8 M20.5 16 V20.5 H16 M8 20.5 H3.5 V16" }
                    }
                    ShapePath {
                        strokeWidth: sys.stroke
                        strokeColor: pal.hotPink
                        fillColor: pal.a(pal.hotPink, 0.25)
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M8.6 12 A3.4 3.4 0 1 0 15.4 12 A3.4 3.4 0 1 0 8.6 12 Z" }
                    }
                }
                Shape {   // alındı: onay işareti · olmadı: çarpı
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    opacity: shotGlyph.done ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    ShapePath {
                        strokeWidth: sys.stroke * 1.25
                        strokeColor: sys.shotState === "fail" ? pal.red : pal.green
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: sys.shotState === "fail" ? "M7 7 L17 17 M17 7 L7 17" : "M4.5 12.5 L9.8 17.5 L19.5 6.5" }
                    }
                }
                SequentialAnimation {
                    id: popAnim
                    NumberAnimation { target: shotGlyph; property: "pop"; to: 1.22; duration: 110; easing.type: Easing.OutQuad }
                    NumberAnimation { target: shotGlyph; property: "pop"; to: 1; duration: 260; easing.type: Easing.OutBack }
                }
                onDoneChanged: if (done) popAnim.restart()
            }
        }

        // ---------- kontrol paneli (dişli) ----------
        Item {
            id: gearCell
            visible: sys.showGear
            width: sys.cell; height: sys.h
            PlasmaCore.ToolTipArea {
                anchors.fill: parent
                mainText: sys.dl("Kontrol paneli", "Control panel")
                subText: (sys.gearAlert ? sys.dl("Ağ bağlantısı yok\n", "No network connection\n") : "") + (sys.gearBadge > 0 ? sys.dl(sys.gearBadge + " güncelleme bekliyor\n", sys.gearBadge + (sys.gearBadge === 1 ? " update" : " updates") + " pending\n") : "") + sys.dl("Wi-Fi, Bluetooth, pano, güncellemeler, parlaklık…", "Wi-Fi, Bluetooth, clipboard, updates, brightness…")
                active: !sys.gearOpen
                MouseArea {
                    id: gearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sys.controlPanel(gearCell)
                }
            }
            Item {
                width: sys.glyph; height: sys.glyph
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.round(sys.h * 0.02)
                scale: gearMouse.pressed ? 0.88 : (gearMouse.containsMouse ? 1.12 : 1)
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                rotation: sys.gearOpen ? 45 : 0
                Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: sys.stroke
                        strokeColor: sys.gearOpen ? pal.hotPink : pal.cyan
                        fillColor: sys.gearOpen ? pal.a(pal.hotPink, 0.25) : pal.a(pal.cyan, 0.12)
                        fillRule: ShapePath.OddEvenFill
                        joinStyle: ShapePath.RoundJoin
                        capStyle: ShapePath.RoundCap
                        scale: Qt.size(sys.glyph / 24, sys.glyph / 24)
                        PathSvg { path: "M19.37 12.68 L22.05 14.27 L20.71 17.49 L17.69 16.73 L16.73 17.69 L17.49 20.71 L14.27 22.05 L12.68 19.37 L11.32 19.37 L9.73 22.05 L6.51 20.71 L7.27 17.69 L6.31 16.73 L3.29 17.49 L1.95 14.27 L4.63 12.68 L4.63 11.32 L1.95 9.73 L3.29 6.51 L6.31 7.27 L7.27 6.31 L6.51 3.29 L9.73 1.95 L11.32 4.63 L12.68 4.63 L14.27 1.95 L17.49 3.29 L16.73 6.31 L17.69 7.27 L20.71 6.51 L22.05 9.73 L19.37 11.32 Z M12 8.8 A3.2 3.2 0 1 0 12 15.2 A3.2 3.2 0 1 0 12 8.8 Z" }
                    }
                }
            }
            Rectangle {   // ağ yokken kırmızı nokta
                visible: sys.gearAlert
                width: Math.round(sys.h * 0.16); height: width
                radius: width / 2
                x: sys.gearBadge > 0 ? Math.round(parent.width / 2 - sys.glyph * 0.32 - width) : Math.round(parent.width / 2 + sys.glyph * 0.32)
                y: Math.round(sys.h / 2 - sys.glyph * 0.62)
                color: pal.red
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.4)
            }
            Rectangle {   // v21: güncelleme sayısı
                id: updBadge
                visible: sys.gearBadge > 0
                readonly property string label: sys.gearBadge > 999 ? "999+" : String(sys.gearBadge)
                height: Math.max(12, Math.round(sys.h * 0.27))
                width: Math.max(height, badgeText.implicitWidth + Math.round(height * 0.55))
                radius: height / 2
                x: Math.min(parent.width - width + Math.round(width * 0.35), Math.round(parent.width / 2 + sys.glyph * 0.18))
                y: Math.round(sys.h / 2 - sys.glyph * 0.72)
                color: pal.amber
                border.width: Math.max(1, Math.round(sys.h * 0.025))
                border.color: pal.islandBottom
                scale: sys.gearBadge > 0 ? 1 : 0.4
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: updBadge.label
                    color: pal.night
                    font.pixelSize: Math.max(8, Math.round(updBadge.height * 0.66))
                    font.weight: Font.Bold
                }
            }
        }
    }
}
