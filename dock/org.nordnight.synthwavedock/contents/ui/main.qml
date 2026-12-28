import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager
import "Themes.js" as Themes
import "Dil.js" as Dil

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var cfg: Plasmoid.configuration
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }
    property Item dockItem: null

    // ---------- tema (v16) ----------
    // Renkler SynthColors'ta; her dosya ayarı (dockTheme) kendisi okur. Burada yalnızca seçim ve menü var.
    SynthColors { id: pal }
    readonly property string themeName: pal.name
    // Not: font.family "" yapılınca Qt eski yazı tipini bırakmıyor; sade temalarda sistemin yazı tipi adı verilir.
    readonly property string themeFont: pal.retro && retroFont.status === FontLoader.Ready ? retroFont.name : Qt.application.font.family
    function setTheme(name) {
        if (Themes.valid(name) && root.cfg.dockTheme !== name)
            root.cfg.dockTheme = name;
    }
    // Sağ tık menüsü (Kroko/simge, şarkı, saat ya da masaüstü düğmesinin üstünde): Tema bölümü
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.dl("Tema: Synthwave", "Theme: Synthwave") + (root.themeName === "synthwave" ? "  ✓" : "")
            icon.name: "color-management"
            onTriggered: root.setTheme("synthwave")
        },
        PlasmaCore.Action {
            text: root.dl("Tema: Cam", "Theme: Glass") + (root.themeName === "cam" ? "  ✓" : "")
            icon.name: "color-management"
            onTriggered: root.setTheme("cam")
        },
        PlasmaCore.Action {
            text: root.dl("Tema: Mono", "Theme: Mono") + (root.themeName === "mono" ? "  ✓" : "")
            icon.name: "color-management"
            onTriggered: root.setTheme("mono")
        },
        PlasmaCore.Action {
            text: root.dl("Tema: Pastel", "Theme: Pastel") + (root.themeName === "pastel" ? "  ✓" : "")
            icon.name: "color-management"
            onTriggered: root.setTheme("pastel")
        }
    ]

    // ---------- dinlenme (performans v1) ----------
    // Dock bir panelde durur: büyütülmüş pencerede de görünür, o yüzden yalnızca etkin pencere
    // tam ekransa (oyun, tam ekran video) ses servisini okumayı ve dansı bırakır.
    PencereGozcusu {
        id: gozcu
        name: "dock"
        onPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical
        screenGeometry: Plasmoid.containment ? Plasmoid.containment.screenGeometry : Qt.rect(0, 0, 0, 0)
    }
    readonly property bool live: !gozcu.paused

    // ---------- şu an çalan ----------
    Loader {
        id: mediaLoader
        source: "MediaBackend.qml"
    }
    readonly property var media: mediaLoader.status === Loader.Ready ? mediaLoader.item : null
    // Oynatıcı şarkı adını göndermeyince, aynı uygulamanın pencere başlığından oku ("Sanatçı - Şarkı").
    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: root.live && root.media !== null && root.media.needsHint
        onTriggered: root.media.hintTitle = root.windowTitleOf(root.media.identity)
    }
    function windowTitleOf(name) {
        var want = String(name || "").toLowerCase();
        if (want === "")
            return "";
        function check(idx) {
            var app = String(tasksModel.data(idx, TaskManager.AbstractTasksModel.AppId) || "") + " "
                    + String(tasksModel.data(idx, TaskManager.AbstractTasksModel.AppName) || "");
            if (app.toLowerCase().indexOf(want) === -1)
                return "";
            var t = String(tasksModel.data(idx, Qt.DisplayRole) || "");
            return t.indexOf(" - ") > 0 ? t : "";
        }
        for (var r = 0; r < tasksModel.count; ++r) {
            var idx = tasksModel.makeModelIndex(r);
            var n = tasksModel.rowCount(idx);
            if (n > 0) {
                for (var c = 0; c < n; ++c) {
                    var t = check(tasksModel.makeModelIndex(r, c));
                    if (t) return t;
                }
            } else {
                var t2 = check(idx);
                if (t2) return t2;
            }
        }
        return "";
    }
    readonly property bool mediaPlaying: media ? media.playing : false

    // ---------- ses servisi ----------
    AudioFeed {
        id: audio
        url: root.live ? root.cfg.audioUrl : ""
        fast: root.musicOn
        onBeatHit: root.beatNo++
        onSampled: bass => { if (root.musicOn) dropDetector.feed(bass); }
    }

    // ---------- drop anı: Kroko bir hareket yapar (hologramdaki konfetiyle aynı mantık) ----------
    DropDetector {
        id: dropDetector
        enabled: root.cfg.dropMoves && root.cfg.showMascot && pal.mascot
        ratio: Math.max(1.1, Number(root.cfg.dropRatio) || 1.8)
        minBass: Math.max(0, Math.min(100, root.cfg.dropMinBass)) / 100
        cooldownSec: Math.max(3, root.cfg.dropCooldown)
        onDrop: strength => { if (root.dockItem) root.dockItem.drop(strength); }
    }
    readonly property bool musicOn: root.live && (mediaPlaying || (audio.online && audio.level > 0.04))
    // basın küçük oynamaları (çene, güneş) için yeni kare çizdirmesin: 0,05'lik adımlar gözle ayırt edilmez
    readonly property real bassStep: Math.round(audio.bass * 20) / 20

    property int beatNo: 0
    property double lastBeatClock: 0
    onBeatNoChanged: {
        var t = Date.now();
        if (lastBeatClock > 0) {
            var d = t - lastBeatClock;
            if (d > 250 && d < 1100)
                beatMs = Math.round(beatMs * 0.7 + d * 0.3);
        }
        lastBeatClock = t;
    }
    property int beatMs: 480

    // Servis yoksa ya da vuruş gelmiyorsa Kroko yine de ~120 BPM'le dans etsin.
    Timer {
        interval: 500
        repeat: true
        running: root.musicOn
        onTriggered: {
            if (!audio.online || Date.now() - audio.lastBeatAt > 2500)
                root.beatNo++;
        }
    }

    // ---------- VPN ----------
    property int vpnState: -1
    P5Support.DataSource {
        id: vpnSource
        engine: "executable"
        interval: Math.max(3, root.cfg.vpnInterval) * 1000
        connectedSources: root.cfg.showVpn && root.cfg.vpnCommand ? [root.cfg.vpnCommand] : []
        onNewData: (sourceName, data) => {
            var out = String(data.stdout || "").trim().toLowerCase();
            if (out.indexOf("on") === 0 || out === "1" || out === "true")
                root.vpnState = 1;
            else if (out.length > 0)
                root.vpnState = 0;
        }
    }

    // ---------- Tailscale exit node (v15) ----------
    // VPN yazısı: sol tık otomatik bağlan / kapat, orta tık favori, sağ tık ülke-şehir menüsü.
    Loader {
        id: tsLoader
        active: root.cfg.showVpn && root.cfg.tailscaleVpn
        source: "TailscaleBackend.qml"
        onLoaded: {
            item.interval = Qt.binding(() => root.cfg.vpnInterval);
            item.favorite = Qt.binding(() => root.cfg.vpnFavorite || "");
            item.mullvadVerify = Qt.binding(() => root.cfg.vpnMullvadVerify === true);
            item.lanAccess = Qt.binding(() => root.cfg.vpnLanAccess);
        }
    }
    readonly property var ts: tsLoader.status === Loader.Ready ? tsLoader.item : null
    readonly property string favoriteName: root.cfg.vpnFavorite ? ((root.ts ? root.ts.labelOfHost(root.cfg.vpnFavorite) : "") || root.dl("Favori", "Favorite")) : ""
    Loader {
        id: vpnPopupLoader
        active: root.ts !== null
        source: "VpnPopup.qml"
        onLoaded: {
            item.location = Plasmoid.location;
            item.content.backend = Qt.binding(() => root.ts);
            item.content.favoriteName = Qt.binding(() => root.favoriteName);
            item.content.retroFont = Qt.binding(() => root.themeFont);
        }
    }
    readonly property var vpnPopup: vpnPopupLoader.status === Loader.Ready ? vpnPopupLoader.item : null
    function openVpnMenu(item) {
        if (!root.vpnPopup) return;
        if (root.controlPopup && root.controlPopup.visible) root.controlPopup.visible = false;
        root.vpnPopup.toggle(item || (root.dockItem ? root.dockItem.vpnAnchor : root));
    }

    // ---------- kısayollar: başlat menüsü ve masaüstünü göster ----------
    // Plasma'nın kendi genel kısayollarını D-Bus üzerinden tetikler; sistemde hiçbir şeyi değiştirmez.
    P5Support.DataSource {
        id: runner
        property int n: 0
        engine: "executable"
        connectedSources: []
        onNewData: sourceName => disconnectSource(sourceName)
    }
    function invokeShortcut(component, action) {
        root.run("dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/" + component
                + " org.kde.kglobalaccel.Component.invokeShortcut string:'" + action + "'");
    }
    function openLauncher() {
        invokeShortcut("plasmashell", "activate application launcher");
    }
    function showDesktop() {
        invokeShortcut("kwin", "Show Desktop");
    }

    function run(cmd) {
        runner.connectSource(cmd + " #" + (runner.n = runner.n % 20 + 1));
    }

    // ---------- ekran görüntüsü (v18) ----------
    // ../code/ekran.sh, Spectacle'ı arka planda çalıştırır: pencere ve bildirim yok,
    // görüntü Spectacle'ın kayıt klasörüne gider ve panoya kopyalanır.
    property string shotState: ""      // "", "busy", "ok", "fail"
    property string shotInfo: ""
    readonly property string shotScript: Qt.resolvedUrl("../code/ekran.sh").toString().replace(/^file:\/\//, "")
    P5Support.DataSource {
        id: shotSource
        property int n: 0
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            if (sourceName.indexOf(" klasor ") !== -1)
                return;
            var lines = String(data.stdout || "").trim().split("\n");
            var p = lines[lines.length - 1].split("|");
            if (p[0] === "OK") {
                root.shotInfo = String(p[1] || "").replace(/^.*\//, "") + (p[2] ? root.dl(" (panoda)", " (copied)") : "");
                root.shotState = "ok";
                shotReset.interval = 1600;
            } else if (p[0] === "IPTAL") {
                root.shotState = "";
                return;
            } else {
                root.shotInfo = p[1] || String(data.stderr || "").trim().split("\n")[0] || root.dl("bilinmeyen hata", "unknown error");
                root.shotState = "fail";
                shotReset.interval = 3000;
                console.warn("SynthwaveDock ekran görüntüsü: " + root.shotInfo);
            }
            shotReset.restart();
        }
    }
    Timer { id: shotReset; interval: 1600; onTriggered: if (root.shotState !== "busy") root.shotState = "" }
    // donmuş kalmasın diye: Spectacle bir sebeple hiç dönmezse
    Timer { id: shotGuard; interval: 200000; onTriggered: if (root.shotState === "busy") root.shotState = "" }
    function takeShot(mode) {
        if (mode !== "klasor") {
            if (root.shotState === "busy")
                return;
            root.shotState = "busy";
            shotGuard.restart();
        }
        shotSource.connectSource(Dil.env(root.ing) + "bash '" + root.shotScript.replace(/'/g, "'\\''") + "' " + mode + " #" + (shotSource.n = shotSource.n % 20 + 1));
    }

    // ---------- Kroko'nun uygulama menüsü ----------
    // Uygulama listesi: .desktop dosyalarından (AppsBackend.qml, ../code/apps.sh)
    Loader {
        id: appsLoader
        active: root.cfg.ownMenu
        source: "AppsBackend.qml"
    }
    readonly property var appsBackend: appsLoader.status === Loader.Ready ? appsLoader.item : null
    Loader { id: userLoader; active: root.cfg.ownMenu; source: "UserName.qml" }
    Loader {
        id: menuLoader
        active: root.cfg.ownMenu
        source: "MenuPopup.qml"
        onLoaded: {
            item.location = Plasmoid.location;
            var c = item.content;
            c.apps = Qt.binding(() => root.appsBackend ? root.appsBackend.apps : []);
            c.loading = Qt.binding(() => appsLoader.status === Loader.Loading || (root.appsBackend !== null && !root.appsBackend.ready && !root.appsBackend.failed));
            c.favorites = Qt.binding(() => root.favorites);
            c.userName = Qt.binding(() => userLoader.status === Loader.Ready ? userLoader.item.firstName : "");
            c.retroFont = Qt.binding(() => root.themeFont);
            c.dancing = Qt.binding(() => root.musicOn);
            c.beatNo = Qt.binding(() => root.beatNo);
            c.beatMs = Qt.binding(() => root.beatMs);
            c.bass = Qt.binding(() => root.bassStep);
        }
    }
    readonly property var menuPopup: menuLoader.status === Loader.Ready ? menuLoader.item : null

    // gözdeler: en çok açtıkların, yer kalırsa dock'a sabitlediklerin
    readonly property var favorites: {
        var list = root.appsBackend ? root.appsBackend.apps : [];
        if (list.length === 0)
            return [];
        var byKey = {};
        for (var i = 0; i < list.length; ++i)
            byKey[list[i].key] = list[i];
        var usage = (root.cfg.menuUsage || []).map(s => { var p = String(s).split("|"); return { n: parseInt(p[0]) || 0, key: p[1] }; });
        usage.sort((a, b) => b.n - a.n);
        var out = [], seen = {};
        function add(key) {
            if (out.length < 8 && byKey[key] && !seen[key]) { seen[key] = true; out.push(byKey[key]); }
        }
        usage.forEach(u => add(u.key));
        (root.cfg.launchers || []).forEach(l => add(String(l).replace(/^applications:/, "").replace(/^.*\//, "")));
        return out;
    }

    function toggleMenu(anchorItem) {
        if (!root.menuPopup)
            return;
        if (!root.menuPopup.visible && root.appsBackend)
            root.appsBackend.refreshIfOld();
        root.menuPopup.toggle(anchorItem);
    }
    function launchApp(app) {
        if (!root.appsBackend || !app)
            return;
        root.appsBackend.launch(app);
        var usage = (root.cfg.menuUsage || []).slice();
        var found = false;
        for (var i = 0; i < usage.length; ++i) {
            var p = String(usage[i]).split("|");
            if (p[1] === app.key) { usage[i] = ((parseInt(p[0]) || 0) + 1) + "|" + app.key; found = true; break; }
        }
        if (!found)
            usage.push("1|" + app.key);
        if (usage.length > 40) {
            usage.sort((a, b) => parseInt(b) - parseInt(a));
            usage = usage.slice(0, 40);
        }
        root.cfg.menuUsage = usage;
        if (root.menuPopup)
            root.menuPopup.visible = false;
    }
    function powerAction(act) {
        var prompt = "dbus-send --session --print-reply --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.";
        var ksm = "dbus-send --session --print-reply --type=method_call --dest=org.kde.ksmserver /KSMServer org.kde.KSMServerInterface.logout int32:1 ";
        var cmds = {
            lock: "dbus-send --session --print-reply --type=method_call --dest=org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver.Lock || loginctl lock-session",
            sleep: "systemctl suspend",
            logout: prompt + "promptLogout || " + ksm + "int32:0 int32:0",
            reboot: prompt + "promptReboot || " + ksm + "int32:1 int32:0",
            shutdown: prompt + "promptShutDown || " + ksm + "int32:2 int32:0"
        };
        if (root.menuPopup)
            root.menuPopup.visible = false;
        if (cmds[act])
            root.run(cmds[act]);
    }
    function askRunner(text) {
        var q = String(text).replace(/'/g, "’").replace(/[\r\n]/g, " ");
        if (root.menuPopup)
            root.menuPopup.visible = false;
        root.run("dbus-send --session --type=method_call --dest=org.kde.krunner /App org.kde.krunner.App.query string:'" + q + "'");
    }
    // Meta tuşu ve uygulamanın genel kısayolu (ör. Alt+F1) applet'i "aktive" eder.
    // metadata'daki X-Plasma-Provides: org.kde.plasma.launchermenu sayesinde
    // Plasma, Meta'ya basılınca bu dock'u başlatıcı olarak bulur.
    Component.onCompleted: {
        if ("activationTogglesExpanded" in root)
            root.activationTogglesExpanded = false;
    }
    Connections {
        target: Plasmoid
        function onActivated() {
            var a = root.dockItem ? root.dockItem.menuAnchor : null;
            root.toggleMenu(a || root);
        }
    }
    Connections {
        target: root.menuPopup ? root.menuPopup.content : null
        function onLaunch(app) { root.launchApp(app); }
        function onPower(act) { root.powerAction(act); }
        function onAskRunner(text) { root.askRunner(text); }
    }

    // ---------- ses, ağ, bluetooth ----------
    // Her biri ayrı yüklenir; biri sistemde yoksa diğerleri yine çalışır.
    Loader { id: volLoader; source: root.cfg.showSystem ? "VolumeBackend.qml" : "" }
    Loader { id: netLoader; source: root.cfg.showSystem ? "NetworkBackend.qml" : "" }
    Loader { id: btLoader; source: root.cfg.showSystem ? "BluetoothBackend.qml" : "" }
    readonly property var vol: volLoader.status === Loader.Ready ? volLoader.item : null
    readonly property var net: netLoader.status === Loader.Ready ? netLoader.item : null
    readonly property var bt: btLoader.status === Loader.Ready ? btLoader.item : null

    readonly property string netKind: {
        if (!net)
            return "unknown";
        var i = net.iconName;
        if (i.indexOf("wired") !== -1 && i.indexOf("disconnected") === -1)
            return "wired";
        if (i.indexOf("wireless") !== -1 && i.indexOf("disconnected") === -1 && i.indexOf("offline") === -1)
            return "wifi";
        if ((i.indexOf("vpn") !== -1 || i.indexOf("mobile") !== -1) && net.activeText !== "")
            return "wifi";
        if (!net.wifiOn)
            return "off";
        return "none";
    }
    readonly property int netStrength: {
        if (!net)
            return 0;
        var i = net.iconName;
        if (i.indexOf("100") !== -1 || i.indexOf("excellent") !== -1) return 4;
        if (i.indexOf("80") !== -1 || i.indexOf("75") !== -1 || i.indexOf("good") !== -1) return 3;
        if (i.indexOf("60") !== -1 || i.indexOf("50") !== -1 || i.indexOf("ok") !== -1) return 2;
        if (i.indexOf("40") !== -1 || i.indexOf("25") !== -1 || i.indexOf("20") !== -1 || i.indexOf("weak") !== -1) return 1;
        return root.netKind === "wifi" ? 1 : 0;
    }
    readonly property int btState: !bt || !bt.present ? -1 : !bt.on ? 0 : bt.connectedCount > 0 ? 2 : 1

    // ---------- bildirimler ----------
    // Servisi ve baloncukları Plasma'nın "Bildirimler" öğesi çalıştırır; zil yalnızca okur.
    Loader {
        id: notifLoader
        active: root.cfg.showBell
        source: "NotifBackend.qml"
        onLoaded: item.lastSeen = Qt.binding(() => parseFloat(root.cfg.notifLastSeen) || 0)
    }
    readonly property var notif: notifLoader.status === Loader.Ready ? notifLoader.item : null
    Loader {
        id: notifPopupLoader
        active: root.notif !== null
        source: "NotifPopup.qml"
        onLoaded: {
            item.location = Plasmoid.location;
            item.content.backend = Qt.binding(() => root.notif);
            item.content.retroFont = Qt.binding(() => root.themeFont);
        }
    }
    readonly property var notifPopup: notifPopupLoader.status === Loader.Ready ? notifPopupLoader.item : null
    Connections {
        target: root.notifPopup
        function onOpened() { root.cfg.notifLastSeen = String(Date.now()); }
    }
    Connections {
        target: root.notifPopup ? root.notifPopup.content : null
        function onOpenSettings() {
            root.notifPopup.visible = false;
            root.run("kcmshell6 kcm_notifications");
        }
    }

    // ---------- açılır pencereler: ağ, ses, bluetooth ----------
    // Kroko menüsüyle aynı yöntem (PlasmaCore.Dialog); Plasma'nın küçük menüleri panelde açılmıyordu.
    Loader {
        id: netPopupLoader
        active: root.cfg.showSystem
        source: "NetPopup.qml"
        onLoaded: {
            item.location = Plasmoid.location;
            item.content.wiredConnected = Qt.binding(() => root.netKind === "wired");
            item.content.retroFont = Qt.binding(() => root.themeFont);
        }
    }
    readonly property var netPopup: netPopupLoader.status === Loader.Ready ? netPopupLoader.item : null
    Connections {
        target: root.netPopup ? root.netPopup.content : null
        function onOpenSettings() {
            root.netPopup.visible = false;
            root.run("kcmshell6 kcm_networkmanagement");
        }
    }
    Loader {
        id: quickLoader
        active: root.cfg.showSystem
        source: "QuickPopup.qml"
        onLoaded: {
            item.location = Plasmoid.location;
            item.content.retroFont = Qt.binding(() => root.themeFont);
        }
    }
    readonly property var quickPopup: quickLoader.status === Loader.Ready ? quickLoader.item : null
    Connections {
        target: root.quickPopup ? root.quickPopup.content : null
        function onTriggered(id) {
            if (id === "mute" && root.vol) root.vol.toggleMute();
            else if (id === "soundSettings") root.run("kcmshell6 kcm_pulseaudio");
            else if (id === "bt" && root.bt) root.bt.setOn(root.btState === 0);
            else if (id === "btSettings") root.run("kcmshell6 kcm_bluetooth");
        }
    }
    readonly property string gSpeaker: "M4 9 L8 9 L13 5 L13 19 L8 15 L4 15 Z M16.5 9 C18 10.5 18 13.5 16.5 15"
    readonly property string gMute: "M4 9 L8 9 L13 5 L13 19 L8 15 L4 15 Z M16 9 L21 15 M21 9 L16 15"
    readonly property string gGear: "M12 8.5 A3.5 3.5 0 1 0 12 15.5 A3.5 3.5 0 1 0 12 8.5 Z M12 2 L12 5 M12 19 L12 22 M2 12 L5 12 M19 12 L22 12 M4.9 4.9 L7 7 M17 17 L19.1 19.1 M4.9 19.1 L7 17 M17 7 L19.1 4.9"
    readonly property string gBt: "M7 7 L17 17 L12 22 L12 2 L17 7 L7 17"
    function openVolMenu(item) {
        if (!root.quickPopup) return;
        var c = root.quickPopup.content;
        c.title = root.dl("SES", "SOUND");
        c.entries = [
            { id: "mute", text: root.vol && root.vol.muted ? root.dl("Sesi aç", "Unmute") : root.dl("Sessize al", "Mute"), glyph: root.vol && root.vol.muted ? root.gSpeaker : root.gMute },
            { id: "soundSettings", text: root.dl("Ses ayarları", "Sound settings"), glyph: root.gGear }
        ];
        root.quickPopup.toggle(item, "vol");
    }
    function openBtMenu(item) {
        if (!root.quickPopup) return;
        var c = root.quickPopup.content;
        c.title = "BLUETOOTH";
        var list = [];
        if (root.btState >= 0)
            list.push({ id: "bt", text: root.btState > 0 ? root.dl("Bluetooth'u kapat", "Turn off Bluetooth") : root.dl("Bluetooth'u aç", "Turn on Bluetooth"), glyph: root.gBt });
        list.push({ id: "btSettings", text: root.dl("Cihazlar ve ayarlar", "Devices and settings"), glyph: root.gGear });
        c.entries = list;
        root.quickPopup.toggle(item, "bt");
    }
    // ---------- kontrol paneli (dişli) ----------
    // Wi-Fi, Bluetooth, anlık ağ hızı, parlaklık, gece ışığı, rahatsız etme, mikrofon, güç profili...
    // Kapalıyken iş yapmaz; zamanlayıcıları yalnız açıkken çalışır.
    readonly property bool controlOn: root.cfg.showSystem && root.cfg.showControl
    Loader { id: dndLoader; active: root.controlOn; source: "DndBackend.qml" }
    // v21: güncelleme sayacı (saatte bir hafif sayım; hiçbir şey kurmaz)
    Loader {
        id: updLoader
        active: root.controlOn && root.cfg.showUpdates
        source: "UpdatesBackend.qml"
        onLoaded: item.interval = Qt.binding(() => Math.max(15, root.cfg.updateInterval))
    }
    readonly property var upd: updLoader.status === Loader.Ready ? updLoader.item : null
    Loader {
        id: controlLoader
        active: root.controlOn
        source: "ControlPopup.qml"
        onLoaded: {
            item.location = Plasmoid.location;
            var c = item.content;
            c.net = Qt.binding(() => root.net);
            c.bt = Qt.binding(() => root.bt);
            c.vol = Qt.binding(() => root.vol);
            c.dnd = Qt.binding(() => dndLoader.status === Loader.Ready ? dndLoader.item : null);
            c.netKind = Qt.binding(() => root.netKind);
            c.netStrength = Qt.binding(() => root.netStrength);
            c.retroFont = Qt.binding(() => root.themeFont);
            c.disco = Qt.binding(() => root.cfg.discoBall && pal.motion);
            c.themeName = Qt.binding(() => root.themeName);
            c.dancing = Qt.binding(() => root.musicOn);
            c.ts = Qt.binding(() => root.ts);
            c.upd = Qt.binding(() => root.upd);
            c.showClip = Qt.binding(() => root.cfg.showClipboard);
        }
    }
    readonly property var controlPopup: controlLoader.status === Loader.Ready ? controlLoader.item : null
    Connections {
        target: root.controlPopup ? root.controlPopup.content : null
        function onRun(cmd) { root.run(cmd); }
        function onPower(act) { root.powerAction(act); }
        function onVpnMenu() { root.openVpnMenu(null); }
        function onThemePicked(name) { root.setTheme(name); }
    }

    function openMenu(menu, item) {
        menu.visualParent = item;
        menu.openRelative();
    }

    // ---------- görev listesi ----------
    TaskManager.VirtualDesktopInfo { id: virtualDesktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }

    TaskManager.TasksModel {
        id: tasksModel
        sortMode: TaskManager.TasksModel.SortManual
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        separateLaunchers: false
        launchInPlace: true
        filterByVirtualDesktop: root.cfg.onlyCurrentDesktop
        filterByScreen: root.cfg.onlyCurrentScreen
        filterByActivity: true
        virtualDesktop: virtualDesktopInfo.currentDesktop
        activity: activityInfo.currentActivity
        screenGeometry: Plasmoid.containment ? Plasmoid.containment.screenGeometry : Qt.rect(0, 0, 0, 0)

        property bool ready: false
        onLauncherListChanged: {
            if (ready)
                root.cfg.launchers = launcherList;
        }
        Component.onCompleted: {
            launcherList = root.cfg.launchers;
            ready = true;
        }
    }

    function isGroup(idx) {
        return tasksModel.data(idx, TaskManager.AbstractTasksModel.IsGroupParent) === true;
    }

    function activateTask(row) {
        var idx = tasksModel.makeModelIndex(row);
        if (isGroup(idx)) {
            // grup: pencereler arasında sırayla dolaş
            var n = tasksModel.rowCount(idx);
            var active = -1;
            for (var i = 0; i < n; ++i) {
                if (tasksModel.data(tasksModel.makeModelIndex(row, i), TaskManager.AbstractTasksModel.IsActive) === true) {
                    active = i;
                    break;
                }
            }
            tasksModel.requestActivate(tasksModel.makeModelIndex(row, (active + 1) % n));
            return;
        }
        var isLauncher = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsLauncher) === true;
        var isActive = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsActive) === true;
        if (!isLauncher && isActive)
            tasksModel.requestToggleMinimized(idx);
        else
            tasksModel.requestActivate(idx);
    }

    PlasmaExtras.Menu {
        id: taskMenu
        property int row: -1
        property string url: ""
        property bool pinned: false
        property bool launcherOnly: false

        PlasmaExtras.MenuItem {
            text: root.dl("Yeni pencere", "New window")
            icon: "window-new"
            onClicked: tasksModel.requestNewInstance(tasksModel.makeModelIndex(taskMenu.row))
        }
        PlasmaExtras.MenuItem {
            text: taskMenu.pinned ? root.dl("Dock'tan sök", "Unpin from Dock") : root.dl("Dock'a sabitle", "Pin to Dock")
            icon: taskMenu.pinned ? "window-unpin" : "window-pin"
            visible: taskMenu.url !== ""
            onClicked: {
                if (taskMenu.pinned)
                    tasksModel.requestRemoveLauncher(taskMenu.url);
                else
                    tasksModel.requestAddLauncher(taskMenu.url);
            }
        }
        PlasmaExtras.MenuItem {
            text: root.dl("Kapat", "Close")
            icon: "window-close"
            visible: !taskMenu.launcherOnly
            onClicked: tasksModel.requestClose(tasksModel.makeModelIndex(taskMenu.row))
        }
    }

    function openTaskMenu(row, item) {
        var idx = tasksModel.makeModelIndex(row);
        var u = tasksModel.data(idx, TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon);
        taskMenu.row = row;
        taskMenu.url = u ? u.toString() : "";
        taskMenu.pinned = taskMenu.url !== "" && tasksModel.launcherPosition(taskMenu.url) !== -1;
        taskMenu.launcherOnly = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsLauncher) === true;
        taskMenu.visualParent = item;
        taskMenu.openRelative();
    }

    FontLoader {
        id: retroFont
        source: Qt.resolvedUrl("../fonts/Audiowide-Regular.ttf")
    }

    // ---------- görünüm ----------
    fullRepresentation: Item {
        id: dockArea
        readonly property real islandH: Math.max(24, height - 2)

        Layout.minimumWidth: dock.implicitWidth
        Layout.preferredWidth: dock.implicitWidth
        Layout.maximumWidth: dock.implicitWidth
        Layout.fillHeight: true

        Dock {
            id: dock
            anchors.centerIn: parent
            Component.onCompleted: root.dockItem = dock
            height: dockArea.islandH
            fillOpacity: root.cfg.islandOpacity / 100
            clockFont: root.themeFont

            showMascot: root.cfg.showMascot
            showNowPlaying: root.cfg.showNowPlaying && root.media !== null && root.media.hasPlayer
            showEqualizer: root.cfg.showEqualizer && audio.online
            showApps: root.cfg.showApps
            showVpn: root.cfg.showVpn
            showClock: root.cfg.showClock
            showDesktopButton: root.cfg.showDesktopButton
            showSystem: root.cfg.showSystem
            showBell: root.notif !== null
            bellUnread: root.notif ? root.notif.unread : 0
            bellTotal: root.notif ? root.notif.total : 0

            volumeKnown: root.vol !== null && root.vol.ready
            volume: root.vol ? root.vol.level : 0
            muted: root.vol ? root.vol.muted : false
            soundDevice: root.vol ? root.vol.deviceName : ""
            netKind: root.netKind
            netStrength: root.netStrength
            netBusy: root.net ? root.net.connecting : false
            netText: root.net ? root.net.activeText : ""
            btState: root.btState
            btCount: root.bt ? root.bt.connectedCount : 0
            btText: root.bt ? root.bt.connectedNames.join(", ") : ""
            showGear: root.controlOn
            showNetCells: root.cfg.netInDock || !root.controlOn
            gearOpen: root.controlPopup !== null && root.controlPopup.visible
            gearAlert: root.net !== null && (root.netKind === "none" || root.netKind === "off")
            gearBadge: root.upd && root.cfg.updateBadge ? root.upd.total : 0
            showShot: root.cfg.showShot
            shotState: root.shotState
            shotInfo: root.shotInfo
            onShotFull: root.takeShot("tam")
            onShotRegion: root.takeShot("alan")
            onShotFolder: root.takeShot("klasor")

            dancing: root.musicOn
            beatNo: root.beatNo
            beatMs: root.beatMs
            bass: root.bassStep
            levels: audio.bands
            frozen: !root.live

            title: root.media ? root.media.title : ""
            artist: root.media ? root.media.artist : ""
            artUrl: root.media ? root.media.artUrl : ""
            playerName: root.media ? root.media.identity : ""
            playing: root.mediaPlaying

            appsModel: tasksModel
            vpnState: root.vpnState
            tsMode: root.ts ? root.ts.mode : ""
            tsBusy: root.ts ? root.ts.busy : ""
            tsTarget: root.ts ? root.ts.busyTarget : ""
            tsCity: root.ts ? root.ts.cityName : ""
            tsCountry: root.ts ? root.ts.countryName : ""
            tsError: root.ts ? root.ts.error : ""
            tsVerify: root.ts ? root.ts.verify : ""
            tsVerifyCity: root.ts ? root.ts.verifyCity : ""
            favoriteName: root.favoriteName
            onVpnClicked: root.ts && root.ts.toggle()
            onVpnFavorite: root.ts && root.ts.connectFavorite()
            onVpnMenu: item => root.openVpnMenu(item)

            onPrevious: root.media && root.media.previous()
            onPlayPause: root.media && root.media.playPause()
            onNext: root.media && root.media.next()
            onRaise: root.media && root.media.raise()
            onActivateApp: row => root.activateTask(row)
            onNewInstance: row => tasksModel.requestNewInstance(tasksModel.makeModelIndex(row))
            onAppMenu: (row, item) => root.openTaskMenu(row, item)
            onLauncherRequested: item => root.toggleMenu(item)
            onShowDesktop: root.showDesktop()
            onVolumeToggle: root.vol && root.vol.toggleMute()
            onVolumeStep: dir => root.vol && root.vol.step(dir)
            onVolumeMenu: item => root.openVolMenu(item)
            onNetMenu: item => { if (root.netPopup) root.netPopup.toggle(item); }
            onBtToggle: root.bt && root.bt.setOn(root.btState === 0)
            onBtMenu: item => root.openBtMenu(item)
            onControlPanel: item => { if (root.controlPopup) root.controlPopup.toggle(item); }
            onBellClicked: item => { if (root.notifPopup) root.notifPopup.toggle(item); }
        }

        // v17: adacıkların yeri duvar kağıdına (Nord Gece'deki sincap üstlerinde gezsin)
        KonumYazici {
            dock: root.dockItem
            ekran: Plasmoid.containment ? Plasmoid.containment.screenGeometry : Qt.rect(0, 0, 0, 0)
            tema: root.themeName
            calistir: function (cmd) { root.run(cmd); }
        }
    }
}
