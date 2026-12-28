import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Wi-Fi penceresi: çevredeki ağlar, bağlan / bağlantıyı kes, Wi-Fi aç/kapat.
// NetworkManager'ın kendi komut satırı aracı nmcli ile çalışır. Şifre gereken yeni bir ağda
// NetworkManager, Plasma'nın şifre penceresini kendisi açar; şifre buradan geçmez.
Island {
    id: net

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property bool wiredConnected: false
    property string retroFont: ""
    property bool embedded: false     // kontrol panelinin içinde: arka plan yok, geri düğmesi var
    signal closeRequested()
    signal openSettings()
    signal back()
    bare: embedded

    width: 380
    height: 470
    radius: 22
    borderWidth: 2
    pad: 0
    fillOpacity: 0.95

    SynthColors { id: pal }

    property var networks: []        // [{ ssid, signal, secure, active }]
    property bool wifiOn: true
    property bool scanning: false
    property bool noTool: false
    property string busySsid: ""
    property string message: ""
    property string lastError: ""    // nmcli'nin son hata satırı, teşhis için
    property bool listedOnce: false
    property bool shown: false

    // ---------- komutlar ----------
    property int n: 0
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function exec(tag, cmd) { src.connectSource(cmd + " #" + tag + (net.n = net.n % 20 + 1)); }

    function opened() {
        shown = true;
        message = "";
        exec("radio", "nmcli -t radio wifi");
        net.loadList();
        rescan();
        refreshTimer.restart();
        rescanTimer.restart();
    }
    function closed() {
        shown = false;
        refreshTimer.stop();
        rescanTimer.stop();
    }
    // Tarama ayrı istenir; liste her zaman önbellekten okunur. Böylece "zaten taranıyor"
    // hatası listeyi boşaltmaz.
    function rescan() {
        exec("rescan", "nmcli device wifi rescan");
    }
    function loadList() {
        scanning = true;
        var base = "LC_ALL=C nmcli -t -e yes -f IN-USE,SIGNAL,SECURITY,SSID device wifi list";
        // eski nmcli --rescan bilmiyorsa düz komuta düşer
        exec("list", base + " --rescan no 2>/dev/null || " + base);
    }
    function connectTo(w) {
        busySsid = w.ssid;
        message = "";
        exec("up", "nmcli connection up id " + q(w.ssid) + " 2>/dev/null || nmcli device wifi connect " + q(w.ssid));
    }
    function disconnectFrom(w) {
        busySsid = w.ssid;
        message = "";
        exec("down", "nmcli connection down id " + q(w.ssid));
    }
    function setWifi(on) {
        wifiOn = on;
        exec("toggle", "nmcli radio wifi " + (on ? "on" : "off"));
    }

    // "*:78:WPA2:Ev\:Ağı" satırlarını ayrıştır; SSID'deki \: ve \\ kaçışlarını çöz
    function parse(text) {
        var best = {};
        var lines = String(text).split("\n");
        for (var i = 0; i < lines.length; ++i) {
            var l = lines[i];
            var a = l.indexOf(":"), b = l.indexOf(":", a + 1), c = l.indexOf(":", b + 1);
            if (a < 0 || b < 0 || c < 0)
                continue;
            var ssid = l.slice(c + 1).replace(/\\(.)/g, "$1");
            if (ssid === "")
                continue;
            var w = { ssid: ssid, active: l.slice(0, a).trim() === "*", signal: parseInt(l.slice(a + 1, b)) || 0,
                      secure: l.slice(b + 1, c).trim() !== "" && l.slice(b + 1, c).trim() !== "--" };
            var old = best[ssid];
            if (!old || w.active || (!old.active && w.signal > old.signal))
                best[ssid] = w;
        }
        var out = Object.keys(best).map(k => best[k]);
        out.sort((x, y) => (y.active - x.active) || (y.signal - x.signal));
        return out;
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
            var err = String(data["stderr"] || "");
            if (code === 127 || err.indexOf("not found") !== -1 && err.indexOf("nmcli") !== -1) {
                net.noTool = true;
                net.scanning = false;
                return;
            }
            if (tag === "list") {
                var found = net.parse(out);
                if (found.length > 0) {
                    net.networks = found;
                    net.listedOnce = true;
                    net.lastError = "";
                } else {
                    // boş ya da hatalı çıktıda eldeki listeyi silme, nedenini göster
                    var e = err.trim().split("\n")[0];
                    net.lastError = e !== "" ? e : code !== 0 ? net.dl("nmcli çıkış kodu ", "nmcli exit code ") + code
                        : out.trim() === "" ? net.dl("nmcli boş döndü", "nmcli returned nothing") : net.dl("çıktı çözülemedi: ", "couldn't parse output: ") + out.trim().split("\n")[0].slice(0, 60);
                }
                net.scanning = false;
            } else if (tag === "radio") {
                net.wifiOn = out.trim() !== "disabled";
            } else if (tag === "rescan") {
                delayed.restart();
                delayed2.restart();
            } else if (tag === "up" || tag === "down") {
                if (code !== 0 && tag === "up")
                    net.message = net.dl("“" + net.busySsid + "” ağına bağlanamadım. Şifre penceresi çıkmadıysa ağ ayarlarından dene.",
                                        "Couldn't connect to “" + net.busySsid + "”. If no password prompt appeared, try Network Settings.");
                net.busySsid = "";
                net.loadList();
            } else if (tag === "toggle") {
                delayed.restart();
            }
        }
    }
    Timer { id: delayed; interval: 2500; onTriggered: net.loadList() }
    Timer { id: delayed2; interval: 6000; onTriggered: net.loadList() }
    // pencere açıkken yarım dakikada bir yeni tarama
    Timer { id: rescanTimer; interval: 30000; repeat: true; onTriggered: net.rescan() }
    // pencere açıkken birkaç saniyede bir tazele, kapalıyken hiç çalışmaz
    Timer { id: refreshTimer; interval: 8000; repeat: true; onTriggered: net.loadList() }

    // ---------- başlık ----------
    BackButton {
        visible: net.embedded
        x: 12; y: 16
        onClicked: net.back()
    }
    Text {
        x: net.embedded ? 52 : 20; y: 18
        text: dl("AĞLAR", "NETWORKS")
        color: pal.cyan
        font.family: net.retroFont
        font.weight: pal.weight
        font.pixelSize: 15
        font.letterSpacing: 2
    }
    Text {
        x: net.embedded ? 52 : 20; y: 40
        text: net.noTool ? dl("nmcli bulunamadı", "nmcli not found") : !net.wifiOn ? dl("Wi-Fi kapalı", "Wi-Fi is off")
            : net.scanning && net.networks.length === 0 ? dl("Ağlar aranıyor…", "Searching for networks…")
            : net.wiredConnected ? dl("Kablolu bağlantı açık", "Wired connection active")
            : dl(net.networks.length + " ağ görünüyor", net.networks.length + (net.networks.length === 1 ? " network" : " networks") + " found")
        color: pal.textDim
        font.pixelSize: 12
    }
    // Wi-Fi anahtarı
    Rectangle {
        id: sw
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 22
        width: 52; height: 28; radius: 14
        color: net.wifiOn ? pal.a(pal.cyan, 0.25) : Qt.rgba(1, 1, 1, 0.08)
        border.width: 1.5
        border.color: net.wifiOn ? pal.cyan : pal.a(pal.textDim, 0.5)
        Rectangle {
            width: 20; height: 20; radius: 10
            y: 4
            x: net.wifiOn ? parent.width - width - 4 : 4
            color: net.wifiOn ? pal.cyan : pal.textDim
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            enabled: !net.noTool
            onClicked: net.setWifi(!net.wifiOn)
        }
    }

    Rectangle { x: 16; y: 66; width: net.width - 32; height: 1; color: pal.a(pal.violet, 0.4) }

    // ---------- liste ----------
    ListView {
        id: netList
        x: 10; y: 74
        width: net.width - 20
        height: footer.y - y - 6
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: net.wifiOn && !net.noTool ? net.networks : []
        delegate: Item {
            id: row
            width: netList.width
            height: 46
            readonly property bool busy: net.busySsid === modelData.ssid
            Rectangle {
                anchors.fill: parent
                radius: 12
                color: modelData.active ? pal.a(pal.pink, 0.16) : (rowMouse.containsMouse ? pal.a(pal.cyan, 0.1) : "transparent")
                border.width: modelData.active ? 1.5 : 0
                border.color: pal.hotPink
            }
            // sinyal çubukları
            Row {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Repeater {
                    model: 4
                    Rectangle {
                        width: 4
                        height: 5 + index * 4
                        anchors.bottom: parent.bottom
                        radius: 1.5
                        color: row.strength > index ? pal.cyan : pal.a(pal.textDim, 0.3)
                    }
                }
            }
            readonly property int strength: modelData.signal >= 75 ? 4 : modelData.signal >= 50 ? 3 : modelData.signal >= 25 ? 2 : 1
            NeonGlyph {
                visible: modelData.secure
                x: 36
                anchors.verticalCenter: parent.verticalCenter
                width: 13; height: 13
                color: pal.textDim
                lineWidth: 1.8
                path: "M6 11 L18 11 L18 21 L6 21 Z M8.5 11 L8.5 7.5 A3.5 3.5 0 0 1 15.5 7.5 L15.5 11"
            }
            Column {
                x: 56
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 56 - actionText.width - 20
                Text {
                    width: parent.width
                    text: modelData.ssid
                    color: modelData.active ? "white" : pal.text
                    font.pixelSize: 14
                    elide: Text.ElideRight
                }
                Text {
                    visible: modelData.active || row.busy
                    text: row.busy ? (modelData.active ? dl("Kesiliyor…", "Disconnecting…") : dl("Bağlanıyor…", "Connecting…")) : dl("Bağlı", "Connected")
                    color: row.busy ? pal.amber : pal.green
                    font.pixelSize: 11
                }
            }
            Text {
                id: actionText
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: rowMouse.containsMouse && !row.busy
                text: modelData.active ? dl("Kes", "Disconnect") : dl("Bağlan", "Connect")
                color: modelData.active ? pal.hotPink : pal.cyan
                font.pixelSize: 12
                font.bold: true
            }
            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: net.busySsid === ""
                onClicked: modelData.active ? net.disconnectFrom(modelData) : net.connectTo(modelData)
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 40
            visible: netList.count === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: net.noTool ? dl("Ağ listesi için NetworkManager'ın nmcli aracı gerekiyor. Ağ ayarlarından bağlanabilirsin.",
                                  "The network list needs NetworkManager's nmcli tool. You can connect from Network Settings.")
                : !net.wifiOn ? dl("Wi-Fi kapalı. Sağ üstteki anahtarla aç.", "Wi-Fi is off. Turn it on with the switch at the top right.")
                : net.lastError !== "" && !net.scanning ? dl("Ağ listesi okunamadı:\n", "Couldn't read the network list:\n") + net.lastError
                : dl("Ağlar aranıyor…", "Searching for networks…")
            color: pal.textDim
            font.pixelSize: 13
        }
    }

    // ---------- alt şerit ----------
    Item {
        id: footer
        x: 16
        width: net.width - 32
        height: net.message ? 84 : 46
        y: net.height - height - 10
        Text {
            visible: net.message !== ""
            width: parent.width
            text: net.message
            color: pal.amber
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
        Rectangle {
            id: settingsBtn
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: settingsText.implicitWidth + 36
            height: 34
            radius: 17
            color: setMouse.containsMouse ? pal.a(pal.violet, 0.3) : pal.a(pal.violet, 0.15)
            border.width: 1.5
            border.color: pal.violet
            Text {
                id: settingsText
                anchors.centerIn: parent
                text: dl("Ağ ayarları", "Network Settings")
                color: pal.text
                font.pixelSize: 13
            }
            MouseArea {
                id: setMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: net.openSettings()
            }
        }
    }

    Keys.onEscapePressed: net.embedded ? net.back() : net.closeRequested()
}
