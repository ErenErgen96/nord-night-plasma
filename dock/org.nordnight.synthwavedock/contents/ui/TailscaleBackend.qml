import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Tailscale exit node (Mullvad eklentisi dahil): durum, sunucu listesi, bağlan / kapat.
// Komutları ../code/vpn.sh çalıştırır; sudo istemez (tailscale set --operator=$USER yapılmış olmalı).
// Yoklama: normalde "interval" saniyede bir küçük durum sorgusu (eşler olmadan, birkaç KB).
// Bağlanırken kısa süre saniyede bir; sunucu listesi yalnız menü açılınca ya da gerekince okunur.
Item {
    id: ts

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }
    // v23: dil değişince ülke/şehir adları yeni dilde yeniden kurulsun
    onIngChanged: { listAt = 0; if (countries.length > 0) loadList(true); }

    property bool active: true
    property int interval: 10              // sn
    property string favorite: ""
    property bool mullvadVerify: false   // isteğe bağlı: Mullvad exit node'larında am.i.mullvad.net doğrulaması
    property bool lanAccess: true

    // ---------- durum ----------
    // yok: tailscale kurulu değil · hata: tailscaled'e ulaşılamıyor · giris: giriş gerekli
    // durgun: tailscale down · kapali: exit node yok · acik: exit node çalışıyor
    // cevrimdisi: exit node seçili ama çevrimdışı · "": henüz bilinmiyor
    property string mode: ""
    property string backendState: ""
    property string exitId: ""
    property string exitIp: ""
    property string busy: ""               // "", "connect", "disconnect"
    property string busyTarget: ""
    property bool actionDone: false       // komut döndü; durum yoklaması sonucu bekleniyor         // bağlanılan sunucunun okunur adı ("Otomatik", "Frankfurt"...)
    property string error: ""              // son işlemin hatası, okunur Türkçe
    property string errorDetail: ""        // komutun kendi hata satırı

    // ---------- sunucular ----------
    property var countries: []             // [{ code, name, en, best, cities: [{ name, en, host, ids, online }] }]
    property var byId: ({})                // id -> { host, city, country, code }
    property bool listLoading: false
    property string listError: ""
    property double listAt: 0

    readonly property var current: exitId !== "" && byId[exitId] ? byId[exitId] : null
    readonly property string cityName: current ? current.city : ""
    readonly property string countryName: current ? current.country : ""
    readonly property bool on: mode === "acik"
    // durum kendiliğinden değişince eski hata yazısı kalmasın
    onModeChanged: {
        if (busy === "") { error = ""; errorDetail = ""; }
        verifyKick.restart();   // v16: Mullvad doğrulaması
    }
    readonly property bool usable: mode !== "yok" && mode !== ""

    // ---------- Mullvad doğrulaması (v16) ----------
    // Tailscale "seçildi" deyince trafik hemen akmayabilir: bağlanınca ya da sunucu değişince
    // am.i.mullvad.net'e sorulur. Geçene kadar "checking", 4 denemede geçmezse "fail".
    // Sürekli yoklama yok: yalnızca o anlarda birkaç istek.
    property string verify: ""             // "", checking, ok, fail
    property string verifyCity: ""         // Mullvad'ın gördüğü şehir (Türkçe)
    property string verifyIp: ""
    property string verifiedId: ""         // hangi sunucu için doğrulandı
    property int verifyTry: 0
    readonly property int verifyMax: 4
    readonly property bool isMullvadExit: exitId !== "" && (current ? /mullvad/i.test(current.host) : true)
    function startVerify() {
        if (!ts.mullvadVerify || !ts.active || mode !== "acik" || !isMullvadExit) { stopVerify(); return; }
        verify = "checking";
        verifyCity = ""; verifyIp = "";
        verifiedId = exitId;
        verifyTry = 0;
        verifyTimer.interval = 1500;      // yol yeni kuruluyor, ilk denemeye kısa bir süre tanı
        verifyTimer.restart();
    }
    function stopVerify() {
        verifyTimer.stop();
        verify = ""; verifyCity = ""; verifyIp = ""; verifiedId = ""; verifyTry = 0;
    }
    function verifyResult(out, tx) {
        if (verify !== "checking") return;
        var j = null;
        if (!tx) { try { j = JSON.parse(out); } catch (e) { j = null; } }
        if (j && j.mullvad_exit_ip === true) {
            verify = "ok";
            verifyCity = cityTr(String(j.city || ""));   // İngilizcede olduğu gibi
            verifyIp = String(j.ip || "");
            return;
        }
        verifyIp = j ? String(j.ip || "") : "";
        if (verifyTry >= verifyMax) {
            verify = "fail";
            return;
        }
        verifyTimer.interval = 2500;
        verifyTimer.restart();
    }
    Timer {
        id: verifyTimer
        repeat: false
        onTriggered: { ts.verifyTry++; ts.helper("dogrula", "dogrula"); }
    }
    // sunucu değişti (başka bir yerden de olsa) ya da bağlantı ilk kez açık göründü: bir kez doğrula
    onExitIdChanged: verifyKick.restart()
    Timer {
        id: verifyKick
        interval: 300
        onTriggered: {
            if (ts.mode !== "acik") { if (ts.verify !== "") ts.stopVerify(); return; }
            if (ts.busy !== "") return;                       // işlem bitince fast.check başlatır
            if (ts.verifiedId !== ts.exitId) ts.startVerify();
        }
    }

    // ---------- komutlar ----------
    readonly property string script: Qt.resolvedUrl("../code/vpn.sh").toString().replace(/^file:\/\//, "")
    property int n: 0
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function helper(tag, args) { src.connectSource(Dil.env(ts.ing) + "bash " + q(script) + " " + args + " #" + tag + (ts.n = ts.n % 20 + 1)); }

    function refresh() { if (ts.active) helper("durum", "durum"); }
    function loadList(force) {
        if (!ts.active || ts.listLoading) return;
        if (!force && Date.now() - ts.listAt < 30000) return;
        ts.listLoading = true;
        helper("liste", "liste");
    }

    // Sol tık: açıksa kapat, değilse otomatik bağlan.
    function toggle() {
        if (busy !== "") return;
        if (mode === "acik") disconnect();
        else connectTo("auto", dl("Otomatik", "Auto"));
    }
    function connectAuto() { connectTo("auto", dl("Otomatik", "Auto")); }
    function connectFavorite() { if (!favorite) { connectAuto(); return; } connectTo(favorite, labelOfHost(favorite) || dl("Favori", "Favorite")); }
    function connectTo(host, label) {
        if (busy !== "" || mode === "yok") return;
        error = ""; errorDetail = "";
        busy = "connect";
        actionDone = false;
        busyTarget = label || labelOfHost(host) || host;
        helper("baglan", "baglan " + q(host) + " " + q(favorite) + " " + (lanAccess ? "true" : "false"));
        fast.begin();
    }
    function disconnect() {
        if (busy !== "" || mode === "yok") return;
        error = ""; errorDetail = "";
        busy = "disconnect";
        actionDone = false;
        busyTarget = "";
        helper("kes", "kes");
        fast.begin();
    }

    // sunucu adından şehir: "de-fra-wg-001.mullvad.ts.net" -> "Frankfurt"
    function labelOfHost(host) {
        var h = String(host || "").replace(/\.$/, "").toLowerCase();
        for (var id in byId)
            if (byId[id].host.toLowerCase() === h) return byId[id].city;
        var m = h.match(/^[a-z]{2}-([a-z]{3})-/);
        var codes = ing ? cityCodesEn : cityCodes;
        if (m && codes[m[1]]) return codes[m[1]];
        return "";
    }
    readonly property var cityCodes: ({ fra: "Frankfurt", ber: "Berlin", dus: "Düsseldorf", ams: "Amsterdam",
        ist: "İstanbul", lon: "Londra", par: "Paris", sto: "Stokholm", zrh: "Zürih", vie: "Viyana" })
    readonly property var cityCodesEn: ({ fra: "Frankfurt", ber: "Berlin", dus: "Dusseldorf", ams: "Amsterdam",
        ist: "Istanbul", lon: "London", par: "Paris", sto: "Stockholm", zrh: "Zurich", vie: "Vienna" })

    // ---------- Türkçe adlar ----------
    readonly property var trCountry: ({
        AL: "Arnavutluk", AR: "Arjantin", AT: "Avusturya", AU: "Avustralya", BE: "Belçika", BG: "Bulgaristan",
        BR: "Brezilya", CA: "Kanada", CH: "İsviçre", CL: "Şili", CO: "Kolombiya", CY: "Kıbrıs", CZ: "Çekya",
        DE: "Almanya", DK: "Danimarka", EE: "Estonya", ES: "İspanya", FI: "Finlandiya", FR: "Fransa",
        GB: "Birleşik Krallık", GR: "Yunanistan", HK: "Hong Kong", HR: "Hırvatistan", HU: "Macaristan",
        ID: "Endonezya", IE: "İrlanda", IL: "İsrail", IN: "Hindistan", IS: "İzlanda", IT: "İtalya", JP: "Japonya",
        KR: "Güney Kore", LT: "Litvanya", LU: "Lüksemburg", LV: "Letonya", MD: "Moldova", MX: "Meksika",
        MY: "Malezya", NG: "Nijerya", NL: "Hollanda", NO: "Norveç", NZ: "Yeni Zelanda", PE: "Peru",
        PH: "Filipinler", PL: "Polonya", PT: "Portekiz", RO: "Romanya", RS: "Sırbistan", SE: "İsveç",
        SG: "Singapur", SI: "Slovenya", SK: "Slovakya", TH: "Tayland", TR: "Türkiye", TW: "Tayvan",
        UA: "Ukrayna", US: "ABD", ZA: "Güney Afrika", AE: "BAE"
    })
    readonly property var trCity: ({
        "Vienna": "Viyana", "Brussels": "Brüksel", "Sofia": "Sofya", "Tirana": "Tiran", "Prague": "Prag",
        "Copenhagen": "Kopenhag", "Helsinki": "Helsinki", "Marseille": "Marsilya", "Dusseldorf": "Düsseldorf",
        "Athens": "Atina", "Milan": "Milano", "Palermo": "Palermo", "Warsaw": "Varşova", "Lisbon": "Lizbon",
        "Bucharest": "Bükreş", "Belgrade": "Belgrad", "Gothenburg": "Göteborg", "Stockholm": "Stokholm",
        "Zurich": "Zürih", "Istanbul": "İstanbul", "London": "Londra", "Kyiv": "Kiev", "Rome": "Roma",
        "Seville": "Sevilla", "Montreal": "Montreal", "Sao Paulo": "São Paulo", "Bogota": "Bogota",
        "Jakarta": "Cakarta", "Manila": "Manila", "Lagos": "Lagos", "Tokyo": "Tokyo", "Osaka": "Osaka",
        "Washington DC": "Washington DC", "Tel Aviv": "Tel Aviv"
    })
    function cityTr(c) { return ing ? c : (trCity[c] || c); }   // İngilizcede tailscale'in adı aynen

    // tailscale status --json (tam ya da jq ile küçültülmüş) -> ülke / şehir ağacı
    function buildList(st) {
        var peers = st.Peer || {};
        var groups = {}, ids = {};
        for (var k in peers) {
            var p = peers[k];
            if (!p || p.ExitNodeOption === false) continue;
            var loc = p.Location || {};
            var host = String(p.DNSName || p.HostName || "").replace(/\.$/, "");
            var ip = (p.TailscaleIPs && p.TailscaleIPs.length) ? String(p.TailscaleIPs[0]) : "";
            var code = loc.CountryCode || "";
            var cname = code ? ((ing ? "" : trCountry[code]) || loc.Country || code) : dl("Kendi cihazların", "Your devices");
            var city = loc.City ? cityTr(loc.City) : (p.HostName || host);
            var g = groups[code] || (groups[code] = { code: code, name: cname, en: loc.Country || "", cities: {}, peers: [] });
            var cityKey = loc.CityCode || loc.City || host;
            var c = g.cities[cityKey] || (g.cities[cityKey] = { name: city, en: loc.City || "", peers: [] });
            var item = { id: String(p.ID || ""), host: host, ip: ip, online: p.Online !== false, prio: loc.Priority || 0 };
            c.peers.push(item);
            g.peers.push(item);
            ids[item.id] = { host: host, city: city, country: cname, code: code };
        }
        function bestOf(list) {
            var s = list.slice().sort((a, b) => (b.online - a.online) || (b.prio - a.prio) || a.host.localeCompare(b.host));
            return s.length ? s[0] : null;
        }
        var out = [];
        for (var gk in groups) {
            var gg = groups[gk];
            var cities = [];
            for (var ck in gg.cities) {
                var cc = gg.cities[ck];
                var b = bestOf(cc.peers);
                cities.push({ name: cc.name, en: cc.en, host: b ? b.host : "", online: b ? b.online : false,
                              ids: cc.peers.map(x => x.id) });
            }
            cities.sort((a, b) => a.name.localeCompare(b.name, ing ? "en" : "tr"));
            var gb = bestOf(gg.peers);
            out.push({ code: gg.code, name: gg.name, en: gg.en, cities: cities,
                       best: gb ? gb.host : "", ids: gg.peers.map(x => x.id) });
        }
        out.sort((a, b) => (a.code === "" ? -1 : b.code === "" ? 1 : a.name.localeCompare(b.name, ing ? "en" : "tr")));
        countries = out;
        byId = ids;
    }

    function applyStatus(st) {
        backendState = String(st.BackendState || "");
        var e = st.ExitNodeStatus || null;
        exitId = e ? String(e.ID || "") : "";
        exitIp = e && e.TailscaleIPs && e.TailscaleIPs.length ? String(e.TailscaleIPs[0]).replace(/\/\d+$/, "") : "";
        if (backendState === "NeedsLogin" || backendState === "NeedsMachineAuth") mode = "giris";
        else if (backendState === "Stopped") mode = "durgun";
        else if (backendState !== "Running") mode = backendState === "" ? "hata" : "durgun";
        else if (!e) mode = "kapali";
        else mode = e.Online ? "acik" : "cevrimdisi";
        // seçili sunucunun adını bilmiyorsak listeyi bir kez oku
        if (exitId !== "" && !byId[exitId]) loadList(false);
    }

    function reason(kind, detail) {
        if (kind === "yok") return dl("Tailscale kurulu değil.", "Tailscale is not installed.");
        if (kind === "daemon") return dl("Tailscale servisine ulaşılamadı.", "Can't reach the Tailscale service.") + " sudo systemctl enable --now tailscaled";
        if (kind === "giris") return dl("Tailscale'e giriş gerekiyor. Terminalde bir kez: tailscale up", "Tailscale needs a login. Run once in a terminal: tailscale up");
        if (/access denied|permission|operator/i.test(detail))
            return dl("İzin yok. Bir kez: ", "Permission denied. Run once: ") + "sudo tailscale set --operator=$USER";
        if (kind === "set") return dl("Sunucu değiştirilemedi.", "Couldn't switch server.");
        return dl("Tailscale komutu başarısız oldu.", "Tailscale command failed.");
    }

    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var tag = source.slice(source.lastIndexOf(" #") + 2).replace(/[0-9]+$/, "");
            var out = String(data["stdout"] || "").trim();
            var tx = out.match(/^TX\|([^|\n]*)\|?(.*)$/m);
            if (tag === "dogrula") { ts.verifyResult(out, tx); return; }
            if (tx && tx[1] === "yok") {
                ts.mode = "yok";
                ts.listLoading = false;
                if (ts.busy !== "") { ts.busy = ""; fast.stop(); }
                return;
            }
            if (tag === "durum" || tag === "liste") {
                if (tag === "liste") ts.listLoading = false;
                if (tx) {
                    if (tag === "liste") ts.listError = ts.reason(tx[1], tx[2]);
                    if (tx[1] === "daemon") { ts.mode = "hata"; ts.errorDetail = tx[2]; }
                    return;
                }
                var st = null;
                try { st = JSON.parse(out); } catch (e) { st = null; }
                if (!st) {
                    if (tag === "liste") ts.listError = ts.dl("Sunucu listesi okunamadı.", "Couldn't read the server list.");
                    return;
                }
                if (tag === "liste") {
                    ts.buildList(st);
                    ts.listError = ts.countries.length === 0 && st.BackendState === "Running"
                        ? ts.dl("Hiç exit node yok. Mullvad eklentisi Tailscale hesabında açık mı?", "No exit nodes. Is the Mullvad add-on enabled in your Tailscale account?") : "";
                    ts.listAt = Date.now();
                }
                ts.applyStatus(st);
                fast.check();
            } else if (tag === "baglan" || tag === "kes") {
                if (tx) {
                    ts.error = ts.reason(tx[1], tx[2]);
                    ts.errorDetail = tx[2];
                    ts.busy = "";
                    fast.stop();
                    ts.refresh();
                    return;
                }
                // Bitti: yeni sunucunun adı için listeyi tazele (durumu da getirir)
                ts.actionDone = true;
                if (tag === "baglan") ts.loadList(true); else ts.refresh();
            }
        }
    }

    // eski hata ipucunda asılı kalmasın
    Timer { interval: 60000; running: ts.error !== ""; onTriggered: { ts.error = ""; ts.errorDetail = ""; } }

    // normal yoklama
    Timer {
        interval: Math.max(3, ts.interval) * 1000
        repeat: true
        triggeredOnStart: true
        running: ts.active && ts.mode !== "yok" && !fast.running
        onTriggered: ts.refresh()
    }

    // işlemden sonra durum oturana kadar saniyede bir (en çok 20 sn)
    Timer {
        id: fast
        interval: 1000
        repeat: true
        property double startedAt: 0
        function begin() { startedAt = Date.now(); restart(); }
        function check() {
            if (ts.busy === "" || !ts.actionDone) return;
            var done = ts.busy === "connect" ? (ts.mode === "acik" || ts.mode === "cevrimdisi")
                                             : (ts.mode === "kapali" || ts.mode === "durgun");
            if (done) {
                var wasConnect = ts.busy === "connect";
                ts.busy = "";
                stop();
                if (wasConnect && ts.mode === "acik") ts.startVerify();
                else if (ts.mode !== "acik") ts.stopVerify();
            }
        }
        onTriggered: {
            if (Date.now() - startedAt > 20000) {
                if (ts.busy !== "") ts.error = ts.busy === "connect" ? ts.dl("Bağlantı 20 saniyede kurulamadı.", "Couldn't connect within 20 seconds.") : ts.dl("Kapatılamadı.", "Couldn't turn off.");
                ts.busy = "";
                stop();
            }
            if (ts.actionDone) ts.refresh();   // komut dönmeden boşuna sorma
        }
    }
}
