.pragma library

// Senkron Sözler: oynatıcı çıktısını ve LRC sözlerini işleyen saf fonksiyonlar.
// Plasma'ya bağlı değil; aynı dosya testte node ile de çalışıyor.

var PREFIX = "org.mpris.MediaPlayer2.";

// Spotify bazen başlık yerine parça kimliği veriyor (22 karakterlik bir kimlik).
function looksLikeId(t) {
    t = String(t || "");
    return t.length >= 16 && /^[A-Za-z0-9_\-]+$/.test(t) && /[0-9]/.test(t) && /[A-Za-z]/.test(t);
}

// busctl --json çıktısında her değer {type, data} biçiminde.
function unwrap(v) {
    if (v === null || v === undefined)
        return undefined;
    if (typeof v === "object" && !Array.isArray(v) && v.hasOwnProperty("type") && v.hasOwnProperty("data"))
        return v.data;
    return v;
}

function safeName(n) {
    return /^org\.mpris\.MediaPlayer2\.[A-Za-z0-9_.\-]+$/.test(String(n || ""));
}

// mpris.sh çıktısı -> oynatıcı listesi
function parsePlayers(out) {
    var raw = [], cur = null;
    var lines = String(out || "").split("\n");
    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i].trim();
        if (line === "")
            continue;
        if (line === "@@end")
            break;
        if (line.indexOf("@@ ") === 0) {
            cur = { name: line.slice(3).trim(), vals: [] };
            raw.push(cur);
            continue;
        }
        if (!cur)
            continue;
        try {
            cur.vals.push(JSON.parse(line));
        } catch (e) {
            cur.vals.push(null);
        }
    }
    var players = [];
    for (var j = 0; j < raw.length; ++j) {
        var r = raw[j];
        if (!safeName(r.name) || r.vals.length < 2)
            continue;
        var md = unwrap(r.vals[2]) || {};
        var artists = unwrap(md["xesam:artist"]);
        if (typeof artists === "string")
            artists = [artists];
        if (!Array.isArray(artists))
            artists = [];
        artists = artists.filter(function (a) { return String(a || "").trim() !== ""; });
        var len = Number(unwrap(md["mpris:length"]) || 0);
        var pos = r.vals.length > 3 && r.vals[3] !== null ? Number(unwrap(r.vals[3])) : NaN;
        players.push({
            name: r.name,
            shortName: r.name.slice(PREFIX.length),
            identity: String(unwrap(r.vals[0]) || ""),
            status: String(unwrap(r.vals[1]) || "Stopped"),
            title: String(unwrap(md["xesam:title"]) || "").trim(),
            artist: artists.join(", "),
            firstArtist: artists.length ? String(artists[0]) : "",
            album: String(unwrap(md["xesam:album"]) || "").trim(),
            lengthMs: isFinite(len) && len > 0 ? len / 1000 : 0,
            positionMs: isFinite(pos) ? Math.max(0, pos / 1000) : null,
            artUrl: String(unwrap(md["mpris:artUrl"]) || ""),
            trackId: String(unwrap(md["mpris:trackid"]) || "")
        });
    }
    return players;
}

var BROWSER = /zen|firefox|chrom|brave|vivaldi|opera|edge|browser|plasma-browser-integration/;

function score(p, preferred) {
    var s = 0;
    if (p.status === "Playing") s += 100;
    else if (p.status === "Paused") s += 20;
    var who = (p.identity + " " + p.shortName).toLowerCase();
    var pref = String(preferred || "").toLowerCase().trim();
    var isPref = pref !== "" && who.indexOf(pref) !== -1;
    if (isPref) s += 10;
    else if (BROWSER.test(who)) s -= 15;
    if (!p.title || looksLikeId(p.title)) s -= 60;
    return s;
}

