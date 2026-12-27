import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "AppList.js" as AppList
import "Dil.js" as Dil

// Kroko'nun uygulama menüsü: gün batımı sahnesi, konuşma balonu, arama, gözdeler,
// tüm uygulamalar ve güç düğmeleri. Plasma'ya bağlı bir şey yok; MenuPopup besler.
Island {
    id: menu

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property var apps: []            // [{ name, icon, key, cat, extra, path }]
    property var favorites: []       // aynı biçimde, en fazla 8
    property string userName: ""
    property string retroFont: ""
    property bool loading: false
    property bool dancing: false
    property int beatNo: 0
    property int beatMs: 480
    property real bass: 0

    signal launch(var app)
    signal power(string action)      // lock, sleep, logout, reboot, shutdown
    signal askRunner(string text)
    signal closeRequested()

    width: 720
    height: 650
    radius: 26
    borderWidth: 2
    pad: 0
    fillOpacity: 0.94
    lit: true

    SynthColors { id: pal }

    readonly property int columns: 5
    property string query: ""
    readonly property bool searching: query.trim() !== ""
    property string category: "all"
    readonly property var categories: AppList.categoriesIn(apps, ing)
    readonly property string categoryLabel: {
        for (var i = 0; i < categories.length; ++i)
            if (categories[i].id === category)
                return categories[i].label;
        return dl("Tümü", "All");
    }
    // arama her zaman tüm kategorilerde yapılır
    readonly property var results: searching ? AppList.search(apps, query) : AppList.inCategory(apps, category)
    function stepCategory(d) {
        if (categories.length === 0)
            return;
        var i = 0;
        for (var k = 0; k < categories.length; ++k)
            if (categories[k].id === category) i = k;
        i = (i + d + categories.length) % categories.length;
        category = categories[i].id;
    }
    property int current: 0
    onResultsChanged: current = 0

    // ---------- açılınca ----------
    property string greeting: ""
    property string subline: ""
    function opened() {
        search.text = "";
        search.forceActiveFocus();
        category = "all";
        current = 0;
        var h = new Date().getHours();
        var who = userName ? " " + userName : "";
        greeting = (h >= 5 && h < 12 ? dl("Günaydın", "Good morning") : h < 18 && h >= 12 ? dl("Selam", "Hi") : h >= 18 && h < 23 ? dl("İyi akşamlar", "Good evening") : dl("Gece kuşu", "Night owl")) + who + "!";
        var lines = !pal.mascot ? (ing ? ["What are we opening today?", "Type something, I'll find it.", "Which window should I bring up?"]
                                       : ["Bugün ne açıyoruz?", "Bir şey yaz, bulayım.", "Hangi pencereyi çağırayım?"])
            : dancing
            ? (ing ? ["Everything opens to this song.", "I can find it while dancing, type away.", "What shall we open without missing a beat?"]
                   : ["Bu şarkıyla her şey açılır.", "Dans ederken de bulurum, yaz.", "Ritmi kaçırmadan ne açalım?"])
            : (ing ? ["What are we opening today?", "Type something, I'll find it.", "Kroko's ready, just say it.", "Which window should I bring up?"]
                   : ["Bugün ne açıyoruz?", "Bir şey yaz, ben bulayım.", "Kroko hazır, sen söyle.", "Hangi pencereyi çağırayım?"]);
        subline = lines[Math.floor(Math.random() * lines.length)];
        if (pal.mascot) kroko.hop();
    }

    function focusSearch() {
        search.forceActiveFocus();
    }

    function setQuery(t) {
        search.text = t;
    }

    function launchCurrent() {
        if (results.length > 0)
            menu.launch(results[Math.min(current, results.length - 1)]);
        else if (searching)
            menu.askRunner(query);
    }

    // arama kutusuna yazılanlara Kroko'nun tepkisi
    readonly property string reaction: {
        var q = AppList.fold(query).trim();
        if (q === "")
            return "";
        if (!pal.mascot) {
            // sade temalarda şakalar yok
        } else if (q === "kroko" || q === "timsah")
            return dl("Beni mi aradın? Buradayım işte!", "Looking for me? Here I am!");
        else if (q === "dans" || q === "dance" || q === "disko")
            return dl("Sen istedin, al bakalım!", "You asked for it!");
        else if (q === "80" || q === "80s" || q === "synthwave" || q === "miami")
            return dl("Seksenler hiç bitmedi, sadece bize kaldı.", "The eighties never ended, they just stayed with us.");
        if (results.length === 0)
            return dl("Bunu bulamadım. Enter'a bas, Plasma'nın aramasına sorayım.", "Can't find that. Press Enter and I'll ask Plasma search.");
        if (results.length === 1)
            return dl("Tek aday: " + results[0].name + ". Enter'a bas, açayım.", "One match: " + results[0].name + ". Press Enter to open it.");
        return dl(results.length + " sonuç var, ilki seçili.", results.length + " results, the first is selected.");
    }
    onReactionChanged: {
        if (pal.mascot && (reaction.indexOf(dl("Beni mi", "Looking for me")) === 0 || reaction.indexOf(dl("Sen istedin", "You asked")) === 0))
            kroko.spin();
    }

    // ================= sahne =================
    Item {
        id: scene
        x: 14; y: 14
        width: menu.width - 28
        height: 118
        clip: true

        Rectangle {   // sade temalar: düz, sakin bir başlık zemini
            visible: !pal.neon
            anchors.fill: parent
            radius: 18
            color: pal.a(pal.deep, 0.45)
            border.width: 1
            border.color: pal.a(pal.border, pal.borderAlpha * 0.7)
        }
        Rectangle {   // gökyüzü
            visible: pal.neon
            anchors.fill: parent
            radius: 18
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#1a0838" }
                GradientStop { position: 0.62; color: "#4a1358" }
                GradientStop { position: 0.63; color: "#14062a" }
                GradientStop { position: 1.0; color: "#0b0318" }
            }
        }
        readonly property real horizon: Math.round(height * 0.62)

        Repeater {   // yıldızlar
            model: !pal.neon ? [] : [[0.36, 0.16], [0.52, 0.30], [0.68, 0.12], [0.83, 0.26], [0.94, 0.10], [0.45, 0.08], [0.76, 0.40]]
            delegate: Rectangle {
                x: scene.width * modelData[0]; y: scene.height * modelData[1]
                width: 2; height: 2; radius: 1
                color: "white"; opacity: 0.55
            }
        }

        Item {   // güneş
            id: sun
            visible: pal.neon
            width: 92; height: 92
            x: 26
            y: scene.horizon - height * 0.72
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: pal.sunTop }
                    GradientStop { position: 0.5; color: pal.sunMid }
                    GradientStop { position: 0.85; color: pal.sunBottom }
                }
            }
            Repeater {   // gün batımı şeritleri
                model: 4
                delegate: Rectangle {
                    width: sun.width; x: 0
                    y: sun.height * (0.46 + index * 0.075)
                    height: 2 + index
                    color: "#4a1358"
                }
            }
        }

        Shape {   // ızgara zemin
            visible: pal.neon
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 1
                strokeColor: pal.a(pal.violet, 0.75)
                fillColor: "transparent"
                PathSvg {
                    path: {
                        var w = scene.width, h = scene.height, hz = scene.horizon, cx = w * 0.3, p = "";
                        for (var i = -12; i <= 12; ++i)
                            p += "M" + (cx + i * 6) + " " + hz + " L" + (cx + i * 70) + " " + h + " ";
                        var ys = [0.05, 0.14, 0.27, 0.45, 0.7];
                        for (var j = 0; j < ys.length; ++j) {
                            var y = hz + (h - hz) * ys[j];
                            p += "M0 " + y + " L" + w + " " + y + " ";
                        }
                        return p;
                    }
                }
            }
        }
        Rectangle {   // ufuk
            visible: pal.neon
            y: scene.horizon - 1
            width: scene.width; height: 2
            color: pal.cyan
            opacity: 0.9
        }

        Kroko {
            id: kroko
            visible: pal.mascot
            height: 96; width: 96
            x: sun.x + 6
            y: scene.horizon - 78
            dancing: menu.dancing
            beatNo: menu.beatNo
            beatMs: menu.beatMs
            bass: menu.bass
            peek: true
        }

        // konuşma balonu
        Rectangle {
            id: bubble
            x: pal.mascot ? 148 : 10
            y: 14
            width: scene.width - x - 16
            height: bubbleCol.implicitHeight + 20
            radius: 14
            color: pal.neon ? pal.a(pal.deepAlt, 0.9) : "transparent"
            border.width: pal.neon ? 1.5 : 0
            border.color: pal.hotPink
            anchors.verticalCenter: pal.neon ? undefined : parent.verticalCenter

            Shape {   // kuyruk
                visible: pal.mascot
                x: -9; y: bubble.height - 26
                width: 12; height: 14
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 1.5
                    strokeColor: pal.hotPink
                    fillColor: pal.a(pal.deepAlt, 1)
                    PathSvg { path: "M10.5 0 L0 10 L10.5 8" }
                }
            }

            Column {
                id: bubbleCol
                x: 14; y: 10
                width: bubble.width - 28
                spacing: 3
                Text {
                    width: parent.width
                    text: menu.greeting
                    color: pal.sunTop
                    font.family: menu.retroFont
                    font.weight: pal.weight
                    font.pixelSize: 17
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: menu.reaction || menu.subline
                    color: pal.text
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }
    }

    // ================= arama =================
    Rectangle {
        id: searchBox
        x: 18
        y: scene.y + scene.height + 14
        width: menu.width - 36
        height: 46
        radius: 23
        color: pal.a(pal.deep, 0.85)
        border.width: 1.5
        border.color: search.activeFocus ? pal.cyan : pal.a(pal.violet, 0.7)

        NeonGlyph {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20
            color: pal.hotPink
            path: "M10.5 4 A6.5 6.5 0 1 0 10.5 17 A6.5 6.5 0 1 0 10.5 4 Z M15.5 15.5 L20.5 20.5"
        }
        TextInput {
            id: search
            x: 48
            width: parent.width - 64
            anchors.verticalCenter: parent.verticalCenter
            color: pal.text
            selectionColor: pal.pink
            selectedTextColor: pal.neon ? "white" : pal.night
            font.pixelSize: 17
            clip: true
            focus: true
            onTextChanged: menu.query = text
            Text {
                visible: search.text === ""
                text: menu.dl("Uygulama ara… (yazmaya başla)", "Search apps… (just start typing)")
                color: pal.textDim
                opacity: 0.7
                font: search.font
            }
            Keys.onPressed: event => {
                var n = menu.results.length;
                if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                    menu.stepCategory(event.key === Qt.Key_PageDown ? 1 : -1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    if (search.text !== "") search.text = ""; else menu.closeRequested();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    menu.launchCurrent();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down && n > 0) {
                    menu.current = Math.min(n - 1, menu.current + menu.columns);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up && n > 0) {
                    menu.current = Math.max(0, menu.current - menu.columns);
                    event.accepted = true;
                } else if ((event.key === Qt.Key_Right || event.key === Qt.Key_Tab) && n > 0
                           && (event.key === Qt.Key_Tab || search.cursorPosition === search.text.length)) {
                    menu.current = Math.min(n - 1, menu.current + 1);
                    event.accepted = true;
                } else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) && n > 0
                           && (event.key === Qt.Key_Backtab || search.cursorPosition === search.text.length)) {
                    menu.current = Math.max(0, menu.current - 1);
                    event.accepted = true;
                }
            }
        }
    }

    // ================= gözdeler =================
    Item {
        id: favArea
        x: 18
        y: searchBox.y + searchBox.height + 14
        width: menu.width - 36
        height: visible ? 104 : 0
        visible: !menu.searching && menu.favorites.length > 0

        Text {
            text: menu.dl("GÖZDELER", "FAVORITES")
            color: pal.hotPink
            font.family: menu.retroFont
            font.weight: pal.weight
            font.pixelSize: 12
            font.letterSpacing: 2
        }
        Row {
            y: 22
            spacing: 4
            Repeater {
                model: menu.favorites
                delegate: AppTile {
                    width: 72; height: 78
                    iconSize: 44
                    nameLines: 1
                    app: modelData
                    showName: true
                    onClicked: menu.launch(modelData)
                }
            }
        }
    }

    // ================= tüm uygulamalar / sonuçlar =================
    // ---------- kategoriler (sol sütun) ----------
    ListView {
        id: catList
        x: 14
        y: favArea.y + favArea.height + (favArea.visible ? 2 : 0)
        width: 164
        height: footer.y - y - 8
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: menu.categories
        opacity: menu.searching ? 0.45 : 1
        Behavior on opacity { NumberAnimation { duration: 120 } }
        delegate: Item {
            id: catRow
            width: catList.width
            height: 34
            readonly property bool active: !menu.searching && menu.category === modelData.id
            Rectangle {
                anchors.fill: parent
                anchors.rightMargin: 6
                radius: 12
                color: catRow.active ? pal.a(pal.pink, 0.18) : (catMouse.containsMouse ? pal.a(pal.cyan, 0.1) : "transparent")
                border.width: catRow.active ? 1.5 : 0
                border.color: pal.hotPink
            }
            NeonGlyph {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18
                color: catRow.active ? pal.hotPink : pal.cyan
                path: modelData.glyph
            }
            Text {
                x: 36
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 36 - 38
                text: modelData.label
                color: catRow.active ? "white" : pal.text
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.count
                color: pal.textDim
                font.pixelSize: 11
            }
            MouseArea {
                id: catMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    menu.category = modelData.id;
                    if (menu.searching) search.text = "";
                    search.forceActiveFocus();
                }
            }
        }
    }
    Rectangle {   // ayraç
        x: catList.x + catList.width + 2
        y: catList.y + 4
        width: 1
        height: catList.height - 8
        color: pal.a(pal.violet, 0.35)
    }

    Text {
        id: listTitle
        x: catList.x + catList.width + 14
        y: catList.y
        text: menu.searching ? menu.dl("SONUÇLAR · ", "RESULTS · ") + menu.results.length
                             : (menu.ing ? menu.categoryLabel.toUpperCase() : menu.categoryLabel.toLocaleUpperCase("tr-TR")) + (menu.results.length ? " · " + menu.results.length : "")
        color: pal.cyan
        font.family: menu.retroFont
        font.weight: pal.weight
        font.pixelSize: 12
        font.letterSpacing: 2
    }

    GridView {
        id: grid
        x: listTitle.x - 4
        y: listTitle.y + 22
        width: menu.width - x - 12
        height: footer.y - y - 8
        clip: true
        cellWidth: Math.floor(width / menu.columns)
        cellHeight: 92
        model: menu.results
        currentIndex: menu.current
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: false
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
        delegate: AppTile {
            width: grid.cellWidth; height: grid.cellHeight
            iconSize: 46
            app: modelData
            showName: true
            selected: menu.searching && index === menu.current
            onHoveredChanged: if (hovered) menu.current = index
            onClicked: menu.launch(modelData)
        }

        Text {
            anchors.centerIn: parent
            visible: menu.apps.length === 0
            text: menu.loading ? menu.dl("Uygulamalar yükleniyor…", "Loading apps…") : menu.dl("Uygulama listesi gelmedi.\nYazıp Enter'a basarsan Plasma'nın aramasına sorarım.", "The app list didn't load.\nType and press Enter to ask Plasma search.")
            horizontalAlignment: Text.AlignHCenter
            color: pal.textDim
            font.pixelSize: 14
        }

        Rectangle {   // kaydırma çubuğu
            visible: grid.contentHeight > grid.height
            x: grid.width - 4
            y: grid.visibleArea.yPosition * grid.height
            width: 3
            height: Math.max(20, grid.visibleArea.heightRatio * grid.height)
            radius: 1.5
            color: pal.violet
            opacity: 0.8
        }
    }

    // ================= alt şerit: güç =================
    Item {
        id: footer
        x: 18
        width: menu.width - 36
        height: 52
        y: menu.height - height - 14

        Rectangle {   // üst ayraç
            width: parent.width; height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: pal.violet }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        Text {
            y: 18
            text: menu.dl("Enter: aç · Esc: kapat · Oklar: gez · PgUp/PgDn: kategori", "Enter: open · Esc: close · Arrows: move · PgUp/PgDn: category")
            color: pal.textDim
            opacity: 0.75
            font.pixelSize: 12
        }

        Row {
            anchors.right: parent.right
            y: 10
            spacing: 8
            Repeater {
                model: [
                    { act: "lock", tip: menu.dl("Kilitle", "Lock"), path: "M6 11 H18 V20 H6 Z M8.5 11 V8 A3.5 3.5 0 0 1 15.5 8 V11", danger: false },
                    { act: "sleep", tip: menu.dl("Uyku", "Sleep"), path: "M14.5 4 A8 8 0 1 0 20 14.5 A6.5 6.5 0 1 1 14.5 4 Z", danger: false },
                    { act: "logout", tip: menu.dl("Oturumu kapat", "Log out"), path: "M10 4 H5 V20 H10 M11 12 H20 M16.5 8.5 L20 12 L16.5 15.5", danger: false },
                    { act: "reboot", tip: menu.dl("Yeniden başlat", "Restart"), path: "M19 12 A7 7 0 1 1 16.6 6.7 M17.5 3 V7.2 H13.3", danger: true },
                    { act: "shutdown", tip: menu.dl("Kapat", "Shut down"), path: "M12 3.5 V11 M7.2 6.5 A7.5 7.5 0 1 0 16.8 6.5", danger: true }
                ]
                delegate: Item {
                    width: 38; height: 38
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: pm.containsMouse ? (modelData.danger ? pal.a(pal.red, 0.25) : pal.a(pal.cyan, 0.18)) : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: pm.containsMouse ? (modelData.danger ? pal.red : pal.cyan) : pal.a(pal.violet, 0.5)
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    NeonGlyph {
                        anchors.centerIn: parent
                        width: 20; height: 20
                        path: modelData.path
                        color: pm.containsMouse && modelData.danger ? pal.red : (pm.containsMouse ? pal.cyan : pal.textDim)
                    }
                    MouseArea {
                        id: pm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: menu.power(modelData.act)
                    }
                    Rectangle {   // ipucu balonu
                        visible: pm.containsMouse
                        anchors.bottom: parent.top
                        anchors.bottomMargin: 6
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: tipText.implicitWidth + 16; height: 24
                        radius: 12
                        color: pal.neon ? "#1a0838" : pal.deepAlt
                        border.width: 1
                        border.color: pal.hotPink
                        Text { id: tipText; anchors.centerIn: parent; text: modelData.tip; color: pal.text; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
}
