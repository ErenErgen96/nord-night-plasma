import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// v21: bekleyen güncellemeleri sayar (../code/guncelleme.sh). Hiçbir şey kurmaz.
// Açılışta son sayımı önbellekten okur, ~90 sn sonra (önbellek eskiyse) yeniden sayar,
// sonra her "interval" dakikada bir. Kontrol paneli açılınca 10 dakikadan eskiyse yine sayar.
Item {
    id: up
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    property int interval: 60          // dakika
    property var repo: []              // [{ name, old, ver }]
    property var aur: []
    property string helper: ""         // paru, yay ya da ""
    property string repoError: ""
    property string aurError: ""
    property bool locked: false
    property bool checking: false
    property bool updating: false      // Konsole açık
    property double checkedAt: 0       // ms
    property bool known: false
    readonly property int total: repo.length + aur.length

    readonly property string script: Qt.resolvedUrl("../code/guncelleme.sh").toString().replace(/^file:\/\//, "")
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    property int n: 0
    function exec(tag, args) { src.connectSource(Dil.env(ing) + "bash " + q(script) + " " + args + " #" + tag + (n = n % 20 + 1)); }

    function check() {
        if (checking || updating) return;
        checking = true;
        exec("say", "say");
    }
    function checkIfStale(maxAgeMin) {
        if (Date.now() - checkedAt > maxAgeMin * 60000) check();
    }
    function runUpdate() {
        if (updating) return;
        updating = true;
        exec("run", "ac");
    }

    // kernel/sürücü/masaüstü: öne çıkar
    function groupOf(name, isAur) {
        if (isAur) return "aur";
        if (/^linux(-[a-z0-9]+)*$/.test(name) && !/-(headers|docs|firmware.*|api-headers)$/.test(name)
            || /^(nvidia|lib32-nvidia|opencl-nvidia|egl-wayland|mesa|lib32-mesa|vulkan-)/.test(name)
            || /^linux-firmware/.test(name))
            return "kernel";
        if (/^(plasma|kwin|breeze|kscreen|powerdevil|systemsettings|spectacle|dolphin|konsole|xdg-desktop-portal-kde|bluedevil|kpipewire|milou|kinfocenter|discover|polkit-kde|libplasma|kirigami|libkscreen|layer-shell-qt|aurorae|kglobalaccel|kactivitymanagerd|kmenuedit|kwallet|kio|kde|kf6|kconfig|kcoreaddons|ki18n|kxmlgui|kiconthemes|knewstuff|kpackage|ksvg|kcmutils|kded|kdbusaddons|kcrash|kservice|kwindowsystem|knotif|solid|baloo|frameworkintegration|purpose|prison|sonnet|syntax-highlighting|threadweaver|attica|bluez-qt|networkmanager-qt|modemmanager-qt|kauth|kbookmarks|kcodecs|kcompletion|kcontacts|kdeclarative|kdnssd|kdoctools|kfilemetadata|kholidays|kidletime|kimageformats|kitem|kjobwidgets|kparts|kpeople|kplotting|kpty|kquickcharts|krunner|kstatusnotifieritem|ktext|kunitconversion|kuserfeedback|kwayland|kwidgetsaddons|kguiaddons|qqc2-desktop-style|plasma5support|kscreenlocker|kdecoration|libksysguard|ksystemstats|kwrited|oxygen|ocean-sound-theme|print-manager|sddm-kcm|kgamma|karchive|kcolorscheme|kstatusnotifier)/.test(name))
            return "kde";
        if (/^(qt6-|qt5-|pyside6|qt6$)/.test(name)) return "qt";
        return "other";
    }
    readonly property var groups: {
        var g = { kernel: 0, kde: 0, qt: 0, other: 0, aur: aur.length };
        for (var i = 0; i < repo.length; ++i) g[groupOf(repo[i].name, false)]++;
        return g;
    }
    // çekirdek, sürücü ve Plasma'nın ana paketleri: "öne çıkanlar"
    readonly property var highlights: {
        var keys = /^(linux(-cachyos)?(-lts|-bore|-eevdf|-rc|-zen|-hardened)?|nvidia(-open)?(-dkms)?|nvidia-utils|mesa|plasma-workspace|plasma-desktop|kwin|qt6-base|systemd|glibc|pipewire|wayland|linux-firmware|sddm|grub|limine|mkinitcpio|dracut)$/;
        var out = [];
        for (var i = 0; i < repo.length && out.length < 6; ++i)
            if (keys.test(repo[i].name)) out.push(repo[i]);
        return out;
    }

    function parse(out) {
        var r = [], a = [], re = "", ae = "", h = "", lk = false, t = 0, any = false;
        var lines = String(out).split("\n");
        for (var i = 0; i < lines.length; ++i) {
            var f = lines[i].split("|");
            if (f[0] === "BUSY") return false;
            if (f[0] === "H") { h = f[1] || ""; any = true; }
            else if (f[0] === "R" && f.length >= 4) r.push({ name: f[1], old: f[2], ver: f[3], aur: false });
            else if (f[0] === "A" && f.length >= 4) a.push({ name: f[1], old: f[2], ver: f[3], aur: true });
            else if (f[0] === "RX") re = f.slice(1).join("|");
            else if (f[0] === "AX") ae = f.slice(1).join("|");
            else if (f[0] === "L") lk = true;
            else if (f[0] === "T") t = (parseInt(f[1]) || 0) * 1000;
        }
        if (!any) return false;
        repo = r; aur = a; helper = h; repoError = re; aurError = ae; locked = lk;
        checkedAt = t || Date.now();
        known = true;
        return true;
    }

    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var tag = source.slice(source.lastIndexOf(" #") + 2).replace(/[0-9]+$/, "");
            var out = String(data["stdout"] || "");
            if (tag === "cache") {
                if (up.parse(out)) startTimer.interval = Date.now() - up.checkedAt > up.interval * 60000 ? 90000 : 600000;
                startTimer.start();
            } else if (tag === "say") {
                up.checking = false;
                up.parse(out);
            } else if (tag === "run") {
                up.updating = false;
                up.check();     // Konsole kapandı: yeni sayım
            }
        }
    }
    Timer { id: startTimer; interval: 90000; onTriggered: up.checkIfStale(up.interval) }
    Timer {
        interval: Math.max(15, up.interval) * 60000
        repeat: true
        running: true
        onTriggered: up.check()
    }
    Component.onCompleted: exec("cache", "onbellek")
}