function sameSong(a, b) {
    if (a.trackId && b.trackId && a.trackId === b.trackId)
        return true;
    return a.lengthMs > 0 && b.lengthMs > 0
            && Math.abs(a.lengthMs - b.lengthMs) <= Math.max(a.lengthMs, b.lengthMs) * 0.02;
}

// En uygun oynatıcıyı seçer; eksik kalanları (kapak, konum) aynı şarkıyı çalan öbür kayıttan tamamlar.
function pickPlayer(players, preferred) {
    if (!players || players.length === 0)
        return null;
    var best = null, bestScore = -1e9;
    for (var i = 0; i < players.length; ++i) {
        var sc = score(players[i], preferred);
        if (sc > bestScore) { best = players[i]; bestScore = sc; }
    }
    var m = {};
    for (var k in best)
        m[k] = best[k];
    m.controlName = best.name;
    m.positionName = best.positionMs !== null ? best.name : "";
    for (var j = 0; j < players.length; ++j) {
        var o = players[j];
        if (o === best || !sameSong(best, o))
            continue;
        if (!m.artUrl && o.artUrl)
            m.artUrl = o.artUrl;
        if (m.positionMs === null && o.positionMs !== null) {
            m.positionMs = o.positionMs;
            m.positionName = o.name;
        }
        if ((!m.title || looksLikeId(m.title)) && o.title && !looksLikeId(o.title)) {
            m.title = o.title;
            m.artist = o.artist;
            m.firstArtist = o.firstArtist;
            m.album = o.album;
        }
    }
    if (looksLikeId(m.title))
        m.title = "";
    // Tarayıcılar sanatçıyı başlığa gömebiliyor: "Şarkı • Sanatçı" ya da "Sanatçı - Şarkı".
    if (!m.artist && m.title) {
        var b = m.title.lastIndexOf(" • ");
        var d = m.title.indexOf(" - ");
        if (b > 0) {
            m.artist = m.firstArtist = m.title.slice(b + 3);
            m.title = m.title.slice(0, b);
        } else if (d > 0) {
            m.artist = m.firstArtist = m.title.slice(0, d);
            m.title = m.title.slice(d + 3);
        }
    }
    return m;
}

// ---------- arama yardımcıları ----------

var NOISE = /(remaster|live|version|edit|mix|mono|stereo|bonus|demo|acoustic|feat\.?|ft\.|with |from |deluxe|anniversary|explicit|instrumental)/i;

function cleanTitle(t) {
    var s = String(t || "");
    // "Şarkı - Remastered 2011", "Şarkı - Live at …"
    var d = s.indexOf(" - ");
    if (d > 0 && NOISE.test(s.slice(d + 3)))
        s = s.slice(0, d);
    // "(feat. X)", "[Remastered]"
    s = s.replace(/\s*[\(\[]([^\)\]]*)[\)\]]/g, function (all, inner) {
        return NOISE.test(inner) ? "" : all;
    });
    return s.replace(/\s+/g, " ").trim();
}

function firstArtistOf(a) {
    return String(a || "").split(/,|;| & | feat\.? | ft\. | x /i)[0].trim();
}

