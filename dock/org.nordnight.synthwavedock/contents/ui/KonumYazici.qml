import QtQuick
import QtQuick.Window

// v17: dock'un adacıklarının ekrandaki yerini küçük bir dosyaya yazar:
//   ~/.cache/synthwave-dock/konum.json
// Nord Gece duvar kağıdı bunu okur; sincap adacıkların üst kenarında gezer.
// Yalnızca düzen gerçekten değişince yazar (şarkı adacığı gelip gidince, simge eklenince, tema ya da
// ekran değişince). Bir şey değişmediyse hiçbir komut çalışmaz. Duvar kağıdı dosyanın eskiyip
// eskimediğini anlasın diye 5 dakikada bir yalnızca dosyanın tarihini yeniler (touch).
// Koordinatlar Plasma'nın mantıksal pikselleri (ölçekli), ekranın sol üstü değil masaüstünün sol üstü
// başlangıçtır; ekranın kendi yeri de dosyada yazar.
Item {
    id: ky
    visible: false
    width: 0; height: 0

    property Item dock: null                  // adacıkları dizen Row (Dock.qml)
    property rect ekran: Qt.rect(0, 0, 0, 0)  // panelin durduğu ekran (Plasma'nın verdiği)
    property string tema: ""
    property var calistir: null               // function(komut)

    readonly property string klasor: "\"$HOME/.cache/synthwave-dock\""
    readonly property string dosya: "\"$HOME/.cache/synthwave-dock/konum.json\""
    property string son: ""                   // en son yazılan içerik (zaman damgası hariç)

    function yuvarla(v) { return Math.round(v * 10) / 10; }

    function icerik() {
        if (!dock || !dock.visible || dock.width <= 0 || !dock.Window.window)
            return "";
        var parca = [];
        var kids = dock.children;
        for (var i = 0; i < kids.length; ++i) {
            var it = kids[i];
            if (!it || !it.visible || it.width <= 0 || it.height <= 0 || !it.objectName)
                continue;
            var g = it.mapToGlobal(0, 0);
            parca.push({
                ad: it.objectName,
                x: yuvarla(g.x), y: yuvarla(g.y),
                w: yuvarla(it.width), h: yuvarla(it.height),
                r: yuvarla(it.radius !== undefined ? it.radius : it.height * 0.3)
            });
        }
        if (parca.length === 0)
            return "";
        var e = ky.ekran;
        var win = dock.Window.window;
        return JSON.stringify({
            surum: 17,
            ekran: { x: yuvarla(e.x), y: yuvarla(e.y), w: yuvarla(e.width), h: yuvarla(e.height) },
            dpr: win && win.screen ? win.screen.devicePixelRatio : 1,
            tema: ky.tema,
            parcalar: parca
        });
    }

    function yaz() {
        if (!ky.calistir)
            return;
        var j = icerik();
        if (j === "" || j === ky.son)
            return;
        ky.son = j;
        // JSON'da tek tırnak olmaz (yalnızca sayı ve sabit adlar); printf %s olduğu gibi yazar
        var tam = j.slice(0, -1) + ",\"zaman\":" + Date.now() + "}";
        ky.calistir("mkdir -p " + ky.klasor + " && printf '%s' '" + tam + "' > " + ky.dosya + ".tmp && mv -f "
                    + ky.dosya + ".tmp " + ky.dosya);
    }

    // değişiklikler art arda gelir (adacık belirir, panel genişler, ortalanır): yatışınca bir kez yaz
    Timer { id: yatis; interval: 450; onTriggered: ky.yaz() }
    function dokun() { yatis.restart(); }

    Connections {
        target: ky.dock
        function onWidthChanged() { ky.dokun(); }
        function onHeightChanged() { ky.dokun(); }
        function onXChanged() { ky.dokun(); }
        function onYChanged() { ky.dokun(); }
        function onVisibleChanged() { ky.dokun(); }
    }
    Connections {
        target: ky.dock ? ky.dock.Window.window : null
        function onXChanged() { ky.dokun(); }
        function onYChanged() { ky.dokun(); }
        function onWidthChanged() { ky.dokun(); }
        function onHeightChanged() { ky.dokun(); }
        function onScreenChanged() { ky.dokun(); }
    }
    onEkranChanged: dokun()
    onTemaChanged: dokun()
    onDockChanged: dokun()

    // Panel kendi içinde kayınca (yüzen panel, başka bir öğe büyüyünce) haber gelmeyebilir.
    // Bu kontrol komut çalıştırmaz; yalnızca içerik değiştiyse yazar.
    Timer { interval: 4000; running: true; repeat: true; onTriggered: ky.yaz() }
    // canlılık işareti: dosyanın tarihi yenilenir, içerik değişmez
    Timer {
        interval: 5 * 60 * 1000; running: true; repeat: true
        onTriggered: if (ky.son !== "" && ky.calistir) ky.calistir("touch " + ky.dosya)
    }
    Component.onCompleted: dokun()
}
