import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid

// Nord Night lock screen, 2.0 / Nord Gece kilit ekranı: masaüstündeki duvar kağıdıyla başlar, kamera kesintisiz uçup kulübenin
// penceresinden içeri girer; içeride adam ateşi yakar, kedi kıvrılır, arada bir şeyler olur.
// Sahnenin kendisi Sahne.qml'de; burada yalnızca güvenlik var:
//  - Ekran kartı yoksa (Plasma kilit ekranı çökünce yazılımsal çizime geçer) ya da sahne yüklenemezse
//    tek bir hazır resim gösterilir. Şifre kutusu Plasma'nındır, ona hiç dokunulmaz.
//  - Ekran kapanınca çizim durur.
WallpaperItem {
    id: root
    readonly property var cfg: root.configuration
    function ay(ad, v) { var x = cfg ? cfg[ad] : undefined; return x === undefined || x === null || x === "" ? v : x; }
    readonly property bool yazilim: GraphicsInfo.api === GraphicsInfo.Software

    Rectangle { anchors.fill: parent; color: "#0b0a0c" }
    Image {   // yedek: hazır resim
        id: yedek
        anchors.fill: parent
        visible: root.yazilim || sahneY.status === Loader.Error || root.bozuk
        source: visible ? Qt.resolvedUrl("resim/yedek.jpg") : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true
    }
    property bool bozuk: false
    Loader {
        id: sahneY
        anchors.fill: parent
        active: !root.yazilim && !root.bozuk && root.GraphicsInfo.api !== GraphicsInfo.Unknown && root.width > 0
        source: "Sahne.qml"
        visible: status === Loader.Ready
        onLoaded: {
            var s = item;
            s.sabitSaat = Qt.binding(function () { var i = Number(root.ay("denemeSaat", 0)); return [-1, 12, 17.7, 23, 3][i] !== undefined ? [-1, 12, 17.7, 23, 3][i] : -1; });
            s.mevsimSecim = Qt.binding(function () { return Number(root.ay("mevsim", 0)); });
            // Konum boşsa kabaca: boylam saat diliminden, enlem 50 (ağ yok) / empty location: longitude from the time zone, latitude 50
            var la = parseFloat(root.ay("enlem", "")), lo = parseFloat(root.ay("boylam", ""));
            s.enlem = isNaN(la) ? 50 : Math.max(-89, Math.min(89, la)); s.boylam = isNaN(lo) ? -new Date(new Date().getFullYear(), 0, 1).getTimezoneOffset() / 4 : lo;
            s.acilis = Number(root.ay("acilis", 0));
            var ol = ["", "bardak", "sincap", "ayi", "tren", "firtina", "gitar", "corba", "oku", "kucak", "uyukla", "odun", "tv", "cay"][Number(root.ay("denemeOlay", 0))]; s.oneri = ol || "";
            s.basla();
        }
    }
    readonly property bool sorun: sahneY.item !== null && sahneY.item.hata === true
    onSorunChanged: if (sorun) Qt.callLater(function () { root.bozuk = true; })

    // Plasma'nın şifre kutusu açık mı: kilit ekranının kökünde uiVisible. Yalnızca okunur; bulunamazsa hep kapalı sayılır.
    property var arayuzKok: null
    function arayuzBul() {
        try {
            for (var p = root.parent, n = 0; p && n < 6; p = p.parent, n++) {
                if (p.uiVisible !== undefined) { arayuzKok = p; return; }
                for (var i = 0; i < p.children.length; i++) { if (p.children[i] && p.children[i].uiVisible !== undefined) { arayuzKok = p.children[i]; return; } }
            }
        } catch (e) {}
    }
    Timer { interval: 1500; repeat: true; running: root.arayuzKok === null && deneme < 8; property int deneme: 0; onTriggered: { deneme++; root.arayuzBul(); } }
    Binding { target: sahneY.item; property: "arayuz"; value: root.arayuzKok !== null && root.arayuzKok.uiVisible === true; when: sahneY.item !== null }
    // yanlış şifre: kedi dönüp ekrana bakar. Kilit ekranının kendi nesnesi yalnızca dinlenir.
    Connections {
        target: typeof authenticator !== "undefined" ? authenticator : null
        ignoreUnknownSignals: true
        function onFailed() { if (sahneY.item) sahneY.item.yanlis(); }
    }
    // ekran kapalıyken (ya da pencere görünmezken) çizme
    readonly property bool gorunur: Window.window === null || (Window.window.visible && Window.window.visibility !== Window.Hidden && Window.window.visibility !== Window.Minimized)
    Binding { target: sahneY.item; property: "duraklat"; value: !root.gorunur; when: sahneY.item !== null }
}
