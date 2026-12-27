import QtQuick
import org.kde.plasma.plasmoid
import "Themes.js" as Themes
import "Dil.js" as Dil

// Dock'un renkleri (v16: temalı). Her dosya kendi SynthColors'ını kurar; hepsi aynı ayarı
// (dockTheme) okuduğu için tema tek tıkla her yerde birden değişir.
// Renk adları synthwave'den kalma; sade temalarda vurgu/çizgi rolündeler.
QtObject {
    property string theme: ""          // boşsa ayardan okunur (önizleme ve test için elle verilebilir)
    readonly property string name: {
        if (theme !== "")
            return Themes.valid(theme) ? theme : "synthwave";
        try {
            var t = String(Plasmoid.configuration.dockTheme || "");
            return Themes.valid(t) ? t : "synthwave";
        } catch (e) {
            return "synthwave";
        }
    }
    readonly property var t: Themes.get(name)
    // v23: tema adı dile göre (Cam -> Glass)
    readonly property bool ing: {
        try {
            return Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0);
        } catch (e) {
            return Dil.ingMi(0);
        }
    }
    function dl(tr, en) { return ing ? en : tr; }
    readonly property string label: Themes.labelOf(name, ing)

    readonly property bool neon: t.neon
    readonly property bool motion: t.motion
    readonly property bool mascot: t.mascot
    readonly property bool retro: t.retro
    readonly property int weight: t.light ? Font.Light : Font.Normal

    readonly property color pink: t.pink
    readonly property color hotPink: t.hotPink
    readonly property color cyan: t.cyan
    readonly property color violet: t.violet
    readonly property color night: t.night
    readonly property color sunTop: t.sunTop
    readonly property color sunMid: t.sunMid
    readonly property color sunBottom: t.sunBottom
    readonly property color text: t.text
    readonly property color textDim: t.textDim
    readonly property color green: t.green
    readonly property color red: t.red
    readonly property color amber: t.amber
    readonly property color croc: t.croc
    readonly property color crocDark: t.crocDark
    readonly property color crocBelly: t.crocBelly
    readonly property color gold: t.gold

    readonly property color islandTop: t.islandTop
    readonly property color islandBottom: t.islandBottom
    readonly property real islandMul: t.islandMul
    readonly property real panelMul: t.panelMul
    readonly property color border: t.border
    readonly property real borderAlpha: t.borderAlpha
    readonly property color highlight: t.highlight
    readonly property real radius: t.radius
    readonly property color deep: t.deep
    readonly property color deepAlt: t.deepAlt
    readonly property color eq1: t.eq1
    readonly property color eq2: t.eq2
    readonly property color eq3: t.eq3

    // aynı rengin saydamlığı değişmiş hali
    function a(c, alpha) { return Qt.rgba(c.r, c.g, c.b, alpha); }
}