function norm(s) {
    return String(s || "").toLowerCase().replace(/[\s!"#$%&'()*+,\-.\/:;<=>?@\[\\\]^_`{|}~\u2018\u2019\u201c\u201d\u2026\u2013\u2014]+/g, " ").trim();
}

function cacheKey(artist, title, durationSec) {
    return norm(artist) + "|" + norm(title) + "|" + Math.round(durationSec || 0);
}

// LRCLIB arama sonuçlarından en iyisini seçer (zamanlı söz, süre yakınlığı, başlık eşleşmesi).
function chooseResult(arr, durationSec, title) {
    if (!Array.isArray(arr))
        return null;
    var best = null, bestScore = 0;
    var nt = norm(cleanTitle(title));
    for (var i = 0; i < arr.length; ++i) {
        var r = arr[i];
        if (!r)
            continue;
        var s = 0;
        if (r.syncedLyrics) s += 100;
        else if (r.plainLyrics) s += 40;
        else if (r.instrumental) s += 30;
        else continue;
        if (durationSec > 0 && r.duration > 0) {
            var diff = Math.abs(r.duration - durationSec);
            if (diff <= 2) s += 60;
            else if (diff <= 5) s += 20;
            else if (diff <= 10) s += 5;
            else continue;
        }
        if (nt && norm(cleanTitle(r.trackName)) === nt) s += 20;
        if (s > bestScore) { best = r; bestScore = s; }
    }
    return best;
}

// Elle seçim listesi: zamanlı olanlar ve süresi en yakın olanlar önde.
function rankCandidates(arr, durationSec, title, artist) {
    var nt = norm(cleanTitle(title)), na = norm(firstArtistOf(artist));
    var list = [];
    for (var i = 0; i < (arr || []).length; ++i) {
        var r = arr[i];
        var diff = durationSec > 0 && r.duration > 0 ? r.duration - durationSec : null;
        var s = 0;
        if (r.syncedLyrics) s += 100; else if (r.plainLyrics) s += 40; else s += 20;
        if (diff !== null) s -= Math.min(80, Math.abs(diff) * 4);
        if (nt && norm(cleanTitle(r.trackName)) === nt) s += 25;
        if (na && norm(r.artistName).indexOf(na) !== -1) s += 25;
        list.push({ rec: r, diff: diff, score: s });
    }
    list.sort(function (a, b) { return b.score - a.score; });
    return list.slice(0, 40);
}

// ---------- LRC ----------

function parseLrc(text) {
    var out = [], offset = 0;
    var rows = String(text || "").split(/\r?\n/);
    var tagRe = /^\s*\[(\d{1,3}):(\d{1,2}(?:[.:]\d{1,3})?)\]/;
    var wordRe = /<(\d{1,3}):(\d{1,2}(?:[.:]\d{1,3})?)>/g;
    function ms(m, s) { return Math.round((parseInt(m, 10) * 60 + parseFloat(String(s).replace(":", "."))) * 1000); }
    for (var i = 0; i < rows.length; ++i) {
        var row = rows[i];
        var off = row.match(/^\s*\[offset:\s*([+-]?\d+)\s*\]/i);
        if (off) { offset = parseInt(off[1], 10) || 0; continue; }
        var times = [], m;
        while ((m = row.match(tagRe)) !== null) {
            times.push(ms(m[1], m[2]));
            row = row.slice(m[0].length);
        }
        if (times.length === 0)
            continue;
        // kelime zamanlı LRC (<00:12.34>): etiketleri at, kelimelerin başladığı yeri sakla
        var txt = "", words = [], last = 0, w;
        wordRe.lastIndex = 0;
        while ((w = wordRe.exec(row)) !== null) {
            txt += row.slice(last, w.index).replace(/\s+/g, " ");
            if (txt === " ") txt = "";
            words.push({ t: ms(w[1], w[2]) - offset, c: txt.length });
            last = w.index + w[0].length;
        }
        txt += row.slice(last).replace(/\s+/g, " ");
        var lead = txt.length - txt.replace(/^\s+/, "").length;
        txt = txt.trim();
        var wl = [];
        for (var q = 0; q < words.length; ++q) {
            var c = Math.max(0, Math.min(txt.length, words[q].c - lead));
            if (!wl.length || words[q].t >= wl[wl.length - 1].t)
                wl.push({ t: words[q].t, c: c });
        }
        for (var k = 0; k < times.length; ++k) {
            var e = { t: Math.max(0, times[k] - offset), text: txt };
            if (wl.length >= 2 && k === 0)
                e.words = wl;
            out.push(e);
        }
    }
    out.sort(function (a, b) { return a.t - b.t; });
    // art arda boş satırları tek "♪" yap
    var res = [];
    for (var j = 0; j < out.length; ++j) {
        if (out[j].text === "" && res.length && res[res.length - 1].text === "")
            continue;
        res.push(out[j]);
    }
    while (res.length && res[res.length - 1].text === "")
        res.pop();
    if (res.length && res[0].t > 2000 && res[0].text !== "")
        res.unshift({ t: 0, text: "" });
    return res;
}

// Karaoke dolumu: o anki satırın ne kadarı söylendi (0..1).
// Kelime zamanı varsa ona göre, yoksa satırın süresine (en fazla harf başına ~110 ms) yayar.
function fillAt(lines, idx, ms) {
    if (!lines || idx < 0 || idx >= lines.length)
        return 0;
    var ln = lines[idx], len = ln.text.length;
    if (len === 0)
        return 0;
    var nextT = idx + 1 < lines.length ? lines[idx + 1].t : ln.t + Math.max(3000, len * 130);
    if (ln.words && ln.words.length >= 2) {
        var w = ln.words, i = -1;
        for (var k = 0; k < w.length; ++k)
            if (w[k].t <= ms) i = k;
        if (i < 0)
            return 0;
        var t1 = i + 1 < w.length ? w[i + 1].t : Math.min(nextT, w[i].t + Math.max(400, (len - w[i].c) * 140));
        var c1 = i + 1 < w.length ? w[i + 1].c : len;
        var f = t1 > w[i].t ? Math.max(0, Math.min(1, (ms - w[i].t) / (t1 - w[i].t))) : 1;
        return Math.min(1, (w[i].c + (c1 - w[i].c) * f) / len);
    }
    var dur = Math.max(400, Math.min(nextT - ln.t - 150, Math.max(1200, len * 110)));
    return Math.max(0, Math.min(1, (ms - ln.t) / dur));
}

// Sessiz ara: uzun boşluk ya da enstrümantal kısım mı, sonraki satıra ne kadar var?
// { gap: bool, remain: ms (sonraki satır yoksa -1), total: ms }
function gapInfo(lines, idx, ms) {
    var none = { gap: false, remain: 0, total: 0 };
    if (!lines || lines.length === 0)
        return none;
    if (idx < 0) {
        var r0 = lines[0].t - ms;
        return r0 > 4000 ? { gap: true, remain: r0, total: lines[0].t } : none;
    }
    var ln = lines[idx];
    var nextT = idx + 1 < lines.length ? lines[idx + 1].t : -1;
    if (ln.text === "") {
        if (nextT < 0)
            return { gap: true, remain: -1, total: 0 };
        var total = nextT - ln.t;
        return total >= 4000 ? { gap: true, remain: nextT - ms, total: total } : none;
    }
    // söz bittikten sonra uzun müzik
    var sungUntil = ln.t + Math.max(2500, ln.text.length * 110) + 1500;
    if (ms > sungUntil && (nextT < 0 || nextT - ms > 4000))
        return { gap: true, remain: nextT < 0 ? -1 : nextT - ms, total: nextT < 0 ? 0 : nextT - sungUntil };
    return none;
}

// Kapaktan renk: RGBA piksel dizisinden canlı bir ana renk ve ona uyan ikinci renk.
// Döner: { ok, h, s, l, h2 } (h derece, s ve l 0..1)
function rgbToHsl(r, g, b) {
    r /= 255; g /= 255; b /= 255;
    var mx = Math.max(r, g, b), mn = Math.min(r, g, b), h = 0, s = 0, l = (mx + mn) / 2;
    if (mx !== mn) {
        var d = mx - mn;
        s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
        if (mx === r) h = (g - b) / d + (g < b ? 6 : 0);
        else if (mx === g) h = (b - r) / d + 2;
        else h = (r - g) / d + 4;
        h *= 60;
    }
    return [h, s, l];
}
function pickAccent(data) {
    var B = 24, wsum = [], hx = [], hy = [];
    for (var i = 0; i < B; ++i) { wsum.push(0); hx.push(0); hy.push(0); }
    var n = data ? Math.floor(data.length / 4) : 0, total = 0;
    for (var p = 0; p < n; ++p) {
        var a = data[p * 4 + 3];
        if (a < 128)
            continue;
        var hsl = rgbToHsl(data[p * 4], data[p * 4 + 1], data[p * 4 + 2]);
        // canlılık: doygun ve ne çok koyu ne çok açık
        var vivid = hsl[1] * (1 - Math.abs(hsl[2] - 0.55) * 1.6);
        if (vivid <= 0.12)
            continue;
        var bkt = Math.floor(hsl[0] / (360 / B)) % B;
        wsum[bkt] += vivid;
        hx[bkt] += Math.cos(hsl[0] * Math.PI / 180) * vivid;
        hy[bkt] += Math.sin(hsl[0] * Math.PI / 180) * vivid;
        total += vivid;
    }
    if (total < n * 0.02 || n === 0)
        return { ok: false };
    // komşu kovalarla birlikte en ağır tepe
    function around(k) { return wsum[(k + B - 1) % B] + wsum[k] + wsum[(k + 1) % B]; }
    var best = 0;
    for (var k = 1; k < B; ++k)
        if (around(k) > around(best)) best = k;
    var x = 0, y = 0;
    for (var d = -1; d <= 1; ++d) { var kk = (best + d + B) % B; x += hx[kk]; y += hy[kk]; }
    var h = (Math.atan2(y, x) * 180 / Math.PI + 360) % 360;
    // ikinci renk: en az 50° uzaktaki en ağır tepe, yoksa 45° kaydır
    var best2 = -1;
    for (var j = 0; j < B; ++j) {
        var dh = Math.abs(j * (360 / B) + 7.5 - h); dh = Math.min(dh, 360 - dh);
        if (dh >= 50 && around(j) > total * 0.12 && (best2 < 0 || around(j) > around(best2)))
            best2 = j;
    }
    var h2 = best2 >= 0 ? (best2 * (360 / B) + 7.5) % 360 : (h + 45) % 360;
    return { ok: true, h: h, h2: h2 };
}

function parsePlain(text) {
    var rows = String(text || "").split(/\r?\n/), res = [];
    for (var i = 0; i < rows.length; ++i) {
        var t = rows[i].trim();
        if (t !== "")
            res.push({ t: -1, text: t });
    }
    return res;
}

// O anki satır: zamanı ms'yi geçmemiş son satır.
function indexAt(lines, ms) {
    if (!lines || lines.length === 0 || ms < lines[0].t)
        return -1;
    var lo = 0, hi = lines.length - 1;
    while (lo < hi) {
        var mid = (lo + hi + 1) >> 1;
        if (lines[mid].t <= ms) lo = mid;
        else hi = mid - 1;
    }
    return lo;
}

function fmtTime(ms) {
    ms = Math.max(0, Math.floor((ms || 0) / 1000));
    var m = Math.floor(ms / 60), s = ms % 60;
    return m + ":" + (s < 10 ? "0" : "") + s;
}

function shellQuote(s) {
    return "'" + String(s).replace(/'/g, "'\\''") + "'";
}

if (typeof module !== "undefined")
    module.exports = { looksLikeId: looksLikeId, parsePlayers: parsePlayers, pickPlayer: pickPlayer, cleanTitle: cleanTitle,
        firstArtistOf: firstArtistOf, cacheKey: cacheKey, chooseResult: chooseResult, parseLrc: parseLrc,
        parsePlain: parsePlain, indexAt: indexAt, fillAt: fillAt, gapInfo: gapInfo, rankCandidates: rankCandidates, pickAccent: pickAccent, rgbToHsl: rgbToHsl, fmtTime: fmtTime, shellQuote: shellQuote, safeName: safeName, norm: norm };
