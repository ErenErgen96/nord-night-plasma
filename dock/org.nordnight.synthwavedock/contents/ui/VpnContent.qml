import QtQuick
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// VPN penceresi (sağ tık): Otomatik, favori sunucu, Kapat; altında ülkeler ve şehirleri.
// Liste her açılışta Tailscale'den canlı okunur (TailscaleBackend.loadList).
Island {
    id: vc

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property var backend: null         // TailscaleBackend
    property string retroFont: ""
    property string favoriteName: ""
    signal closeRequested()

    width: 480
    height: 500
    radius: 22
    borderWidth: 2
    pad: 0
    fillOpacity: 0.95

    SynthColors { id: pal }
    readonly property color dim: pal.a(pal.textDim, 0.45)

    readonly property var g: ({
        bolt: "M13 2 L5 13.5 L11 13.5 L10 22 L19 10 L13 10 Z",
        star: "M12 3 L14.6 9 L21 9.5 L16 13.6 L17.6 20 L12 16.5 L6.4 20 L8 13.6 L3 9.5 L9.4 9 Z",
        off: "M12 3 L12 11 M7 6.3 A7.5 7.5 0 1 0 17 6.3",
        search: "M10.5 4 A6.5 6.5 0 1 0 10.5 17 A6.5 6.5 0 1 0 10.5 4 Z M15.5 15.5 L21 21",
        check: "M5 12.5 L10 17.5 L19 7",
        chevron: "M9 5 L16 12 L9 19",
        globe: "M12 3 A9 9 0 1 0 12 21 A9 9 0 1 0 12 3 Z M3 12 L21 12 M12 3 C8 7 8 17 12 21 M12 3 C16 7 16 17 12 21"
    })

    readonly property string mode: backend ? backend.mode : ""
    readonly property string busy: backend ? backend.busy : ""
    readonly property var countries: backend ? backend.countries : []
    readonly property string exitId: backend ? backend.exitId : ""
    readonly property var current: backend ? backend.current : null
    readonly property bool favActive: mode === "acik" && current !== null && backend
        && current.host.toLowerCase() === String(backend.favorite).replace(/\.$/, "").toLowerCase()

    // ---------- arama: Türkçe harfleri sadeleştirerek ----------
    property string query: ""
    function fold(s) {
        return String(s).replace(/İ/g, "i").replace(/I/g, "ı").toLowerCase()
            .replace(/[çc]/g, "c").replace(/ğ/g, "g").replace(/[ıi]/g, "i").replace(/ö/g, "o")
            .replace(/ş/g, "s").replace(/ü/g, "u").replace(/[âãáà]/g, "a").replace(/[éè]/g, "e");
    }
    readonly property string fq: fold(query.trim())
    function cityMatch(c) { return fq === "" || fold(c.name).indexOf(fq) !== -1 || fold(c.en).indexOf(fq) !== -1; }
    readonly property var shown: {
        if (fq === "") return countries;
        var out = [];
        for (var i = 0; i < countries.length; ++i) {
            var co = countries[i];
            var whole = fold(co.name).indexOf(fq) !== -1 || fold(co.en).indexOf(fq) !== -1 || fold(co.code) === fq;
            var cities = whole ? co.cities : co.cities.filter(c => vc.cityMatch(c));
            if (whole || cities.length > 0)
                out.push({ code: co.code, name: co.name, en: co.en, best: co.best, ids: co.ids, cities: cities, whole: whole });
        }
        return out;
    }
    property int sel: 0
    readonly property var selCountry: sel >= 0 && sel < shown.length ? shown[sel] : null
    // sağ sütun: birden çok şehir varsa en üstte "En hızlısı"
    readonly property var rows: {
        var co = selCountry;
        if (!co) return [];
        var out = [];
        if (co.code !== "" && co.cities.length > 1 && (fq === "" || co.whole))
            out.push({ any: true, name: dl("En hızlısı", "Fastest"), host: co.best, ids: [], online: true });
        return out.concat(co.cities);
    }
    onShownChanged: if (sel >= shown.length) sel = Math.max(0, shown.length - 1)
    onQueryChanged: sel = 0

    function hasCurrent(ids) { return exitId !== "" && ids && ids.indexOf(exitId) !== -1; }
    function pick(row) {
        if (!backend || !row || !row.host || busy !== "") return;
        if (!row.any && hasCurrent(row.ids) && mode === "acik") { closeRequested(); return; }
        var co = selCountry;
        var label = row.any ? co.name : row.name + (co && co.code !== "" ? ", " + co.name : "");
        backend.connectTo(row.host, label);
        closeRequested();
    }

    function opened() {
        userPicked = false;
        query = "";
        search.text = "";
        if (backend) backend.loadList(Date.now() - backend.listAt > 5000);
        selectCurrent();
        search.forceActiveFocus();
    }
    function selectCurrent() {
        var want = current ? current.code : "";
        for (var i = 0; i < shown.length; ++i)
            if (shown[i].code === want) { sel = i; countryList.positionViewAtIndex(i, ListView.Contain); return; }
        sel = 0;
    }
    // liste geç gelirse (ilk açılış) bağlı ülkeyi, yoksa ilkini seç; kullanıcı seçtiyse dokunma
    property bool userPicked: false
    onCountriesChanged: if (query === "" && !userPicked) Qt.callLater(selectCurrent)

    // ---------- başlık ----------
    Text {
        x: 20; y: 16
        text: "VPN · TAILSCALE"
        color: pal.cyan
        font.family: vc.retroFont
        font.weight: pal.weight
        font.pixelSize: 15
        font.letterSpacing: 2
    }
    Text {
        id: statusText
        x: 20; y: 40
        width: vc.width - 40
        elide: Text.ElideRight
        font.pixelSize: 13
        color: vc.busy !== "" ? pal.cyan : vc.mode === "acik" ? pal.green
             : (vc.mode === "kapali" || vc.mode === "durgun") ? pal.red : pal.amber
        text: {
            var b = vc.backend;
            if (!b) return "";
            if (vc.busy === "connect") return dl("Bağlanıyor: ", "Connecting: ") + b.busyTarget + "…";
            if (vc.busy === "disconnect") return dl("Kapatılıyor…", "Turning off…");
            if (b.error) return b.error;
            if (vc.mode === "acik" && b.verify === "checking") return dl("Bağlandı, Mullvad doğrulanıyor…", "Connected, verifying Mullvad…");
            if (vc.mode === "acik" && b.verify === "fail") return dl("Mullvad testi geçmedi", "Mullvad check failed") + (b.cityName ? " (" + b.cityName + ")" : "") + dl(". Başka sunucu dene.", ". Try another server.");
            if (vc.mode === "acik") return dl("Bağlı: ", "Connected: ") + (b.cityName ? b.cityName + ", " + b.countryName : (b.exitIp || "exit node"));
            if (vc.mode === "cevrimdisi") return dl("Seçili sunucu çevrimdışı", "Selected server is offline") + (b.cityName ? " (" + b.cityName + ")" : "") + dl(". Başkasını seç.", ". Pick another.");
            if (vc.mode === "giris") return dl("Tailscale'e giriş gerekiyor. Terminalde bir kez: tailscale up", "Tailscale needs a login. Run once in a terminal: tailscale up");
            if (vc.mode === "hata") return dl("Tailscale servisine ulaşılamadı.", "Can't reach the Tailscale service.");
            if (vc.mode === "durgun") return dl("Kapalı · Tailscale de kapalı, bağlanınca açılır.", "Off · Tailscale is off too, it starts when you connect.");
            if (vc.mode === "kapali") return dl("Kapalı · trafik gerçek IP'nden çıkıyor.", "Off · traffic uses your real IP.");
            return dl("Durum okunuyor…", "Reading status…");
        }
    }

    // ---------- hızlı düğmeler ----------
    Row {
        id: quick
        x: 16; y: 66
        spacing: 8
        Repeater {
            model: vc.favoriteName !== "" ? [
                { act: "auto", text: dl("Otomatik", "Auto"), glyph: vc.g.bolt, color: pal.cyan, on: false },
                { act: "fav", text: vc.favoriteName, glyph: vc.g.star, color: pal.gold, on: vc.favActive },
                { act: "off", text: dl("Kapat", "Turn off"), glyph: vc.g.off, color: pal.red, on: false }
            ] : [
                { act: "auto", text: dl("Otomatik", "Auto"), glyph: vc.g.bolt, color: pal.cyan, on: false },
                { act: "off", text: dl("Kapat", "Turn off"), glyph: vc.g.off, color: pal.red, on: false }
            ]
            delegate: Rectangle {
                readonly property bool usable: vc.busy === "" && (modelData.act !== "off" || vc.mode === "acik" || vc.mode === "cevrimdisi")
                width: vc.favoriteName !== "" ? (vc.width - 32 - 16) / 3 : (vc.width - 32 - 8) / 2
                height: 42
                radius: 14
                opacity: usable ? 1 : 0.4
                color: modelData.on ? pal.a(pal.green, 0.22)
                     : qm.containsMouse && usable ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.05)
                border.width: 1.5
                border.color: modelData.on ? pal.green : Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, 0.55)
                scale: qm.pressed && usable ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    NeonGlyph {
                        width: 18; height: 18
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData.color
                        path: modelData.glyph
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.text
                        color: pal.text
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }
                MouseArea {
                    id: qm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: parent.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!parent.usable || !vc.backend) return;
                        if (modelData.act === "auto") vc.backend.connectAuto();
                        else if (modelData.act === "fav") vc.backend.connectFavorite();
                        else vc.backend.disconnect();
                        vc.closeRequested();
                    }
                }
            }
        }
    }

    // ---------- arama ----------
    Rectangle {
        id: searchBox
        x: 16; y: 120
        width: vc.width - 32
        height: 38
        radius: 19
        color: Qt.rgba(0, 0, 0, 0.25)
        border.width: 1.5
        border.color: search.activeFocus ? pal.hotPink : pal.a(pal.violet, 0.5)
        NeonGlyph {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 16; height: 16
            color: pal.textDim
            path: vc.g.search
        }
        TextInput {
            id: search
            x: 40
            width: parent.width - 56
            anchors.verticalCenter: parent.verticalCenter
            color: pal.text
            selectionColor: pal.pink
            selectedTextColor: "white"
            font.pixelSize: 14
            clip: true
            focus: true
            onTextChanged: vc.query = text
            Text {
                visible: search.text === ""
                text: dl("Ülke ya da şehir ara…", "Search country or city…")
                color: vc.dim
                font: search.font
            }
            Keys.onDownPressed: { vc.userPicked = true; if (vc.sel < vc.shown.length - 1) { vc.sel++; countryList.positionViewAtIndex(vc.sel, ListView.Contain); } }
            Keys.onUpPressed: { vc.userPicked = true; if (vc.sel > 0) { vc.sel--; countryList.positionViewAtIndex(vc.sel, ListView.Contain); } }
            Keys.onReturnPressed: vc.pick(vc.rows[0])
            Keys.onEnterPressed: vc.pick(vc.rows[0])
            Keys.onEscapePressed: vc.closeRequested()
        }
    }

    // ---------- ülkeler ve şehirler ----------
    readonly property real listY: 170
    readonly property real listH: vc.height - listY - 16
    readonly property real leftW: 196

    ListView {
        id: countryList
        // Shape simgeleri bazı çizicilerde liste kırpmasından taşıyor: liste ayrı katmanda çizilsin
        layer.enabled: true
        x: 12; y: vc.listY
        width: vc.leftW
        height: vc.listH
        clip: true
        model: vc.shown
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: vc.sel
        highlightFollowsCurrentItem: false
        delegate: Item {
            width: countryList.width - 6
            height: 34
            readonly property bool isSel: index === vc.sel
            readonly property bool isCur: vc.current !== null && vc.current.code === modelData.code && vc.mode !== "kapali"
            Rectangle {
                anchors.fill: parent
                radius: 11
                color: parent.isSel ? pal.a(pal.pink, 0.2) : (cm.containsMouse ? Qt.rgba(1, 1, 1, 0.07) : "transparent")
                border.width: parent.isSel ? 1 : 0
                border.color: pal.a(pal.hotPink, 0.6)
            }
            Rectangle {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: vc.mode === "acik" ? pal.green : pal.amber
                visible: parent.isCur
            }
            Text {
                x: 24
                width: parent.width - 24 - 34
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.name
                color: parent.isCur ? pal.green : pal.text
                font.pixelSize: 13
                font.weight: parent.isSel ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
            Text {
                anchors.right: chev.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.cities.length > 1 ? modelData.cities.length : ""
                color: vc.dim
                font.pixelSize: 11
            }
            NeonGlyph {
                id: chev
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 12; height: 12
                color: parent.isSel ? pal.hotPink : vc.dim
                path: vc.g.chevron
            }
            MouseArea {
                id: cm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // üstünde biraz durunca seç: sağ sütuna giderken yoldaki ülkeler araya girmesin
                onEntered: { hoverTimer.target = index; hoverTimer.restart(); }
                onExited: if (hoverTimer.target === index) hoverTimer.stop()
                onClicked: { hoverTimer.stop(); vc.userPicked = true; vc.sel = index; }
            }
        }
    }
    Timer {
        id: hoverTimer
        property int target: -1
        interval: 160
        onTriggered: { vc.userPicked = true; vc.sel = target; }
    }

    Rectangle {   // ayraç
        visible: vc.shown.length > 0
        x: 12 + vc.leftW + 6
        y: vc.listY + 4
        width: 1
        height: vc.listH - 8
        color: pal.a(pal.violet, 0.35)
    }

    ListView {
        id: cityList
        // Shape simgeleri bazı çizicilerde liste kırpmasından taşıyor: liste ayrı katmanda çizilsin
        layer.enabled: true
        x: 12 + vc.leftW + 14
        y: vc.listY
        width: vc.width - x - 12
        height: vc.listH
        clip: true
        model: vc.rows
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            width: cityList.width
            height: 34
            readonly property bool isCur: !modelData.any && vc.hasCurrent(modelData.ids)
            readonly property bool usable: vc.busy === "" && modelData.host !== ""
            opacity: modelData.online === false ? 0.45 : 1
            Rectangle {
                anchors.fill: parent
                radius: 11
                color: rm.containsMouse && parent.usable ? pal.a(pal.cyan, 0.13)
                     : parent.isCur ? pal.a(pal.green, 0.12) : "transparent"
            }
            NeonGlyph {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 15; height: 15
                color: modelData.any ? pal.cyan : parent.isCur ? pal.green : vc.dim
                path: modelData.any ? vc.g.bolt : parent.isCur ? vc.g.check : vc.g.globe
            }
            Text {
                x: 34
                width: parent.width - 40
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.name + (modelData.online === false ? dl(" (çevrimdışı)", " (offline)") : "")
                color: parent.isCur ? (vc.mode === "acik" ? pal.green : pal.amber) : modelData.any ? pal.cyan : pal.text
                font.pixelSize: 13
                font.weight: modelData.any || parent.isCur ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
            MouseArea {
                id: rm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: parent.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: vc.pick(modelData)
            }
        }
    }

    // ---------- yükleniyor / boş ----------
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: vc.listY + 40
        width: vc.width - 60
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        visible: vc.shown.length === 0
        color: vc.dim
        font.pixelSize: 13
        text: !vc.backend ? ""
            : vc.mode === "yok" ? dl("Tailscale kurulu değil.", "Tailscale is not installed.")
            : vc.backend.listLoading && vc.countries.length === 0 ? dl("Sunucular yükleniyor…", "Loading servers…")
            : vc.backend.listError !== "" ? vc.backend.listError
            : vc.query !== "" ? dl("“" + vc.query + "” için sunucu yok.", "No servers for “" + vc.query + "”.")
            : vc.mode === "durgun" ? dl("Tailscale kapalı olduğu için liste boş. Otomatik" + (vc.favoriteName !== "" ? " ya da " + vc.favoriteName : "") + " ile bağlanınca açılır.",
                 "The list is empty because Tailscale is off. It fills in when you connect with Auto" + (vc.favoriteName !== "" ? " or " + vc.favoriteName : "") + ".")
            : dl("Liste boş.", "The list is empty.")
    }

    Keys.onEscapePressed: vc.closeRequested()
}
