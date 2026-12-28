import QtQuick
import QtQuick.Effects
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// v21: kontrol panelinin PANO sayfası. Plasma'nın kendi pano geçmişini gösterir
// (../code/pano.sh, Meta+V ile gördüğün liste). Tıkla: o kayıt tekrar panoya kopyalanır.
// Yalnız panel açılınca ve bu sayfaya girince okunur; arkada hiçbir şey çalışmaz.
Item {
    id: page
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }
    property string retroFont: ""
    property bool active: false          // sayfa görünür
    signal back()
    signal closeRequested()

    SynthColors { id: pal }

    property var items: []               // { uuid, kind, star, used, img, len, text, idx }
    property bool loading: false
    property bool loaded: false
    property string reason: ""
    property bool dbusOnly: false
    property string copiedId: ""
    property string err: ""
    property bool confirmClear: false
    property string filter: ""
    readonly property var latest: items.length > 0 ? items[0] : null

    readonly property var shown: {
        var f = filter.trim().toLocaleLowerCase();
        if (f === "") return items;
        return items.filter(it => String(it.text).toLocaleLowerCase().indexOf(f) !== -1);
    }

    // ---------- betik ----------
    readonly property string script: Qt.resolvedUrl("../code/pano.sh").toString().replace(/^file:\/\//, "")
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    property int n: 0
    function exec(tag, args) { src.connectSource(Dil.env(ing) + "bash " + q(script) + " " + args + " #" + tag + (n = n % 20 + 1)); }
    function refresh() {
        if (loading) return;
        loading = true;
        exec("list", "liste 15");
    }
    function copy(it, key) {
        err = "";
        copiedId = key;
        if (it.uuid) exec("copy", "kopyala " + q(it.uuid));
        else if (it.full) exec("copy", "metin " + q(it.full));
        else { copiedId = ""; err = dl("Bu kayıt buradan kopyalanamıyor, Plasma panosunu kullan.", "This item can't be copied from here; use the Plasma clipboard."); return; }
        copiedTimer.restart();
    }
    function copyText(t) { exec("copy", "metin " + q(t)); }
    function opened() {
        filter = "";
        searchInput.text = "";
        confirmClear = false;
        err = "";
        refresh();
        searchInput.forceActiveFocus();
    }

    // ---------- biçim ----------
    function ago(sec) {
        if (!sec) return "";
        var d = Math.max(0, Date.now() / 1000 - sec);
        if (d < 60) return dl("az önce", "just now");
        if (d < 3600) return dl(Math.floor(d / 60) + " dk önce", Math.floor(d / 60) + " min ago");
        if (d < 86400) return dl(Math.floor(d / 3600) + " sa önce", Math.floor(d / 3600) + " h ago");
        if (d < 172800) return dl("dün", "yesterday");
        return dl(Math.floor(d / 86400) + " gün önce", Math.floor(d / 86400) + " days ago");
    }
    function textKind(t) {
        var s = String(t).trim();
        if (/^https?:\/\/\S+$/.test(s)) return "link";
        if (/^(sudo|paru|yay|pacman|cd|ls|git|systemctl|journalctl|kpackagetool6|tar|curl|wget|fastfetch|echo|cat|grep|sed|awk|python3?|bash|fish|nmcli|tailscale|chmod|mkdir|rm|cp|mv|ssh|flatpak|kill|pkill|nano|vim|nvim)\b/.test(s)
            || /^(\.\/|~\/)/.test(s))
            return "cmd";
        return "text";
    }
    function fileName(u) {
        var first = String(u).trim().split(/\s+/)[0] || "";
        var nm = decodeURIComponent(first.replace(/^file:\/\//, "")).replace(/\/$/, "");
        return nm.slice(nm.lastIndexOf("/") + 1) || nm;
    }
    function kindOf(it) { return it.kind === "text" ? textKind(it.text) : it.kind; }
    function title(it) {
        var k = kindOf(it);
        if (k === "image") return dl("Görüntü", "Image");
        if (k === "url") {
            var c = String(it.text).trim().split(/\s+/).length;
            return fileName(it.text) + (c > 1 ? "  +" + (c - 1) : "");
        }
        if (k === "other") return it.text || dl("Metin olmayan kayıt", "Non-text item");
        return String(it.text).trim();
    }
    function subLine(it) {
        var k = kindOf(it);
        var label = k === "image" ? dl("Resim", "Image") : k === "url" ? dl("Dosya", "File") : k === "link" ? dl("Bağlantı", "Link") : k === "cmd" ? dl("Komut", "Command") : k === "other" ? dl("Diğer", "Other") : dl("Metin", "Text");
        var parts = [label];
        if (it.used) parts.push(ago(it.used));
        if ((k === "text" || k === "cmd") && it.len > 60) parts.push(it.len >= 1000 ? dl((it.len / 1000).toFixed(1).replace(".", ",") + " bin karakter", (it.len / 1000).toFixed(1) + "k chars") : dl(it.len + " karakter", it.len + " chars"));
        return parts.join(" · ");
    }
    function accentOf(k) {
        return k === "image" ? pal.hotPink : k === "url" ? pal.amber : k === "link" ? pal.cyan : k === "cmd" ? pal.green : pal.violet;
    }
    readonly property var glyphs: ({
        text: "M5 6 L19 6 M5 10 L19 10 M5 14 L15 14 M5 18 L12 18",
        link: "M10 14 L14 10 M8.5 11.5 L6.5 13.5 A3 3 0 0 0 10.5 17.5 L12.5 15.5 M15.5 12.5 L17.5 10.5 A3 3 0 0 0 13.5 6.5 L11.5 8.5",
        cmd: "M4 5 L20 5 L20 19 L4 19 Z M7.5 9.5 L10 12 L7.5 14.5 M12 15 L16 15",
        url: "M6 3 L14 3 L19 8 L19 21 L6 21 Z M14 3 L14 8 L19 8",
        other: "M6 4 L18 4 L18 20 L6 20 Z M9 9 L15 9 M9 13 L15 13",
        image: "M4 5 L20 5 L20 19 L4 19 Z M4 16 L9 11 L13 15 L15 13 L20 18 M15.5 9 L15.6 9",
        star: "M12 3 L14.6 9 L21 9.4 L16 13.6 L17.6 20 L12 16.6 L6.4 20 L8 13.6 L3 9.4 L9.4 9 Z",
        search: "M10.5 4 A6.5 6.5 0 1 0 10.5 17 A6.5 6.5 0 1 0 10.5 4 Z M15.5 15.5 L20 20",
        check: "M5 12.5 L10 17.5 L19 7"
    })

    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var tag = source.slice(source.lastIndexOf(" #") + 2).replace(/[0-9]+$/, "");
            var out = String(data["stdout"] || "");
            var lines = out.split("\n");
            if (tag === "list") {
                var list = [], why = "", only = false;
                for (var i = 0; i < lines.length; ++i) {
                    var l = lines[i];
                    var f = l.split("|");
                    if (f[0] === "I" && f.length >= 8) {
                        list.push({ uuid: f[1], kind: f[2], star: f[3] === "1", used: parseInt(f[4]) || 0,
                                    img: f[5], len: parseInt(f[6]) || 0, text: f.slice(7).join("|"), idx: list.length });
                    } else if (f[0] === "J") {
                        only = true;
                        try {
                            var j = JSON.parse(l.slice(2));
                            var arr = j.data && j.data.length && Array.isArray(j.data[0]) ? j.data[0] : (j.data || []);
                            for (var k = 0; k < arr.length && list.length < 15; ++k) {
                                var s = String(arr[k]);
                                if (s === "") continue;
                                var img = s.indexOf("▨ ") === 0;
                                list.push({ uuid: "", kind: img ? "other" : "text", star: false, used: 0, img: "",
                                            len: s.length, text: img ? page.dl("Görüntü ", "Image ") + s.slice(2) : s.replace(/\s+/g, " ").slice(0, 240),
                                            full: img ? "" : s, idx: list.length });
                            }
                        } catch (e) { why = page.dl("Pano listesi okunamadı.", "Couldn't read the clipboard list."); }
                    } else if (f[0] === "X") why = f.slice(1).join("|");
                }
                page.items = list;
                page.dbusOnly = only;
                page.reason = list.length === 0 ? why : "";
                page.loading = false;
                page.loaded = true;
            } else if (tag === "copy") {
                var p = lines[0].split("|");
                if (p[0] !== "OK") {
                    page.copiedId = "";
                    page.err = p.slice(1).join("|") || page.dl("Kopyalanamadı.", "Couldn't copy.");
                } else {
                    refreshLater.restart();
                }
            } else if (tag === "clear") {
                page.confirmClear = false;
                if (lines[0].indexOf("OK") !== 0) page.err = lines[0].split("|").slice(1).join("|") || page.dl("Temizlenemedi.", "Couldn't clear.");
                page.refresh();
            }
        }
    }
    Timer { id: copiedTimer; interval: 1400; onTriggered: page.copiedId = "" }
    Timer { id: refreshLater; interval: 450; onTriggered: page.refresh() }
    Timer { id: confirmTimer; interval: 3500; onTriggered: page.confirmClear = false }

    // ---------- başlık ----------
    BackButton { x: 12; y: 16; onClicked: page.back() }
    Text {
        x: 52; y: 18
        text: dl("PANO", "CLIPBOARD")
        color: pal.cyan
        font.family: page.retroFont
        font.weight: pal.weight
        font.pixelSize: 15
        font.letterSpacing: 2
    }
    Text {
        x: 52; y: 40
        width: page.width - 52 - 20
        text: page.loading && !page.loaded ? dl("Okunuyor…", "Loading…")
            : page.items.length === 0 ? dl("Geçmiş boş", "History is empty")
            : dl(page.items.length + " kayıt · tıkla, tekrar panoya kopyalansın",
                page.items.length + (page.items.length === 1 ? " item" : " items") + " · click to copy it again")
        color: pal.textDim
        font.pixelSize: 12
        elide: Text.ElideRight
    }

    // arama
    Rectangle {
        id: searchBox
        x: 16; y: 66
        width: page.width - 32
        height: 34
        radius: 17
        color: Qt.rgba(1, 1, 1, searchInput.activeFocus ? 0.08 : 0.05)
        border.width: 1.5
        border.color: searchInput.activeFocus ? pal.a(pal.cyan, 0.7) : pal.a(pal.textDim, 0.28)
        NeonGlyph { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 15; height: 15; color: pal.textDim; path: page.glyphs.search }
        TextInput {
            id: searchInput
            x: 36
            width: parent.width - 48
            anchors.verticalCenter: parent.verticalCenter
            color: pal.text
            selectionColor: pal.a(pal.cyan, 0.4)
            font.pixelSize: 13
            clip: true
            onTextChanged: page.filter = text
            Keys.onReturnPressed: if (page.shown.length > 0) page.copy(page.shown[0], "r0")
            Keys.onEscapePressed: event => {
                if (text !== "") { text = ""; event.accepted = true; }
                else { event.accepted = false; }
            }
            Text {
                visible: searchInput.text === ""
                text: dl("Geçmişte ara…  (Enter: ilk sonucu kopyala)", "Search history…  (Enter: copy first result)")
                color: pal.a(pal.textDim, 0.7)
                font.pixelSize: 12
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ---------- liste ----------
    ListView {
        id: list
        x: 10; y: 108
        width: page.width - 20
        height: footer.y - y - 8
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: page.shown
        delegate: Item {
            id: row
            width: list.width
            height: 54
            readonly property string k: page.kindOf(modelData)
            readonly property color ac: page.accentOf(k)
            readonly property string key: "r" + index
            readonly property bool done: page.copiedId === key
            readonly property bool current: modelData.idx === 0 && page.filter === ""
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: row.done ? pal.a(pal.green, 0.16)
                    : rowMouse.containsMouse ? Qt.rgba(row.ac.r, row.ac.g, row.ac.b, 0.1)
                    : row.current ? Qt.rgba(1, 1, 1, 0.045) : "transparent"
                border.width: row.done || row.current ? 1.2 : 0
                border.color: row.done ? pal.green : pal.a(pal.cyan, 0.35)
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            // sol: tür simgesi ya da küçük resim
            Rectangle {
                id: badge
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 40; radius: 11
                color: Qt.rgba(row.ac.r, row.ac.g, row.ac.b, 0.14)
                border.width: 1.2
                border.color: Qt.rgba(row.ac.r, row.ac.g, row.ac.b, 0.55)
                NeonGlyph {
                    visible: row.k !== "image" || thumb.status !== Image.Ready
                    anchors.centerIn: parent
                    width: 20; height: 20
                    color: row.ac
                    path: page.glyphs[row.k] || page.glyphs.text
                }
                Image {
                    id: thumb
                    visible: false
                    anchors.fill: parent
                    anchors.margins: 1.5
                    source: row.k === "image" && modelData.img ? "file://" + modelData.img : ""
                    sourceSize.width: 120
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }
                Rectangle {
                    id: thumbMask
                    visible: false
                    layer.enabled: true
                    anchors.fill: thumb
                    radius: 10
                    color: "black"
                }
                MultiEffect {
                    visible: row.k === "image" && thumb.status === Image.Ready
                    anchors.fill: thumb
                    source: thumb
                    maskEnabled: true
                    maskSource: thumbMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }
            }
            Column {
                x: 58
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 58 - (rowMouse.containsMouse || row.done ? actionChip.width + 18 : 12)
                spacing: 2
                Text {
                    width: parent.width
                    text: page.title(modelData)
                    color: row.done ? "white" : pal.text
                    font.pixelSize: 13
                    font.family: row.k === "cmd" ? "monospace" : Qt.application.font.family
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                }
                Row {
                    spacing: 6
                    Text {
                        visible: row.current
                        text: dl("ŞU AN", "NOW")
                        color: pal.cyan
                        font.pixelSize: 9
                        font.bold: true
                        font.letterSpacing: 1
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    NeonGlyph {
                        visible: modelData.star
                        width: 11; height: 11
                        color: pal.amber
                        path: page.glyphs.star
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: page.subLine(modelData)
                        color: pal.textDim
                        font.pixelSize: 11
                    }
                }
            }
            Rectangle {
                id: actionChip
                visible: rowMouse.containsMouse || row.done
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                height: 26
                width: chipRow.implicitWidth + 20
                radius: 13
                color: row.done ? pal.a(pal.green, 0.22) : Qt.rgba(row.ac.r, row.ac.g, row.ac.b, 0.18)
                border.width: 1
                border.color: row.done ? pal.green : row.ac
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 5
                    NeonGlyph { visible: row.done; width: 12; height: 12; color: pal.green; path: page.glyphs.check; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: row.done ? dl("Kopyalandı", "Copied") : dl("Kopyala", "Copy")
                        color: row.done ? pal.green : pal.text
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }
            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.copy(modelData, row.key)
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 40
            visible: list.count === 0 && !(page.loading && !page.loaded)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: page.reason !== "" ? page.reason
                : page.filter !== "" ? dl("“" + page.filter + "” geçmişte yok.", "No “" + page.filter + "” in history.")
                : dl("Henüz kopyaladığın bir şey yok. Bir şey kopyala, burada belirsin.", "Nothing copied yet. Copy something and it shows up here.")
            color: page.reason !== "" ? pal.amber : pal.textDim
            font.pixelSize: 13
        }
    }

    Text {   // hata satırı
        visible: page.err !== "" || page.dbusOnly
        x: 18
        width: page.width - 36
        y: footer.y - height - 4
        text: page.err !== "" ? page.err : dl("Pano veritabanı okunamadı, yalnız metinler gösteriliyor.", "Couldn't read the clipboard database; showing text only.")
        color: pal.amber
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }

    Row {
        id: footer
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.height - height - 14
        spacing: 10
        PillButton {
            text: page.confirmClear ? dl("Emin misin? Tekrar tıkla", "Sure? Click again") : dl("Geçmişi temizle", "Clear history")
            enabled: page.items.length > 0
            onClicked: {
                if (!page.confirmClear) { page.confirmClear = true; confirmTimer.restart(); return; }
                page.exec("clear", "temizle");
            }
        }
        PillButton {
            text: dl("Plasma panosu", "Plasma clipboard")
            onClicked: { page.closeRequested(); page.exec("menu", "menu"); }
        }
    }
}
