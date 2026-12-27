import QtQuick

// Sesli Duvar'ın ses servisini okur (http://127.0.0.1:8899/audio).
// Müzik yokken yavaş sorar, servis yoksa 10 sn'de bir dener ve hiçbir şeyi bozmaz.
Item {
    id: feed

    property string url: "http://127.0.0.1:8899/audio"
    property bool fast: false          // müzik çalıyorsa hızlı oku
    property int bandCount: 7

    property bool online: false
    property real level: 0
    property real bass: 0
    property var bands: []             // bandCount kadar 0..1
    property real beat: 0
    property bool _haveBeat: false
    property double lastBeatAt: 0

    signal beatHit()
    signal sampled(real bass)          // her başarılı okumada (drop algılama için)

    property var _req: null
    property double _sentAt: 0

    function _zero() {
        level = 0;
        bass = 0;
        var z = [];
        for (var i = 0; i < bandCount; ++i)
            z.push(0);
        _setBands(z);
    }
    // performans v1: aynı değerler gelince bağlı çubuklar boşuna yeniden hesaplanmasın
    function _setBands(b) {
        var old = bands;
        if (old && old.length === b.length) {
            var same = true;
            for (var i = 0; i < b.length; ++i) {
                if (Math.abs(old[i] - b[i]) > 0.004) { same = false; break; }
            }
            if (same)
                return;
        }
        bands = b;
    }
    // adres boşalınca (widget dinlenmeye geçti) bekleyen isteği bırak, değerleri sıfırla
    onUrlChanged: {
        if (url === "") {
            if (_req) { _req.abort(); _req = null; }
            online = false;
            _zero();
        }
    }

    function _group(src) {
        // gelen bantları (18 tane olabilir) bandCount gruba indir
        var out = [];
        var n = src.length;
        for (var i = 0; i < bandCount; ++i) {
            var a = Math.floor(i * n / bandCount), b = Math.max(a + 1, Math.floor((i + 1) * n / bandCount));
            var m = 0;
            for (var j = a; j < b; ++j)
                m = Math.max(m, Number(src[j]) || 0);
            out.push(Math.min(1, m));
        }
        return out;
    }

    function _fromThree(b, m, h, lv) {
        // eski servis: sadece bas/orta/tiz varsa bantları onlardan üret
        var out = [];
        for (var i = 0; i < bandCount; ++i) {
            var t = i / Math.max(1, bandCount - 1);
            var v = t < 0.5 ? b * (1 - t * 2) + m * t * 2 : m * (2 - t * 2) + h * (t * 2 - 1);
            out.push(Math.min(1, v * 0.85 + lv * 0.25));
        }
        return out;
    }

    function fetch() {
        if (url === "")
            return;
        var now = Date.now();
        if (_req) {
            if (now - _sentAt < 2000)
                return;
            _req.abort();
            _req = null;
        }
        var x = new XMLHttpRequest();
        _req = x;
        _sentAt = now;
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE)
                return;
            if (feed._req === x)
                feed._req = null;
            if (x.status !== 200) {
                feed.online = false;
                feed._zero();
                return;
            }
            try {
                var d = JSON.parse(x.responseText);
                feed.online = true;
                feed.level = Number(d.level) || 0;
                feed.bass = Number(d.bass) || 0;
                feed.sampled(feed.bass);
                if (d.bands && d.bands.length)
                    feed._setBands(feed._group(d.bands));
                else
                    feed._setBands(feed._fromThree(feed.bass, Number(d.mid) || 0, Number(d.high) || 0, feed.level));
                var b = Number(d.beat);
                if (d.beat !== undefined && !isNaN(b) && (!feed._haveBeat || b !== feed.beat)) {
                    var first = !feed._haveBeat;
                    feed._haveBeat = true;
                    feed.beat = b;
                    if (!first) {
                        feed.lastBeatAt = Date.now();
                        feed.beatHit();
                    }
                }
            } catch (e) {
                feed.online = false;
                feed._zero();
            }
        };
        x.open("GET", url);
        x.send();
    }

    Timer {
        interval: !feed.online ? 10000 : (feed.fast ? 50 : 1500)
        running: feed.url !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: feed.fetch()
    }

    Component.onCompleted: _zero()
}
