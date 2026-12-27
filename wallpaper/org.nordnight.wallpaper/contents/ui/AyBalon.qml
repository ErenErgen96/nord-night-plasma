import QtQuick
import "Lyrics.js" as L

// v7.1: ay şarkıya eşlik eder. Zamanlı sözü olan bir şarkıda, ay gökteyken, ara sıra (şarkı başına en çok
// bir kez) ayın yanında karikatür balonu belirir ve o anki sözü (tek satır) söyler; ay da hafifçe sallanır.
Item {
    id: ab
    property var lines: []
    property bool senkron: false
    property real ms: 0
    property bool calar: false
    property bool acik: true
    property string sarki: ""            // şarkı değişince yeni kura
    property real ayX: 0                 // ayın merkezi (piksel)
    property real ayY: 0
    property real ayR: 20                // ayın yarıçapı (piksel)
    property bool ayGorunur: false
    property real sans: 0.5              // her şarkıda balonun çıkma olasılığı

    readonly property real hh: height
    readonly property int ci: senkron ? L.indexAt(lines, ms) : -2
    property int hedef: -1               // bu şarkıda balonun çıkacağı satır
    property bool soyledi: false
    property string yazi: ""
    property real bob: 0                 // ayın sallanması (main.qml ayın y'sine ekler)
    readonly property bool hareketli: gor.running || cik.running || opacity > 0.001

    function planla() {
        hedef = -1;
        if (!senkron || !lines || lines.length < 6 || Math.random() > sans) return;
        var n = lines.length, aday = [];
        for (var i = Math.floor(n * 0.2); i < Math.floor(n * 0.85); i++) {
            var y = String(lines[i].text || "").trim();
            if (y.length >= 4 && y.length <= 46) aday.push(i);
        }
        if (aday.length > 0) hedef = aday[Math.floor(Math.random() * aday.length)];
    }
    onSarkiChanged: { soyledi = false; planla(); }
    onLinesChanged: if (!soyledi) planla()
    onCiChanged: {
        if (!acik || soyledi || hedef < 0 || ci !== hedef || !calar || !ayGorunur) return;
        var ln = lines[ci];
        var sonraki = ci + 1 < lines.length ? lines[ci + 1].t : ln.t + 5000;
        soyledi = true;
        goster(String(ln.text).trim(), Math.max(2600, Math.min(6000, sonraki - ln.t)));
    }
    // deneme ve vitrin: hemen söylesin (şarkı çalıyorsa o anki söz, yoksa bir mırıltı)
    function zorla() {
        var y = "";
        if (calar && senkron && ci >= 0 && ci < lines.length) y = String(lines[ci].text || "").trim();
        if (y === "" && calar && senkron) {
            for (var i = Math.max(0, ci + 1); i < lines.length && y === ""; i++) y = String(lines[i].text || "").trim();
        }
        goster(y !== "" ? y : "la la laa, gece ne güzel", 4500);
    }
    function goster(y, sure) {
        yazi = y;
        kal.interval = sure;
        cik.stop(); gor.restart(); kal.restart(); salla.restart();
    }
    opacity: 0
    visible: opacity > 0.001
    NumberAnimation { id: gor; target: ab; property: "opacity"; to: 1; duration: 600; easing.type: Easing.OutCubic }
    NumberAnimation { id: cik; target: ab; property: "opacity"; to: 0; duration: 900; easing.type: Easing.InOutQuad
                      onFinished: { salla.stop(); ab.bob = 0; } }
    Timer { id: kal; onTriggered: cik.restart() }
    SequentialAnimation {
        id: salla
        loops: Animation.Infinite
        NumberAnimation { target: ab; property: "bob"; to: -ab.ayR * 0.10; duration: 260; easing.type: Easing.OutQuad }
        NumberAnimation { target: ab; property: "bob"; to: 0; duration: 300; easing.type: Easing.InQuad }
        PauseAnimation { duration: 140 }
    }

    // balon: ayın ekranın ortasına bakan yanında, biraz yukarıda; ekranın içinde kalır
    readonly property int yan: ayX > width * 0.5 ? -1 : 1
    readonly property real px: hh * 0.019
    readonly property real bw: Math.min(hh * 0.62, metin.implicitWidth + px * 2.2)
    readonly property real bh: px * 2.6
    readonly property real bxHam: yan > 0 ? ayX + ayR * 1.7 : ayX - ayR * 1.7 - bw
    readonly property real bx: Math.max(hh * 0.02, Math.min(width - bw - hh * 0.02, bxHam))
    readonly property real by: Math.max(hh * 0.02, ayY - ayR * 2.3 - bh)
    // kuyruğun ucu: ayın kenarına yakın
    readonly property real kx: ayX + yan * ayR * 0.9
    readonly property real ky: ayY - ayR * 0.6

    Canvas {
        id: tuval
        anchors.fill: parent
        property real a: ab.bx
        property real b: ab.by
        property real w: ab.bw
        property real h: ab.bh
        property real tx: ab.kx
        property real ty: ab.ky
        onAChanged: requestPaint(); onBChanged: requestPaint(); onWChanged: requestPaint()
        onTxChanged: requestPaint(); onTyChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            if (!ab.visible && ab.opacity <= 0) return;
            var r = h / 2, x0 = a, y0 = b, x1 = a + w, y1 = b + h;
            // kuyruğun balona bağlandığı yer: alt kenarda, aya yakın tarafta
            var kb = Math.max(x0 + r, Math.min(x1 - r, ab.yan > 0 ? x0 + r * 1.2 : x1 - r * 1.2));
            var kg = r * 0.9;
            c.beginPath();
            c.moveTo(x0 + r, y0);
            c.lineTo(x1 - r, y0);
            c.arc(x1 - r, y0 + r, r, -Math.PI / 2, Math.PI / 2, false);
            c.lineTo(Math.max(kb + kg / 2, x0 + r), y1);
            c.quadraticCurveTo(kb + kg * 0.2, y1 + r * 0.4, tx, ty);
            c.quadraticCurveTo(kb - kg * 0.2, y1 + r * 0.3, Math.min(kb - kg / 2, x1 - r), y1);
            c.lineTo(x0 + r, y1);
            c.arc(x0 + r, y0 + r, r, Math.PI / 2, Math.PI * 1.5, false);
            c.closePath();
            c.fillStyle = Qt.rgba(46 / 255, 52 / 255, 64 / 255, 0.80);     // #2e3440
            c.fill();
            c.lineWidth = Math.max(1.2, ab.hh * 0.0012);
            c.strokeStyle = Qt.rgba(136 / 255, 192 / 255, 208 / 255, 0.70); // #88c0d0
            c.stroke();
        }
    }
    onVisibleChanged: tuval.requestPaint()
    Text {
        id: metin
        x: ab.bx + (ab.bw - width) / 2
        y: ab.by + (ab.bh - height) / 2
        width: Math.min(implicitWidth, ab.hh * 0.62 - ab.px * 2.2)
        elide: Text.ElideRight
        text: "♪ " + ab.yazi + " ♪"
        color: "#eceff4"
        font.pixelSize: ab.px
        font.italic: true
    }
}
