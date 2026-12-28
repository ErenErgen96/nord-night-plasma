import QtQuick
import org.kde.plasma.plasma5support as P5Support
import "Lyrics.js" as L

// Çalan şarkıyı ve konumunu MPRIS'ten (D-Bus) okur. Spotify hesabına bağlanmaz.
// Saniyede bir küçük bir betik (../code/mpris.sh) çalıştırır; aradaki anlarda konumu saatle ilerletir,
// böylece satırlar akıcı kayar.
Item {
    id: be

    property string preferred: "spotify"
    property bool active: true
    // performans v1: masaüstü örtülüyken seyrek oku, satırları ilerletme; açılınca hemen tazele
    property bool slow: false
    // Nord Gece: konumu sahnenin kendi kare saati okur (basePos/baseAt), kendi saatine gerek yok
    property bool kendiSaati: true
    onSlowChanged: if (!slow && active) soon.restart()

    readonly property string script: {
        var u = Qt.resolvedUrl("../code/mpris.sh").toString();
        return decodeURIComponent(u.replace(/^file:\/\//, ""));
    }

    // seçili oynatıcı (Lyrics.pickPlayer'ın birleştirdiği kayıt)
    property var cur: null
    readonly property bool hasPlayer: cur !== null
    readonly property string title: cur ? cur.title : ""
    readonly property string artist: cur ? cur.artist : ""
    readonly property string firstArtist: cur ? cur.firstArtist : ""
    readonly property string album: cur ? cur.album : ""
    readonly property string artUrl: cur ? cur.artUrl : ""
    readonly property string identity: cur ? (cur.identity || cur.shortName) : ""
    readonly property real lengthMs: cur ? cur.lengthMs : 0
    readonly property bool playing: cur ? cur.status === "Playing" : false
    // şarkı değişince sözler yeniden aranır
    readonly property string trackKey: cur && cur.title ? L.cacheKey(cur.artist, cur.title, cur.lengthMs / 1000) : ""

    property real positionMs: 0
    property real basePos: 0
    property real baseAt: 0
    property real lastReported: -1
    property string lastPosName: ""
    property string lastTrackKey: ""

    property bool busy: false
    property real busySince: 0
    property int n: 0

    function poll() {
        if (busy && Date.now() - busySince < 5000)
            return;
        busy = true;
        busySince = Date.now();
        src.connectSource("sh " + L.shellQuote(script) + " #P" + (n = n % 20 + 1));
    }

    function handle(stdout) {
        busy = false;
        var now = Date.now();
        var picked = L.pickPlayer(L.parsePlayers(stdout), preferred);
        cur = picked;
        if (!picked) {
            positionMs = 0;
            lastReported = -1;
            return;
        }
        var key = trackKey;
        var p = picked.positionMs;
        if (p === null) {
            // konum bilgisi vermeyen oynatıcı: saate güven
            if (key !== lastTrackKey) { basePos = 0; baseAt = now; }
        } else {
            var predicted = basePos + (playing ? now - baseAt : 0);
            var sameSource = picked.positionName === lastPosName && key === lastTrackKey;
            var jump = Math.abs(p - predicted);
            if (!sameSource || !playing || jump > 400) {
                basePos = p; baseAt = now;                       // şarkı değişti, sarıldı ya da durdu
            } else if (p !== lastReported && p >= predicted - 250) {
                basePos = p; baseAt = now;                       // ufak düzeltme (geri sekmeyi önle)
            }
            // p === lastReported ve çalıyor: oynatıcı konumu güncellemiyor, saatle devam et
            lastReported = p;
        }
        lastPosName = picked.positionName;
        lastTrackKey = key;
        tick();
    }

    function tick() {
        var p = basePos + (playing ? Date.now() - baseAt : 0);
        if (lengthMs > 0)
            p = Math.min(p, lengthMs);
        positionMs = Math.max(0, p);
    }

    // ---------- kumanda ----------
    function call(name, method, args) {
        if (!L.safeName(name))
            return;
        src.connectSource("busctl --user --timeout=2 call -- " + name
                          + " /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player " + method
                          + (args ? " " + args : "") + " #C" + (n = n % 20 + 1));
        soon.restart();
    }
    function playPause() { if (cur) call(cur.controlName, "PlayPause"); }
    function next() { if (cur) call(cur.controlName, "Next"); }
    function previous() { if (cur) call(cur.controlName, "Previous"); }
    function seekTo(ms) {
        if (!cur)
            return;
        var target = Math.max(0, Math.round(ms));
        var offUs = Math.round((target - positionMs) * 1000);
        call(cur.positionName || cur.controlName, "Seek", "x " + offUs);
        basePos = target;            // hemen göster, sonraki okuma doğrular
        baseAt = Date.now();
        tick();
    }

    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source.indexOf(" #P") !== -1)
                be.handle(String(data.stdout || ""));
        }
    }

    Timer {
        id: pollTimer
        interval: be.slow ? 6000 : (be.playing ? 1000 : 2500)
        repeat: true
        running: be.active
        triggeredOnStart: true
        onTriggered: be.poll()
    }
    Timer {
        id: soon
        interval: 250
        onTriggered: be.poll()
    }
    // saniyede 10 kez, duvar saatine hizalı (diğer widget'larla aynı karede çizilsin)
    KareSaati {
        fps: 10
        running: be.active && be.playing && !be.slow && be.kendiSaati
        onTick: be.tick()
    }
}
