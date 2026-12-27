import QtQuick
import QtQuick.LocalStorage
import "Lyrics.js" as L

// Sözleri LRCLIB'den (lrclib.net, ücretsiz ve açık söz veritabanı) bulur ve diskte saklar.
// Aynı şarkı ikinci kez sorgulanmaz; bulunamayanlar 12 saat sonra yeniden denenir.
Item {
    id: store

    property string apiBase: "https://lrclib.net"
    readonly property string agent: "NordGece v3 (KDE Plasma wallpaper)"

    // idle | searching | synced | plain | instrumental | notfound | error
    property string phase: "idle"
    property var lines: []
    readonly property bool synced: phase === "synced"
    property string key: ""
    property string errorText: ""

    property int req: 0
    property var memo: ({})
    property var pending: null       // son istenen şarkı (yeniden deneme için)
    property var db: null

    // v4: gösterilen kaydın bilgisi, elle seçim ve şarkıya özel zamanlama
    property real recDuration: 0        // LRCLIB kaydının süresi (sn), bilinmiyorsa 0
    property string recLabel: ""
    property bool picked: false
    property int recId: 0
    property int songOffset: 0          // bu şarkıya özel zamanlama (ms), diskte saklanır
    property var candidates: []
    property string candPhase: "idle"   // idle | loading | ready | error
    property int candReq: 0

    function openDb() {
        if (db)
            return db;
        try {
            db = LocalStorage.openDatabaseSync("SenkronSozlerCache", "", "Senkron Sözler önbelleği", 20000000);
            db.transaction(function (tx) {
                tx.executeSql("CREATE TABLE IF NOT EXISTS lyrics(key TEXT PRIMARY KEY, data TEXT, ts INTEGER)");
                tx.executeSql("CREATE TABLE IF NOT EXISTS offsets(key TEXT PRIMARY KEY, ms INTEGER, ts INTEGER)");
            });
        } catch (e) {
            console.warn("Senkron Sözler: önbellek açılamadı:", e);
            db = null;
        }
        return db;
    }
    function cacheGet(k) {
        if (memo[k] !== undefined)
            return memo[k];
        var d = openDb(), res = null;
        if (!d)
            return null;
        try {
            d.readTransaction(function (tx) {
                var r = tx.executeSql("SELECT data, ts FROM lyrics WHERE key = ?", [k]);
                if (r.rows.length > 0) {
                    res = JSON.parse(r.rows.item(0).data);
                    res.ts = r.rows.item(0).ts;
                    if (!res.notFound && !(res.v >= 4))
                        res = null;          // v4 öncesi kayıt: süresi bilinmiyor, bir kez yeniden ara
                }
            });
        } catch (e) {
            res = null;
        }
        return res;
    }
    function cachePut(k, obj) {
        obj.ts = Date.now();
        // performans v1: bellekteki kopya sınırsız büyümesin (disktekiler zaten duruyor)
        if (Object.keys(memo).length > 40)
            memo = ({});
        memo[k] = obj;
        var d = openDb();
        if (!d)
            return;
        try {
            d.transaction(function (tx) {
                tx.executeSql("INSERT OR REPLACE INTO lyrics(key, data, ts) VALUES(?, ?, ?)", [k, JSON.stringify(obj), Date.now()]);
                // çok büyümesin: en eski kayıtları sil
                tx.executeSql("DELETE FROM lyrics WHERE key NOT IN (SELECT key FROM lyrics ORDER BY ts DESC LIMIT 3000)");
            });
        } catch (e) {
            console.warn("Senkron Sözler: önbelleğe yazılamadı:", e);
        }
    }

    function loadOffset(k) {
        var d = openDb(), ms = 0;
        if (!d)
            return 0;
        try {
            d.readTransaction(function (tx) {
                var r = tx.executeSql("SELECT ms FROM offsets WHERE key = ?", [k]);
                if (r.rows.length > 0)
                    ms = r.rows.item(0).ms;
            });
        } catch (e) {
            ms = 0;
        }
        return ms || 0;
    }
    function setSongOffset(ms) {
        if (key === "")
            return;
        ms = Math.max(-30000, Math.min(30000, Math.round(ms)));
        songOffset = ms;
        var d = openDb(), k = key;
        if (!d)
            return;
        try {
            d.transaction(function (tx) {
                if (ms === 0)
                    tx.executeSql("DELETE FROM offsets WHERE key = ?", [k]);
                else
                    tx.executeSql("INSERT OR REPLACE INTO offsets(key, ms, ts) VALUES(?, ?, ?)", [k, ms, Date.now()]);
            });
        } catch (e) {
            console.warn("Senkron Sözler: zamanlama kaydedilemedi:", e);
        }
    }

    // LRCLIB kaydından önbellek nesnesi
    function fromRecord(r, byHand) {
        return {
            v: 4,
            synced: r.syncedLyrics || "",
            plain: r.plainLyrics || "",
            instrumental: !!r.instrumental && !r.syncedLyrics && !r.plainLyrics,
            id: r.id || 0,
            duration: Number(r.duration) || 0,
            label: (r.trackName || "") + (r.artistName ? " — " + r.artistName : "") + (r.albumName ? " · " + r.albumName : ""),
            picked: !!byHand
        };
    }

    function show(obj) {
        recDuration = obj.duration || 0;
        recLabel = obj.label || "";
        picked = !!obj.picked;
        recId = obj.id || 0;
        if (obj.instrumental) {
            lines = [];
            phase = "instrumental";
        } else if (obj.synced) {
            lines = L.parseLrc(obj.synced);
            phase = lines.length ? "synced" : "notfound";
        } else if (obj.plain) {
            lines = L.parsePlain(obj.plain);
            phase = lines.length ? "plain" : "notfound";
        } else {
            lines = [];
            phase = "notfound";
        }
    }

    function clear() {
        req++;
        candReq++;
        key = "";
        songOffset = 0;
        candidates = [];
        candPhase = "idle";
        recDuration = 0; recLabel = ""; picked = false; recId = 0;
        pending = null;
        lines = [];
        phase = "idle";
    }

    // info: { title, artist, firstArtist, album, durationSec }
    function request(info, force) {
        if (!info || !info.title) {
            clear();
            return;
        }
        var k = L.cacheKey(info.artist, info.title, info.durationSec);
        if (k === key && !force && phase !== "error")
            return;
        if (k !== key) {
            candidates = [];
            candPhase = "idle";
            candReq++;
            songOffset = loadOffset(k);
        }
        key = k;
        pending = info;
        retry.stop();
        var my = ++req;
        if (force)
            delete memo[k];
        else {
            var c = cacheGet(k);
            if (c && !(c.notFound && Date.now() - (c.ts || 0) > 12 * 3600 * 1000)) {
                show(c);
                return;
            }
        }
        lines = [];
        recDuration = 0; recLabel = ""; picked = false; recId = 0;
        phase = "searching";
        search(info, my);
    }

    function query(params) {
        var parts = [];
        for (var p in params) {
            if (params[p] !== undefined && params[p] !== null && params[p] !== "")
                parts.push(p + "=" + encodeURIComponent(params[p]));
        }
        return parts.join("&");
    }

    function search(info, my) {
        var title = info.title, clean = L.cleanTitle(info.title);
        var artist = info.firstArtist || L.firstArtistOf(info.artist);
        var dur = info.durationSec > 0 ? Math.round(info.durationSec) : "";
        var steps = [
            { path: "/api/get", q: { track_name: title, artist_name: info.artist, album_name: info.album, duration: dur } }
        ];
        if (clean !== title || artist !== info.artist)
            steps.push({ path: "/api/get", q: { track_name: clean, artist_name: artist, duration: dur } });
        steps.push({ path: "/api/search", q: { track_name: clean, artist_name: artist }, list: true });
        steps.push({ path: "/api/search", q: { q: clean + " " + artist }, list: true });

        var best = null;        // zamanlı söz yoksa elde tutulan düz söz
        var hadError = false;
        function finish() {
            if (my !== store.req)
                return;
            if (best) {
                var obj = store.fromRecord(best, false);
                store.cachePut(store.key, obj);
                store.show(obj);
            } else if (hadError) {
                store.phase = "error";
                retry.restart();
            } else {
                store.cachePut(store.key, { notFound: true });
                store.show({});
            }
        }
        function step(i) {
            if (my !== store.req)
                return;
            if (i >= steps.length) {
                finish();
                return;
            }
            var s = steps[i];
            get(s.path + "?" + query(s.q), function (status, data) {
                if (my !== store.req)
                    return;
                if (status === 200 && data) {
                    var r = s.list ? L.chooseResult(data, info.durationSec, info.title) : data;
                    if (r && (r.syncedLyrics || r.plainLyrics || r.instrumental)) {
                        if (r.syncedLyrics) { best = r; finish(); return; }
                        if (!best || (!best.plainLyrics && r.plainLyrics)) best = r;
                    }
                } else if (status === 429) {
                    store.errorText = "Söz sunucusu biraz bekletiyor";
                    hadError = true;
                    finish();
                    return;
                } else if (status !== 404) {
                    store.errorText = "Söz sunucusuna ulaşılamadı";
                    hadError = true;
                }
                gap.next = function () { step(i + 1); };
                gap.restart();
            });
        }
        step(0);
    }

    // ---------- elle seçim: o şarkı için bulunan bütün kayıtlar ----------
    function loadCandidates() {
        var info = pending;
        if (!info) {
            candidates = [];
            candPhase = "idle";
            return;
        }
        var my = ++candReq;
        candPhase = "loading";
        var clean = L.cleanTitle(info.title);
        var artist = info.firstArtist || L.firstArtistOf(info.artist);
        var steps = [
            "/api/search?" + query({ track_name: clean, artist_name: artist }),
            "/api/search?" + query({ q: clean + " " + artist }),
            "/api/search?" + query({ track_name: clean })
        ];
        var seen = {}, all = [], failed = 0;
        function step(i) {
            if (my !== store.candReq)
                return;
            if (i >= steps.length) {
                candidates = L.rankCandidates(all, info.durationSec, info.title, info.artist);
                candPhase = all.length || failed < steps.length ? "ready" : "error";
                return;
            }
            get(steps[i], function (status, data) {
                if (my !== store.candReq)
                    return;
                if (status === 200 && Array.isArray(data)) {
                    for (var j = 0; j < data.length; ++j) {
                        var r = data[j];
                        if (r && r.id && !seen[r.id] && (r.syncedLyrics || r.plainLyrics || r.instrumental)) {
                            seen[r.id] = true;
                            all.push(r);
                        }
                    }
                } else if (status !== 404) {
                    failed++;
                }
                gap.next = function () { step(i + 1); };
                gap.restart();
            });
        }
        step(0);
    }
    function pick(r) {
        if (!r || key === "")
            return;
        var obj = fromRecord(r, true);
        req++;                       // süren otomatik aramayı bırak
        retry.stop();
        cachePut(key, obj);
        show(obj);
    }

    function get(pathAndQuery, cb) {
        var xhr = new XMLHttpRequest();
        var done = false;
        var timer = Qt.createQmlObject('import QtQuick; Timer { interval: 9000 }', store);
        timer.triggered.connect(function () {
            if (done) return;
            done = true;
            xhr.abort();
            timer.destroy();
            cb(0, null);
        });
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || done)
                return;
            done = true;
            timer.stop();
            timer.destroy();
            var data = null;
            try { data = JSON.parse(xhr.responseText); } catch (e) { data = null; }
            cb(xhr.status, data);
        };
        xhr.open("GET", apiBase + pathAndQuery);
        xhr.setRequestHeader("User-Agent", agent);
        xhr.setRequestHeader("Lrclib-Client", agent);
        xhr.send();
        timer.start();
    }

    // LRCLIB istekler arasında kısa ara öneriyor
    Timer {
        id: gap
        property var next: null
        interval: 250
        onTriggered: if (next) next()
    }
    // bağlantı hatasında bir dakika sonra tekrar dene
    Timer {
        id: retry
        interval: 60000
        onTriggered: if (store.pending) store.request(store.pending, true)
    }
}
