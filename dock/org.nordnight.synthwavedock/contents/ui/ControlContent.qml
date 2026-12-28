import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import "Themes.js" as Themes
import "Dil.js" as Dil

// Kontrol paneli: dock'a sığmayan ayarlar. Ses dock'ta kalır.
// Panel kapalıyken hiçbir zamanlayıcı ya da süreç çalışmaz; açıkken saniyede bir
// /proc/net/dev okunur (anlık hız), 5 sn'de bir internet yoklanır.
Island {
    id: cc

    // v23: dil
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    // ---------- main.qml'den gelenler ----------
    property var net: null            // NetworkBackend (plasma-nm)
    property var bt: null             // BluetoothBackend (BluezQt)
    property var vol: null            // VolumeBackend (mikrofon için)
    property var dnd: null            // DndBackend (rahatsız etme)
    property string netKind: "unknown"
    property int netStrength: 0
    property string retroFont: ""
    property bool disco: true         // ayarlardan kapatılabilir
    property bool dancing: false      // müzik çalıyor: top hızlanır, benekler parlar
    property var ts: null             // TailscaleBackend (exit node)
    property string themeName: "synthwave"   // v16: seçili tema
    property var upd: null            // v21: UpdatesBackend (güncelleme sayacı)
    property bool showClip: true      // v21: pano geçmişi kutusu

    signal closeRequested()
    signal run(string cmd)
    signal power(string act)
    signal vpnMenu()
    signal themePicked(string name)

    property alias netPage: netPage
    property string page: "main"      // main, wifi, bt, pano, upd
    property bool shown: false

    width: 404
    height: page === "main" ? mainCol.implicitHeight + 30 : 486
    radius: 22
    borderWidth: 2
    pad: 0
    fillOpacity: 0.95

    SynthColors { id: pal }
    readonly property color dim: pal.a(pal.textDim, 0.45)

    // ---------- simgeler (24x24) ----------
    readonly property var g: ({
        wifi: "M2 9 Q12 0 22 9 M5.5 12.5 Q12 6.5 18.5 12.5 M9 16 Q12 13.5 15 16 M12 19.5 L12 19.6",
        bt: "M6.5 7.5 L17 16.5 L12 21 V3 L17 7.5 L6.5 16.5",
        moon: "M20 14.5 A8.5 8.5 0 1 1 9.5 4 A7 7 0 0 0 20 14.5 Z",
        bell: "M6 16 L6 11 A6 6 0 0 1 18 11 L18 16 L20 18 L4 18 Z M10 21 L14 21",
        bellOff: "M6 16 L6 11 A6 6 0 0 1 18 11 L18 16 L20 18 L4 18 Z M10 21 L14 21 M3 3 L21 21",
        mic: "M9 5 A3 3 0 0 1 15 5 L15 11 A3 3 0 0 1 9 11 Z M5.5 11 A6.5 6.5 0 0 0 18.5 11 M12 17.5 L12 21 M9 21 L15 21",
        micOff: "M9 5 A3 3 0 0 1 15 5 L15 11 A3 3 0 0 1 9 11 Z M5.5 11 A6.5 6.5 0 0 0 18.5 11 M12 17.5 L12 21 M4 4 L20 20",
        bolt: "M13 2 L5 13.5 L11 13.5 L10 22 L19 10 L13 10 Z",
        leaf: "M5 19 C5 9 11 4 20 4 C20 13 15 19 5 19 Z M5 19 L13 11",
        rocket: "M12 2 C16 5 17 10 15 15 L9 15 C7 10 8 5 12 2 Z M9 15 L6 19 L9 18 M15 15 L18 19 L15 18 M12 8 L12 8.1",
        shot: "M4 8 L4 4 L8 4 M16 4 L20 4 L20 8 M20 16 L20 20 L16 20 M8 20 L4 20 L4 16 M9 12 A3 3 0 1 0 15 12 A3 3 0 1 0 9 12 Z",
        shield: "M12 3 L19 6 L19 11 C19 16 16 19.5 12 21 C8 19.5 5 16 5 11 L5 6 Z M9 12 L11 14 L15 10",
        monitor: "M3 4 L21 4 L21 16 L3 16 Z M9 20 L15 20 M12 16 L12 20",
        gear: "M12 8.5 A3.5 3.5 0 1 0 12 15.5 A3.5 3.5 0 1 0 12 8.5 Z M12 2 L12 5 M12 19 L12 22 M2 12 L5 12 M19 12 L22 12 M4.9 4.9 L7 7 M17 17 L19.1 19.1 M4.9 19.1 L7 17 M17 7 L19.1 4.9",
        sun: "M12 8 A4 4 0 1 0 12 16 A4 4 0 1 0 12 8 Z M12 2 L12 4 M12 20 L12 22 M2 12 L4 12 M20 12 L22 12 M4.9 4.9 L6.3 6.3 M17.7 17.7 L19.1 19.1 M4.9 19.1 L6.3 17.7 M17.7 6.3 L19.1 4.9",
        lock: "M6 11 L18 11 L18 21 L6 21 Z M8.5 11 L8.5 7.5 A3.5 3.5 0 0 1 15.5 7.5 L15.5 11",
        sleep: "M20 14.5 A8.5 8.5 0 1 1 9.5 4 A7 7 0 0 0 20 14.5 Z",
        logout: "M10 4 L4 4 L4 20 L10 20 M15 8 L19 12 L15 16 M19 12 L9 12",
        reboot: "M19 12 A7 7 0 1 1 16.5 6.6 M17 3 L17 7 L13 7",
        off: "M12 3 L12 11 M7 6.3 A7.5 7.5 0 1 0 17 6.3",
        chevron: "M9 5 L16 12 L9 19"
    })

    // ---------- yardımcı betik ----------
    readonly property string script: Qt.resolvedUrl("../code/kontrol.sh").toString().replace(/^file:\/\//, "")
    property int n: 0
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function exec(tag, cmd) { src.connectSource(cmd + " #" + tag + (cc.n = cc.n % 20 + 1)); }
    function helper(tag, args) { exec(tag, Dil.env(cc.ing) + "bash " + q(cc.script) + " " + args); }

    // ---------- durum ----------
    property real rxRate: -1          // bayt/sn
    property real txRate: -1
    property var rxHist: []
    property var txHist: []
    property double lastRx: -1
    property double lastTx: -1
    property double lastAt: 0
    property int latency: -2          // -2 bilinmiyor, -1 yanıt yok, >=0 ms
    property string conn: ""          // full, limited, portal, none, unknown
    property string wifiName: ""
    property string wiredName: ""
    property var vpns: []             // [{ name, type, active }]
    property string vpnBusy: ""
    property string profile: ""       // "" bilinmiyor, "yok" araç yok
    property var profiles: []
    property bool nightAvail: false
    property bool nightKnown: false
    property bool nightEnabled: false
    property bool nightOn: false
    property int nightTemp: 0
    property bool nightBusy: false
    property string hint: ""          // kısa uyarı satırı (ör. gece ışığı neden açılmadı)
    property var displays: []         // [{ kind, id, label, cur, max }]
    property string brightReason: ""
    property bool brightLoading: false
    property double brightReadAt: 0

    function opened() {
        shown = true;
        page = "main";
        hint = "";
        rxHist = []; txHist = [];
        rxRate = -1; txRate = -1; lastRx = -1; lastTx = -1;
        latency = -2;
        exec("dev", "cat /proc/net/dev");
        exec("ping", "ping -n -c1 -W2 1.1.1.1");
        helper("durum", "durum");
        if (Date.now() - brightReadAt > 4000 && !dragging) {
            brightLoading = displays.length === 0;
            helper("bright", "parlaklik");
        }
        if (showClip) clipPage.refresh();     // v21: son kopyalanan, kutuda görünsün
        if (upd) upd.checkIfStale(10);
    }
    function closed() {
        shown = false;
        if (page === "wifi")
            netPage.closed();
        page = "main";
    }
    function showPage(p) {
        if (page === "wifi" && p !== "wifi")
            netPage.closed();
        page = p;
        if (p === "wifi")
            netPage.opened();
        if (p === "upd")
            updPage.opened();
        cc.forceActiveFocus();
        if (p === "pano")
            clipPage.opened();
    }

    // ---------- biçimlendirme ----------
    function fmtRate(b) {
        if (b < 0) return "–";
        if (b < 1024) return Math.round(b) + " B/s";
        var dec = cc.ing ? "." : ",";   // v23: İngilizcede ondalık nokta
        var k = b / 1024;
        if (k < 1024) return (k < 10 ? k.toFixed(1) : Math.round(k)).toString().replace(".", dec) + " KB/s";
        var m = k / 1024;
        return (m < 100 ? m.toFixed(1) : Math.round(m)).toString().replace(".", dec) + " MB/s";
    }
    readonly property bool noLink: netKind === "none" || netKind === "off"
    readonly property string inetText: {
        if (netKind === "off") return dl("Wi-Fi kapalı", "Wi-Fi off");
        if (noLink) return dl("Ağ bağlantısı yok", "No network");
        if (latency >= 0) return dl("İnternet var · ", "Online · ") + latency + " ms";
        if (latency === -1) {
            if (conn === "full") return dl("İnternet var", "Online");
            if (conn === "portal") return dl("Giriş sayfası gerekiyor", "Sign-in page required");
            return dl("Ağa bağlı, internete çıkmıyor", "Connected, no internet");
        }
        return dl("Kontrol ediliyor…", "Checking…");
    }
    readonly property color inetColor: noLink ? pal.red
        : latency >= 0 || (latency === -1 && conn === "full") ? pal.green
        : latency === -1 ? (conn === "portal" ? pal.amber : pal.red) : pal.textDim
    readonly property string linkName: netKind === "wired" ? (wiredName || dl("Kablolu ağ", "Wired"))
        : netKind === "wifi" ? (wifiName || "Wi-Fi") : netKind === "off" ? dl("Wi-Fi kapalı", "Wi-Fi off") : noLink ? dl("Bağlantı yok", "Not connected") : dl("Ağ", "Network")

    // nmcli -t çıktısında \: kaçışlı alanları ayır
    function splitTerse(l) {
        var out = [], cur = "";
        for (var i = 0; i < l.length; ++i) {
            var c = l[i];
            if (c === "\\" && i + 1 < l.length) { cur += l[++i]; continue; }
            if (c === ":") { out.push(cur); cur = ""; continue; }
            cur += c;
        }
        out.push(cur);
        return out;
    }
    readonly property var skipIf: /^(lo|veth|docker|br-|virbr|vnet|tun|tap|wg|tailscale|zt|vmnet|vboxnet|ifb|dummy)/
    function parseDev(text) {
        var rx = 0, tx = 0, ok = false;
        var lines = String(text).split("\n");
        for (var i = 0; i < lines.length; ++i) {
            var p = lines[i].indexOf(":");
            if (p < 0) continue;
            var name = lines[i].slice(0, p).trim();
            if (name === "" || name.indexOf("|") !== -1 || skipIf.test(name)) continue;
            var f = lines[i].slice(p + 1).trim().split(/\s+/);
            if (f.length < 9) continue;
            rx += parseFloat(f[0]) || 0;
            tx += parseFloat(f[8]) || 0;
            ok = true;
        }
        if (!ok) return;
        var now = Date.now();
        if (lastRx >= 0 && now > lastAt) {
            var dt = (now - lastAt) / 1000;
            var r = (rx - lastRx) / dt, t = (tx - lastTx) / dt;
            if (r >= 0 && t >= 0) {
                rxRate = r; txRate = t;
                var a = rxHist.slice(), b = txHist.slice();
                a.push(r); b.push(t);
                if (a.length > 40) { a.shift(); b.shift(); }
                rxHist = a; txHist = b;
            }
        }
        lastRx = rx; lastTx = tx; lastAt = now;
    }
    function parseNight(f) {
        // N|available|enabled|running|inhibited|temp   ya da N|yok
        nightKnown = true;
        if (f[1] === "yok" || f.length < 5) { nightAvail = false; return; }
        nightAvail = f[1] === "true";
        nightEnabled = f[2] === "true";
        nightOn = f[3] === "true";
        nightTemp = parseInt(f[5]) || 0;
    }

    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var tag = source.slice(source.lastIndexOf(" #") + 2).replace(/[0-9]+$/, "");
            var code = data["exit code"];
            var out = String(data["stdout"] || "");
            var lines = out.split("\n");
            if (tag === "dev") {
                cc.parseDev(out);
            } else if (tag === "ping") {
                var m = out.match(/time[=<]([0-9.]+)/);
                cc.latency = code === 0 && m ? Math.max(1, Math.round(parseFloat(m[1]))) : -1;
            } else if (tag === "durum" || tag === "night" || tag === "prof") {
                var v = [], w = "", wd = "", gotV = false;
                for (var i = 0; i < lines.length; ++i) {
                    var l = lines[i];
                    var f = l.split("|");
                    if (f[0] === "C") cc.conn = f[1] || "";
                    else if (f[0] === "V") {
                        gotV = true;
                        var t = cc.splitTerse(l.slice(2));
                        if (t.length >= 3) v.push({ name: t.slice(0, t.length - 2).join(":"), type: t[t.length - 2], active: t[t.length - 1] === "yes" });
                    } else if (f[0] === "A") {
                        var a = cc.splitTerse(l.slice(2));
                        var nm = a.slice(0, a.length - 1).join(":"), ty = a[a.length - 1];
                        if (ty === "802-11-wireless" && !w) w = nm;
                        if (ty === "802-3-ethernet" && !wd) wd = nm;
                    } else if (f[0] === "P") {
                        cc.profile = f[1] || "";
                        if (f[2]) cc.profiles = f[2].split(",").filter(x => x !== "");
                    } else if (f[0] === "N") cc.parseNight(f);
                    else if (f[0] === "NX") cc.hint = f.slice(1).join("|");
                }
                if (tag === "durum") {
                    v.sort((x, y) => y.active - x.active);
                    cc.vpns = v;
                    cc.wifiName = w;
                    cc.wiredName = wd;
                }
                if (tag === "night") cc.nightBusy = false;
            } else if (tag === "vpn") {
                cc.vpnBusy = "";
                if (code !== 0) cc.hint = cc.dl("VPN bağlantısı değiştirilemedi.", "Couldn't change the VPN connection.");
                cc.helper("durum", "durum");
            } else if (tag === "bright") {
                var d = [], reason = "";
                for (var j = 0; j < lines.length; ++j) {
                    var b = lines[j].split("|");
                    if (b[0] === "B" && b.length >= 6) {
                        var mx = parseInt(b[5]) || 0;
                        if (mx > 0) d.push({ kind: b[1], id: b[2], label: b[3], cur: parseInt(b[4]) || 0, max: mx });
                    } else if (b[0] === "BX") reason = b.slice(1).join("|");
                }
                if (!cc.dragging) cc.displays = d;
                cc.brightReason = d.length === 0 ? (reason || cc.dl("Parlaklık okunamadı.", "Couldn't read brightness.")) : "";
                cc.brightLoading = false;
                cc.brightReadAt = Date.now();
            } else if (tag === "bset") {
                if (code !== 0) cc.hint = cc.dl("Parlaklık ayarlanamadı (çıkış kodu " + code + ").", "Couldn't set brightness (exit code " + code + ").");
            }
        }
    }
    // yalnız panel açıkken
    Timer { interval: 1000; repeat: true; running: cc.shown; onTriggered: cc.exec("dev", "cat /proc/net/dev") }
    Timer { interval: 5000; repeat: true; running: cc.shown; onTriggered: cc.exec("ping", "ping -n -c1 -W2 1.1.1.1") }
    Timer { interval: 10000; repeat: true; running: cc.shown; onTriggered: cc.helper("durum", "durum") }

    // ---------- parlaklık: sürüklerken seyrek gönder ----------
    property bool dragging: false
    property var pending: ({})        // id -> { kind, value }
    function setBright(idx, ratio, final) {
        var d = displays[idx];
        if (!d) return;
        var val = Math.round(ratio * d.max);
        var p = Object.assign({}, pending);
        p[d.id] = { kind: d.kind, value: val };
        pending = p;
        if (final) {
            // listeyi yalnız bırakınca güncelle: sürüklerken yenilemek kaydırıcıyı elden kaçırır
            var copy = displays.slice();
            copy[idx] = { kind: d.kind, id: d.id, label: d.label, cur: val, max: d.max };
            displays = copy;
        }
        if (final) {
            sendTimer.interval = 50;
            sendTimer.restart();
        } else if (d.kind === "kde" && !sendTimer.running) {
            sendTimer.interval = 200;
            sendTimer.start();
        }
    }
    Timer {
        id: sendTimer
        interval: 200
        onTriggered: {
            var p = cc.pending;
            cc.pending = ({});
            for (var k in p)
                cc.helper("bset", "parlaklik-ayarla " + p[k].kind + " " + cc.q(k) + " " + p[k].value);
        }
    }

    // ---------- görünüm ----------
    Column {
        id: mainCol
        visible: cc.page === "main"
        x: 14; y: 14
        width: cc.width - 28
        spacing: 12

        // başlık
        Item {
            width: parent.width
            height: 32
            Text {
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                text: dl("KONTROL", "CONTROL")
                color: pal.cyan
                font.family: cc.retroFont
                font.weight: pal.weight
                font.pixelSize: 15
                font.letterSpacing: 2
            }
            Rectangle {
                id: setBtn
                anchors.right: parent.right
                width: 32; height: 32; radius: 16
                color: setMouse.containsMouse ? pal.a(pal.violet, 0.3) : Qt.rgba(1, 1, 1, 0.06)
                border.width: 1.5
                border.color: pal.a(pal.violet, 0.7)
                NeonGlyph { anchors.centerIn: parent; width: 18; height: 18; color: pal.textDim; path: cc.g.gear }
                MouseArea {
                    id: setMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { cc.closeRequested(); cc.run("systemsettings"); }
                }
            }
        }

        Text {   // kısa uyarı (ör. gece ışığı neden açılmadı)
            visible: cc.hint !== ""
            width: parent.width
            text: cc.hint
            color: pal.amber
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }

        // ---------- ağ kartı: bağlantı, internet, anlık hız ----------
        Rectangle {
            id: netCard
            width: parent.width
            height: 118
            radius: 18
            color: cardMouse.containsMouse ? pal.a(pal.cyan, 0.09) : Qt.rgba(1, 1, 1, 0.05)
            border.width: 1.5
            border.color: pal.a(pal.cyan, 0.35)
            MouseArea {
                id: cardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: cc.showPage("wifi")
            }
            NeonGlyph {
                x: 14; y: 12
                width: 20; height: 20
                color: cc.noLink ? pal.red : pal.cyan
                path: cc.netKind === "wired" ? cc.g.monitor : cc.g.wifi
            }
            Row {
                x: 42; y: 13
                spacing: 8
                Text {
                    id: linkLabel
                    width: Math.min(implicitWidth, netCard.width - 42 - inetPill.width - 22 - 30)
                    text: cc.linkName
                    color: pal.text
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Row {   // Wi-Fi sinyal çubukları
                    visible: cc.netKind === "wifi"
                    anchors.bottom: linkLabel.baseline
                    spacing: 2
                    Repeater {
                        model: 4
                        Rectangle {
                            width: 3
                            height: 4 + index * 3
                            anchors.bottom: parent.bottom
                            radius: 1
                            color: cc.netStrength > index ? pal.cyan : pal.a(pal.textDim, 0.3)
                        }
                    }
                }
            }
            Rectangle {
                id: inetPill
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: 10
                height: 24
                width: inetLabel.implicitWidth + 24
                radius: 12
                color: Qt.rgba(cc.inetColor.r, cc.inetColor.g, cc.inetColor.b, 0.16)
                border.width: 1
                border.color: cc.inetColor
                Text {
                    id: inetLabel
                    anchors.centerIn: parent
                    text: cc.inetText
                    color: cc.inetColor
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }
            Row {
                x: 14; y: 40
                spacing: 18
                Row {
                    spacing: 6
                    Text { text: "↓"; color: pal.cyan; font.pixelSize: 20; font.bold: true }
                    Text {
                        text: cc.fmtRate(cc.rxRate)
                        color: "white"
                        font.family: cc.retroFont
                        font.weight: pal.weight
                        font.pixelSize: 19
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Row {
                    spacing: 6
                    Text { text: "↑"; color: pal.hotPink; font.pixelSize: 20; font.bold: true }
                    Text {
                        text: cc.fmtRate(cc.txRate)
                        color: "white"
                        font.family: cc.retroFont
                        font.weight: pal.weight
                        font.pixelSize: 19
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
            NeonGlyph {
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: 44
                width: 16; height: 16
                color: pal.textDim
                path: cc.g.chevron
            }
            // son 40 saniye
            Canvas {
                id: spark
                x: 12; y: 74
                width: parent.width - 24
                height: 34
                property var rx: cc.rxHist
                property var tx: cc.txHist
                onRxChanged: requestPaint()
                readonly property string themeKey: pal.name
                onThemeKeyChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var n = 40, a = rx, b = tx;
                    var mx = 16 * 1024;
                    for (var i = 0; i < a.length; ++i) mx = Math.max(mx, a[i], b[i]);
                    function line(arr, stroke, fill) {
                        if (arr.length < 2) return;
                        ctx.beginPath();
                        var x0 = width - (arr.length - 1) * width / (n - 1);
                        for (var i = 0; i < arr.length; ++i) {
                            var x = x0 + i * width / (n - 1);
                            var y = height - 2 - (arr[i] / mx) * (height - 4);
                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                        }
                        ctx.lineWidth = 1.6;
                        ctx.strokeStyle = stroke;
                        ctx.stroke();
                        if (fill) {
                            ctx.lineTo(width, height);
                            ctx.lineTo(x0, height);
                            ctx.closePath();
                            ctx.fillStyle = fill;
                            ctx.fill();
                        }
                    }
                    function css(c, al) { return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + al + ")"; }
                    line(a, css(pal.cyan, 1), css(pal.cyan, 0.16));
                    line(b, css(pal.hotPink, 1), null);
                }
                Rectangle { width: parent.width; height: 1; y: parent.height - 1; color: pal.a(pal.violet, 0.35) }
                Text {
                    visible: cc.rxHist.length < 2
                    anchors.centerIn: parent
                    text: dl("ölçülüyor…", "measuring…")
                    color: pal.textDim
                    font.pixelSize: 10
                }
            }
        }

        // ---------- Wi-Fi ve Bluetooth ----------
        Row {
            width: parent.width
            spacing: 10
            WideTile {
                width: (parent.width - 10) / 2
                glyph: cc.g.wifi
                label: "Wi-Fi"
                sub: !cc.net ? dl("Ağ servisi yok", "No network service") : !cc.net.wifiOn ? dl("Kapalı", "Off") : cc.netKind === "wifi" ? (cc.wifiName || dl("Bağlı", "Connected")) : cc.netKind === "wired" ? dl("Açık · kablolu bağlısın", "On · using wired") : dl("Açık, bağlı değil", "On, not connected")
                active: cc.net !== null && cc.net.wifiOn
                available: cc.net !== null
                onToggle: cc.net.setWifi(!cc.net.wifiOn)
                onOpen: cc.showPage("wifi")
            }
            WideTile {
                width: (parent.width - 10) / 2
                glyph: cc.g.bt
                label: "Bluetooth"
                accent: pal.hotPink
                sub: !cc.bt || !cc.bt.present ? dl("Bulunamadı", "Not found") : !cc.bt.on ? dl("Kapalı", "Off")
                    : cc.bt.connectedCount > 0 ? cc.bt.connectedNames.join(", ") : dl("Açık", "On")
                active: cc.bt !== null && cc.bt.on
                available: cc.bt !== null && cc.bt.present
                onToggle: cc.bt.setOn(!cc.bt.on)
                onOpen: cc.showPage("bt")
            }
        }

        // ---------- v21: pano ve güncellemeler ----------
        Row {
            visible: cc.showClip || cc.upd !== null
            width: parent.width
            spacing: 10
            readonly property real w: cc.showClip && cc.upd !== null ? (width - 10) / 2 : width
            InfoTile {
                visible: cc.showClip
                width: parent.w
                glyph: "M9 4 L15 4 L15 7 L9 7 Z M9 5.5 L6 5.5 L6 21 L18 21 L18 5.5 L15 5.5 M9 12 L15 12 M9 16 L13 16"
                label: dl("Pano", "Clipboard")
                accent: pal.violet
                retroFont: cc.retroFont
                knobImage: clipPage.latest && clipPage.latest.kind === "image" ? clipPage.latest.img : ""
                sub: !clipPage.loaded ? "…" : !clipPage.latest ? (clipPage.reason !== "" ? dl("Okunamadı", "Unreadable") : dl("Boş", "Empty"))
                    : clipPage.latest.kind === "image" ? dl("Son: görüntü", "Last: image")
                    : clipPage.title(clipPage.latest)
                onOpen: cc.showPage("pano")
            }
            InfoTile {
                visible: cc.upd !== null
                width: parent.w
                label: dl("Güncellemeler", "Updates")
                retroFont: cc.retroFont
                readonly property int t: cc.upd ? cc.upd.total : 0
                readonly property bool k: cc.upd !== null && cc.upd.known
                accent: t > 0 ? pal.amber : k && cc.upd.repoError === "" ? pal.green : pal.textDim
                lit: t > 0
                busy: cc.upd !== null && cc.upd.checking
                knobText: t > 0 ? (t > 9999 ? "9k+" : String(t)) : ""
                glyph: k && t === 0 && cc.upd.repoError === "" ? "M5 12.5 L10 17.5 L19 7" : "M12 20 L12 5 M6 11 L12 5 L18 11 M5 20 L19 20"
                sub: !cc.upd ? "" : cc.upd.updating ? dl("Konsole'da sürüyor…", "Running in Konsole…")
                    : !k ? (cc.upd.checking ? dl("Sayılıyor…", "Counting…") : "…")
                    : t > 0 ? cc.upd.repo.length + dl(" resmi · ", " official · ") + cc.upd.aur.length + " AUR"
                    : cc.upd.repoError !== "" ? (cc.upd.repoError.indexOf("pacman-contrib") !== -1 ? dl("pacman-contrib gerekli", "Needs pacman-contrib") : dl("Sayılamadı", "Couldn't count"))
                    : dl("Sistem güncel", "Up to date")
                subColor: k && t === 0 && cc.upd.repoError !== "" ? pal.amber : pal.textDim
                onOpen: cc.showPage("upd")
            }
        }

        // ---------- parlaklık ----------
        Column {
            width: parent.width
            spacing: 6
            Repeater {
                model: cc.displays
                delegate: Item {
                    width: parent.width
                    height: 46
                    NeonGlyph { x: 6; y: 0; width: 16; height: 16; color: pal.sunTop; path: cc.g.sun }
                    Text {
                        x: 28; y: 0
                        width: parent.width - 80
                        text: cc.displays.length > 1 ? dl("Parlaklık · ", "Brightness · ") + modelData.label : dl("Parlaklık", "Brightness")
                        color: pal.text
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        y: 0
                        text: dl("%" + Math.round(sl.shown * 100), Math.round(sl.shown * 100) + "%")
                        color: pal.textDim
                        font.pixelSize: 12
                    }
                    NeonSlider {
                        id: sl
                        x: 4; y: 20
                        width: parent.width - 8
                        value: modelData.cur / modelData.max
                        onPressedChanged: cc.dragging = pressed
                        onMoved: v => cc.setBright(index, v, false)
                        onReleased: v => cc.setBright(index, v, true)
                    }
                }
            }
            Item {
                visible: cc.displays.length === 0
                width: parent.width
                height: visible ? Math.max(40, reasonText.implicitHeight + 24) : 0
                NeonGlyph { x: 6; y: 0; width: 16; height: 16; color: cc.dim; path: cc.g.sun }
                Text {
                    x: 28; y: 0
                    text: dl("Parlaklık", "Brightness")
                    color: pal.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                Text {
                    id: reasonText
                    x: 28; y: 20
                    width: parent.width - 34
                    text: cc.brightLoading ? dl("Monitör soruluyor…", "Asking the monitor…") : cc.brightReason
                    color: cc.brightLoading ? pal.textDim : pal.amber
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                }
            }
        }

        // ---------- hızlı ayarlar ----------
        Flow {
            width: parent.width
            spacing: 8
            QuickTile {
                visible: cc.dnd !== null
                glyph: cc.dnd && cc.dnd.on ? cc.g.bellOff : cc.g.bell
                label: dl("Rahatsız etme", "Do Not Disturb")
                sub: cc.dnd && cc.dnd.on ? dl("Açık", "On") : dl("Kapalı", "Off")
                active: cc.dnd !== null && cc.dnd.on
                accent: pal.violet
                onClicked: cc.dnd.setOn(!cc.dnd.on)
                onRightClicked: { cc.closeRequested(); cc.run("kcmshell6 kcm_notifications"); }
            }
            QuickTile {
                glyph: cc.g.moon
                label: dl("Gece ışığı", "Night Light")
                sub: !cc.nightKnown ? "…" : !cc.nightAvail ? dl("Yok", "N/A") : cc.nightOn ? (cc.nightTemp > 0 ? cc.nightTemp + " K" : dl("Açık", "On")) : dl("Kapalı", "Off")
                active: cc.nightOn
                busy: cc.nightBusy
                available: !cc.nightKnown || cc.nightAvail
                accent: pal.amber
                onClicked: { if (!cc.nightBusy) { cc.nightBusy = true; cc.hint = ""; cc.helper("night", "gece"); } }
                onRightClicked: { cc.closeRequested(); cc.run("kcmshell6 kcm_nightlight"); }
            }
            QuickTile {
                glyph: cc.vol && cc.vol.micMuted ? cc.g.micOff : cc.g.mic
                label: dl("Mikrofon", "Microphone")
                sub: !cc.vol || !cc.vol.micReady ? dl("Yok", "N/A") : cc.vol.micMuted ? dl("Sessiz", "Muted") : dl("Açık", "On")
                active: cc.vol !== null && cc.vol.micReady && !cc.vol.micMuted
                available: cc.vol !== null && cc.vol.micReady
                accent: pal.green
                onClicked: cc.vol.toggleMic()
                onRightClicked: { cc.closeRequested(); cc.run("kcmshell6 kcm_pulseaudio"); }
            }
            QuickTile {
                visible: cc.profile !== "yok"
                glyph: cc.profile === "performance" ? cc.g.rocket : cc.profile === "power-saver" ? cc.g.leaf : cc.g.bolt
                label: dl("Güç", "Power")
                sub: cc.profile === "performance" ? dl("Performans", "Performance") : cc.profile === "power-saver" ? dl("Tasarruf", "Power Saver") : cc.profile === "balanced" ? dl("Dengeli", "Balanced") : "…"
                active: cc.profile === "performance" || cc.profile === "power-saver"
                accent: cc.profile === "power-saver" ? pal.green : pal.hotPink
                onClicked: {
                    var order = ["power-saver", "balanced", "performance"].filter(p => cc.profiles.length === 0 || cc.profiles.indexOf(p) !== -1);
                    var i = order.indexOf(cc.profile);
                    var next = order[(i + 1) % order.length];
                    if (next) { cc.profile = next; cc.helper("prof", "profil " + next); }
                }
            }
            Repeater {
                model: cc.vpns.slice(0, 2)
                delegate: QuickTile {
                    glyph: cc.g.shield
                    label: modelData.type === "wireguard" ? "WireGuard" : "VPN"
                    sub: modelData.name
                    active: modelData.active
                    busy: cc.vpnBusy === modelData.name
                    accent: pal.green
                    onClicked: {
                        if (cc.vpnBusy !== "") return;
                        cc.vpnBusy = modelData.name;
                        cc.exec("vpn", Dil.env(cc.ing) + "bash " + cc.q(cc.script) + " vpn " + (modelData.active ? "down " : "up ") + cc.q(modelData.name));
                    }
                }
            }
            QuickTile {   // Tailscale exit node: tık aç/kapat, sağ tık ülke menüsü
                visible: cc.ts !== null && cc.ts.mode !== "yok"
                glyph: cc.g.shield
                label: "VPN"
                sub: !cc.ts ? "" : cc.ts.busy === "connect" ? dl("Bağlanıyor", "Connecting") : cc.ts.busy === "disconnect" ? dl("Kapanıyor", "Disconnecting")
                    : cc.ts.mode === "acik" && cc.ts.verify === "checking" ? dl("Doğrulanıyor", "Verifying")
                    : cc.ts.mode === "acik" && cc.ts.verify === "fail" ? dl("Doğrulanamadı", "Not verified")
                    : cc.ts.mode === "acik" ? (cc.ts.cityName || dl("Açık", "On")) : cc.ts.mode === "cevrimdisi" ? dl("Çevrimdışı", "Offline")
                    : cc.ts.mode === "giris" ? dl("Giriş gerekli", "Sign-in needed") : cc.ts.mode === "hata" ? dl("Servis yok", "No service") : cc.ts.mode === "" ? "…" : dl("Kapalı", "Off")
                active: cc.ts !== null && cc.ts.mode === "acik"
                busy: cc.ts !== null && cc.ts.busy !== ""
                accent: cc.ts !== null && (cc.ts.mode === "cevrimdisi" || cc.ts.verify === "fail") ? pal.amber : pal.green
                onClicked: cc.ts.toggle()
                onRightClicked: cc.vpnMenu()
            }
            QuickTile {
                glyph: cc.g.shot
                label: dl("Görüntü al", "Screenshot")
                sub: dl("Alan seç", "Select area")
                accent: pal.cyan
                onClicked: { cc.closeRequested(); cc.run("sleep 0.4; spectacle -r || spectacle"); }
                onRightClicked: { cc.closeRequested(); cc.run("sleep 0.4; spectacle -f || spectacle"); }
            }
            QuickTile {
                glyph: cc.g.monitor
                label: dl("Ekran", "Display")
                sub: dl("Ayarlar", "Settings")
                accent: pal.cyan
                onClicked: { cc.closeRequested(); cc.run("kcmshell6 kcm_kscreen"); }
            }
        }

        // ---------- tema (v16) ----------
        Rectangle { width: parent.width; height: 1; color: pal.a(pal.violet, 0.35) }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Repeater {
                model: Themes.ORDER
                delegate: Rectangle {
                    id: chip
                    readonly property var th: Themes.get(modelData)
                    readonly property bool on: cc.themeName === modelData
                    width: 86; height: 30; radius: 15
                    color: on ? pal.a(pal.cyan, 0.2) : (chipMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.05))
                    border.width: on ? 1.5 : 1
                    border.color: on ? pal.cyan : pal.a(pal.textDim, 0.35)
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle {   // temanın küçük örneği: zemin + vurgu
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12; height: 12; radius: 6
                            color: chip.th.islandBottom
                            border.width: 2
                            border.color: chip.th.cyan
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: cc.ing && modelData === "cam" ? "Glass" : Themes.LABELS[modelData]
                            color: chip.on ? pal.text : pal.textDim
                            font.pixelSize: 11
                            font.weight: pal.weight
                        }
                    }
                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cc.themePicked(modelData)
                    }
                }
            }
        }

        // ---------- güç ----------
        Rectangle { width: parent.width; height: 1; color: pal.a(pal.violet, 0.35) }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Repeater {
                model: [
                    { act: "lock", text: cc.dl("Kilitle", "Lock"), glyph: cc.g.lock, color: pal.cyan },
                    { act: "sleep", text: cc.dl("Uyku", "Sleep"), glyph: cc.g.sleep, color: pal.violet },
                    { act: "logout", text: cc.dl("Oturum", "Log Out"), glyph: cc.g.logout, color: pal.textDim },
                    { act: "reboot", text: cc.dl("Yeniden", "Restart"), glyph: cc.g.reboot, color: pal.amber },
                    { act: "shutdown", text: cc.dl("Kapat", "Shut Down"), glyph: cc.g.off, color: pal.red }
                ]
                delegate: Item {
                    width: 62; height: 58
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 40; height: 40; radius: 20
                        color: pm.containsMouse ? Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, 0.25) : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1.5
                        border.color: Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, pm.containsMouse ? 1 : 0.5)
                        NeonGlyph { anchors.centerIn: parent; width: 20; height: 20; color: modelData.color; path: modelData.glyph }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 44
                        text: modelData.text
                        color: pal.textDim
                        font.pixelSize: 10
                    }
                    MouseArea {
                        id: pm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { cc.closeRequested(); cc.power(modelData.act); }
                    }
                }
            }
        }
    }

    // ---------- disko topu ----------
    // Yalnız panel açık ve ana sayfadayken ~24 kare/sn döner; kapalıyken zamanlayıcı durur.
    property real discoPhase: 0
    readonly property bool discoLive: cc.disco && cc.shown && cc.page === "main"
    Timer {
        interval: 42
        repeat: true
        running: cc.discoLive
        onTriggered: cc.discoPhase = (cc.discoPhase + (cc.dancing ? 0.0084 : 0.0042)) % 1000
    }
    DiscoLights {
        visible: cc.disco && cc.page === "main"
        anchors.fill: parent
        anchors.margins: 6
        z: 5
        phase: cc.discoPhase
        dancing: cc.dancing
    }
    DiscoBall {
        visible: cc.disco && cc.page === "main"
        z: 6
        width: 42
        x: Math.round((cc.width - width) / 2)
        y: cc.borderWidth - 1
        stringLen: 6
        phase: cc.discoPhase
        dancing: cc.dancing
    }

    // ---------- alt sayfalar ----------
    NetContent {
        id: netPage
        visible: cc.page === "wifi"
        embedded: true
        width: cc.width
        height: cc.height
        wiredConnected: cc.netKind === "wired"
        retroFont: cc.retroFont
        onBack: cc.showPage("main")
        onCloseRequested: cc.closeRequested()
        onOpenSettings: { cc.closeRequested(); cc.run("kcmshell6 kcm_networkmanagement"); }
    }
    ClipPage {   // v21
        id: clipPage
        visible: cc.page === "pano"
        active: cc.page === "pano"
        width: cc.width
        height: cc.height
        retroFont: cc.retroFont
        onBack: cc.showPage("main")
        onCloseRequested: cc.closeRequested()
    }
    UpdatesPage {   // v21
        id: updPage
        visible: cc.page === "upd"
        width: cc.width
        height: cc.height
        backend: cc.upd
        retroFont: cc.retroFont
        onBack: cc.showPage("main")
        onCloseRequested: cc.closeRequested()
        onCopyRequested: t => clipPage.copyText(t)
    }
    BtContent {
        visible: cc.page === "bt"
        width: cc.width
        height: cc.height
        backend: cc.bt
        retroFont: cc.retroFont
        onBack: cc.showPage("main")
        onOpenSettings: { cc.closeRequested(); cc.run("kcmshell6 kcm_bluetooth"); }
        onPairNew: { cc.closeRequested(); cc.run("bluedevil-wizard || kcmshell6 kcm_bluetooth"); }
    }

    Keys.onEscapePressed: cc.page !== "main" ? cc.showPage("main") : cc.closeRequested()
}
