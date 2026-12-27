import QtQuick
import QtQml.Models
import org.kde.plasma.private.mpris as Mpris

// Plasma'nın kendi medya modelinden şu an çalanı okur.
// Ayrı dosyada duruyor: Plasma bu iç arayüzü değiştirirse sadece bu adacık susar, dock çalışmaya devam eder.
Item {
    id: be
    Mpris.Mpris2Model { id: mpris }

    // Bütün oynatıcıları topla; çalanı, eşitlikte Spotify'ı seç.
    // Her satır için, o satırı seçili tutan küçük bir model açılır; böylece modelin
    // rol adlarına bağlı kalmadan her oynatıcıya ulaşılır.
    Instantiator {
        id: all
        model: mpris
        // v10: currentIndex artık doğrudan "index"e bağlı değil. Bir oynatıcı kapanınca
        // (ör. Zen) Plasma satırları silerken bu bağlama yarı silinmiş modele yazıyor ve
        // plasmashell çöküyordu. Yazmayı silme bitene kadar erteliyoruz, sınırı da kontrol ediyoruz.
        delegate: Mpris.Mpris2Model {
            id: sub
            required property int index
            property int wanted: index
            readonly property var c: currentPlayer
            function apply() {
                if (!sub || wanted < 0 || wanted >= sub.rowCount())
                    return;
                if (currentIndex !== wanted)
                    currentIndex = wanted;
            }
            onWantedChanged: Qt.callLater(apply)
            Component.onCompleted: Qt.callLater(apply)
        }
    }
    function looksLikeId(t) {
        t = String(t || "");
        return t.length >= 16 && /^[A-Za-z0-9_\-]+$/.test(t) && /[0-9]/.test(t) && /[A-Za-z]/.test(t);
    }
    function score(p) {
        if (!p)
            return -1000;
        var s = 0;
        if (p.playbackStatus === Mpris.PlaybackStatus.Playing) s += 100;
        else if (p.playbackStatus === Mpris.PlaybackStatus.Paused) s += 20;
        var id = String(p.identity || "").toLowerCase();
        if (id.indexOf("spotify") !== -1) s += 10;
        // tarayıcı sekmeleri (Zen, Firefox, Chromium...) en sona
        if (/zen|firefox|chrom|brave|vivaldi|opera|edge|browser/.test(id)) s -= 15;
        // Spotify iki kayıt açabiliyor: biri başlık yerine parça kimliği (ör. 22 karakterlik bir kimlik) veriyor.
        // Başlığı kimliğe benzeyen ya da boş olan kayıt, düzgün başlıklı her kaydın gerisinde kalır.
        if (!p.track || looksLikeId(p.track)) s -= 60;
        return s;
    }
    readonly property var player: {
        var best = mpris.currentPlayer, bestScore = score(best);
        for (var i = 0; i < all.count; ++i) {
            var o = all.objectAt(i);
            var p = o ? o.c : null;
            if (!p || p === best)
                continue;
            var sc = score(p);
            if (sc > bestScore) { best = p; bestScore = sc; }
        }
        return best;
    }

    readonly property bool hasPlayer: !!player
    readonly property string identity: player ? (player.identity || "") : ""
    readonly property string trackText: player ? (player.track || "") : ""
    readonly property string artistText: player ? (player.artist || "") : ""

    // Spotify bazen şarkı adını göndermiyor; Plasma da yerine parçanın kimliğini
    // (22 karakterlik bir kimlik) koyuyor. O zaman pencere başlığından okuruz.
    readonly property bool needsHint: hasPlayer && (trackText === "" || looksLikeId(trackText))
    property string hintTitle: ""      // main.qml doldurur: "Sanatçı - Şarkı"

    readonly property string rawTitle: {
        if (!needsHint)
            return trackText;
        var d = hintTitle.indexOf(" - ");
        if (d > 0)
            return hintTitle.slice(d + 3);
        return identity || "Medya";
    }
    readonly property string rawArtist: {
        if (!needsHint)
            return artistText;
        var d = hintTitle.indexOf(" - ");
        return d > 0 ? hintTitle.slice(0, d) : (artistText && !looksLikeId(artistText) ? artistText : "");
    }
    // Tarayıcı oynatıcıları sanatçıyı bazen başlığa "Şarkı • Sanatçı" diye gömüyor.
    readonly property int splitAt: rawArtist === "" ? rawTitle.lastIndexOf(" • ") : -1
    readonly property string title: splitAt > 0 ? rawTitle.slice(0, splitAt) : rawTitle
    readonly property string artist: splitAt > 0 ? rawTitle.slice(splitAt + 3) : rawArtist
    // Kapak: seçilen kayıtta yoksa aynı şarkıyı çalan öbür kayıttan al
    // (Spotify'ın ikinci kaydı gibi: süresi aynı ya da başlığı kimliğe benzeyen kayıt).
    readonly property string artUrl: {
        if (!player)
            return "";
        if (player.artUrl)
            return String(player.artUrl);
        var len = Number(player.length || 0);
        var pid = String(player.identity || "").toLowerCase();
        for (var i = 0; i < all.count; ++i) {
            var o = all.objectAt(i);
            var p = o ? o.c : null;
            if (!p || p === player || !p.artUrl)
                continue;
            var l2 = Number(p.length || 0);
            var sameLen = len > 0 && l2 > 0 && Math.abs(len - l2) <= Math.max(len, l2) * 0.02;
            var sameApp = pid !== "" && String(p.identity || "").toLowerCase() === pid;
            if (sameLen || sameApp || looksLikeId(p.track))
                return String(p.artUrl);
        }
        return "";
    }
    readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false

    function playPause() { if (player) player.PlayPause(); }
    function next() { if (player && player.canGoNext) player.Next(); }
    function previous() { if (player && player.canGoPrevious) player.Previous(); }
    function raise() { if (player && player.canRaise) player.Raise(); }
}
