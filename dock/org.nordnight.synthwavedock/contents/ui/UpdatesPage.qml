import QtQuick
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// v21: kontrol panelinin GÜNCELLEMELER sayfası. Sayıları UpdatesBackend'den alır.
// "Güncelle" Konsole'u açar ve içinde paru -Syu (yoksa sudo pacman -Syu) çalışır:
// şifreyi ve onayları sen girersin, dock arkada hiçbir şey kurmaz.
Item {
    id: page
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }
    property var backend: null           // UpdatesBackend
    property string retroFont: ""
    signal back()
    signal closeRequested()
    signal copyRequested(string text)

    SynthColors { id: pal }

    readonly property var b: backend
    readonly property int total: b ? b.total : 0
    readonly property int nRepo: b ? b.repo.length : 0
    readonly property int nAur: b ? b.aur.length : 0
    readonly property bool checking: b !== null && b.checking
    readonly property bool known: b !== null && b.known
    readonly property bool missingTool: b !== null && b.repoError.indexOf("pacman-contrib") !== -1
    property string tab: "imp"           // imp: öne çıkanlar, all: tümü
    property double now: Date.now()

    function opened() {
        now = Date.now();
        tab = b && b.highlights.length > 0 ? "imp" : "all";
        if (b) b.checkIfStale(10);
    }
    function agoText(ms) {
        if (!ms) return "";
        var d = Math.max(0, (now - ms) / 1000);
        if (d < 60) return dl("az önce", "just now");
        if (d < 3600) return dl(Math.floor(d / 60) + " dk önce", Math.floor(d / 60) + " min ago");
        if (d < 86400) return dl(Math.floor(d / 3600) + " sa önce", Math.floor(d / 3600) + " h ago");
        var g = Math.floor(d / 86400);
        return dl(g + " gün önce", g + (g === 1 ? " day ago" : " days ago"));
    }
    Timer { interval: 30000; repeat: true; running: page.visible; onTriggered: page.now = Date.now() }

    readonly property var groupInfo: [
        { key: "kernel", label: dl("Çekirdek ve sürücü", "Kernel & drivers"), color: pal.amber },
        { key: "kde", label: dl("Plasma ve KDE", "Plasma & KDE"), color: pal.cyan },
        { key: "qt", label: "Qt", color: pal.violet },
        { key: "other", label: dl("Diğer", "Other"), color: pal.a(pal.textDim, 0.8) },
        { key: "aur", label: "AUR", color: pal.hotPink }
    ]
    function colorOf(pkg) {
        var g = b ? b.groupOf(pkg.name, pkg.aur) : "other";
        for (var i = 0; i < groupInfo.length; ++i) if (groupInfo[i].key === g) return groupInfo[i].color;
        return pal.textDim;
    }
    readonly property var listModel: !b ? [] : tab === "imp" ? b.highlights : b.repo.concat(b.aur)

    // ---------- başlık ----------
    BackButton { x: 12; y: 16; onClicked: page.back() }
    Text {
        x: 52; y: 18
        text: dl("GÜNCELLEMELER", "UPDATES")
        color: pal.cyan
        font.family: page.retroFont
        font.weight: pal.weight
        font.pixelSize: 15
        font.letterSpacing: 2
    }
    Text {
        x: 52; y: 40
        width: page.width - 52 - 64
        text: page.checking ? dl("Depolara soruluyor…", "Checking repos…") : page.known ? dl("Son kontrol ", "Last checked ") + page.agoText(page.b.checkedAt) : dl("Henüz sayılmadı", "Not checked yet")
        color: pal.textDim
        font.pixelSize: 12
        elide: Text.ElideRight
    }
    Rectangle {   // yeniden say
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 18
        width: 32; height: 32; radius: 16
        color: refMouse.containsMouse ? pal.a(pal.cyan, 0.18) : Qt.rgba(1, 1, 1, 0.06)
        border.width: 1.5
        border.color: pal.a(pal.cyan, 0.6)
        opacity: page.b && !page.b.updating ? 1 : 0.45
        NeonGlyph {
            id: refGlyph
            anchors.centerIn: parent
            width: 17; height: 17
            color: pal.cyan
            lineWidth: 2
            path: "M19 12 A7 7 0 1 1 16.5 6.6 M17 3 L17 7 L13 7"
            RotationAnimation on rotation {
                running: page.checking && page.visible
                from: 0; to: 360; duration: 900
                loops: Animation.Infinite
                onStopped: refGlyph.rotation = 0
            }
        }
        MouseArea {
            id: refMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (page.b) page.b.check()
        }
    }

    // ---------- büyük kart ----------
    Rectangle {
        id: hero
        x: 16; y: 66
        width: page.width - 32
        height: 128
        radius: 18
        color: Qt.rgba(1, 1, 1, 0.05)
        border.width: 1.5
        border.color: page.total > 0 ? pal.a(pal.amber, 0.45) : pal.a(pal.green, page.known ? 0.4 : 0.15)

        // sol: büyük sayı
        Column {
            x: 18; y: 14
            visible: page.known && (page.total > 0 || page.b.repoError === "")
            Text {
                text: page.total > 0 ? page.total : "✓"
                color: page.total > 0 ? pal.amber : pal.green
                font.family: page.total > 0 ? page.retroFont : Qt.application.font.family
                font.weight: page.total > 0 ? Font.DemiBold : Font.Bold
                font.pixelSize: page.total > 999 ? 34 : 42
                lineHeight: 0.9
            }
            Text {
                text: page.total > 0 ? dl("güncelleme hazır", page.total === 1 ? "update ready" : "updates ready") : dl("Sistem güncel", "Up to date")
                color: pal.text
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        // sağ: resmi / AUR
        Column {
            visible: page.known && page.total > 0
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 16
            spacing: 6
            Repeater {
                model: [
                    { label: dl("Resmi depolar", "Official repos"), n: page.nRepo, color: pal.cyan, err: page.b ? page.b.repoError : "" },
                    { label: "AUR" + (page.b && page.b.helper ? " · " + page.b.helper : ""), n: page.nAur, color: pal.hotPink, err: page.b ? page.b.aurError : "" }
                ]
                delegate: Rectangle {
                    width: 150; height: 30; radius: 10
                    color: Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, 0.1)
                    border.width: 1
                    border.color: Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, 0.45)
                    Text {
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: pal.textDim
                        font.pixelSize: 11
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.err !== "" ? "?" : modelData.n
                        color: modelData.err !== "" ? pal.amber : modelData.color
                        font.family: page.retroFont
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
        // sayılamadı / araç yok
        Column {
            visible: !page.known || (page.total === 0 && page.b.repoError !== "")
            x: 18; y: 16
            width: parent.width - 36
            spacing: 8
            Text {
                width: parent.width
                text: !page.known ? (page.checking ? dl("Depolara soruluyor…", "Checking repos…") : dl("Henüz sayılmadı.", "Not checked yet."))
                    : page.missingTool ? dl("Resmi depoları saymak için pacman-contrib gerekiyor.", "Counting official repo updates needs pacman-contrib.")
                    : dl("Sayılamadı: ", "Couldn't count: ") + page.b.repoError
                color: page.known ? pal.amber : pal.textDim
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Rectangle {
                visible: page.missingTool
                width: cmdText.implicitWidth + 24 + copyLbl.implicitWidth + 16
                height: 30; radius: 10
                color: Qt.rgba(0, 0, 0, 0.25)
                border.width: 1
                border.color: pal.a(pal.textDim, 0.35)
                Text {
                    id: cmdText
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    text: "sudo pacman -S pacman-contrib"
                    color: pal.text
                    font.family: "monospace"
                    font.pixelSize: 12
                }
                Text {
                    id: copyLbl
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: copied.running ? dl("kopyalandı", "copied") : dl("kopyala", "copy")
                    color: copied.running ? pal.green : pal.cyan
                    font.pixelSize: 11
                    font.bold: true
                }
                Timer { id: copied; interval: 1500 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { page.copyRequested("sudo pacman -S pacman-contrib"); copied.restart(); }
                }
            }
        }

        // alt: dağılım çubuğu
        Item {
            id: barBox
            visible: page.known && page.total > 0
            x: 16
            y: parent.height - 38
            width: parent.width - 32
            height: 30
            Row {
                id: bar
                width: parent.width
                height: 8
                spacing: 2
                Repeater {
                    model: page.groupInfo
                    delegate: Rectangle {
                        readonly property int c: page.b ? (page.b.groups[modelData.key] || 0) : 0
                        visible: c > 0
                        height: 8
                        radius: 4
                        width: Math.max(6, (bar.width - 8) * c / Math.max(1, page.total))
                        color: modelData.color
                    }
                }
            }
            Row {
                y: 14
                spacing: 10
                Repeater {
                    model: page.groupInfo
                    delegate: Row {
                        readonly property int c: page.b ? (page.b.groups[modelData.key] || 0) : 0
                        visible: c > 0
                        spacing: 4
                        Rectangle { width: 7; height: 7; radius: 3.5; color: modelData.color; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: (modelData.key === "kernel" ? dl("Çekirdek", "Kernel") : modelData.key === "kde" ? "KDE" : modelData.label) + " " + c
                            color: pal.textDim
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }

    Text {   // uyarılar
        id: warn
        x: 18; y: hero.y + hero.height + 6
        width: page.width - 36
        visible: text !== ""
        text: page.b && page.b.locked ? dl("pacman şu an kilitli: başka bir kurulum sürüyor olabilir.", "pacman is locked: another install may be running.")
            : page.b && page.b.aurError !== "" && page.known ? dl("AUR sayılamadı: ", "Couldn't count AUR: ") + page.b.aurError
            : page.b && page.b.repoError !== "" && page.total > 0 ? dl("Resmi depolar sayılamadı: ", "Couldn't count official repos: ") + page.b.repoError
            : ""
        color: pal.amber
        font.pixelSize: 11
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    // ---------- sekmeler ----------
    Row {
        id: tabs
        visible: page.total > 0
        x: 16
        y: hero.y + hero.height + (warn.visible ? warn.height + 12 : 10)
        spacing: 6
        Repeater {
            model: [
                { key: "imp", text: dl("Öne çıkanlar", "Highlights") + (page.b ? " · " + page.b.highlights.length : "") },
                { key: "all", text: dl("Tümü · ", "All · ") + page.total }
            ]
            delegate: Rectangle {
                readonly property bool on: page.tab === modelData.key
                width: tl.implicitWidth + 24; height: 26; radius: 13
                color: on ? pal.a(pal.cyan, 0.2) : (tm.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.04))
                border.width: on ? 1.5 : 1
                border.color: on ? pal.cyan : pal.a(pal.textDim, 0.3)
                Text { id: tl; anchors.centerIn: parent; text: modelData.text; color: parent.on ? pal.text : pal.textDim; font.pixelSize: 11; font.weight: Font.DemiBold }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.tab = modelData.key }
            }
        }
    }

    ListView {
        id: pkgList
        visible: page.total > 0
        x: 12
        y: tabs.y + tabs.height + 6
        width: page.width - 24
        height: footer.y - y - 10
        clip: true
        spacing: 1
        boundsBehavior: Flickable.StopAtBounds
        model: page.listModel
        delegate: Item {
            width: pkgList.width
            height: 28
            Rectangle {
                anchors.fill: parent
                radius: 8
                color: pm.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
            }
            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true }
            Rectangle {
                x: 10; anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: page.colorOf(modelData)
            }
            Text {
                x: 24
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24 - vers.implicitWidth - 18
                text: modelData.name + (modelData.aur ? "  ·AUR" : "")
                color: pal.text
                font.pixelSize: 12
                elide: Text.ElideRight
            }
            Text {
                id: vers
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "<font color='" + pal.textDim + "'>" + modelData.old.replace(/^[0-9]+:/, "") + "</font>  →  " + modelData.ver.replace(/^[0-9]+:/, "")
                textFormat: Text.StyledText
                color: pal.green
                font.pixelSize: 11
                font.family: "monospace"
            }
        }
        Text {
            anchors.centerIn: parent
            visible: pkgList.count === 0
            text: dl("Çekirdek, sürücü ya da Plasma güncellemesi yok.", "No kernel, driver or Plasma updates.")
            color: pal.textDim
            font.pixelSize: 12
        }
    }

    // ---------- Güncelle ----------
    Item {
        id: footer
        width: page.width
        height: 52
        y: page.height - height - 16
        Rectangle {
            id: goBtn
            anchors.horizontalCenter: parent.horizontalCenter
            width: 260; height: 52; radius: 26
            readonly property bool can: page.b !== null && !page.b.updating && (page.total > 0 || page.known)
            opacity: can ? 1 : 0.5
            scale: gm.pressed ? 0.96 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: pal.neon ? pal.a(pal.hotPink, gm.containsMouse ? 0.55 : 0.4) : pal.a(pal.cyan, gm.containsMouse ? 0.36 : 0.26) }
                GradientStop { position: 1; color: pal.neon ? pal.a(pal.violet, gm.containsMouse ? 0.55 : 0.4) : pal.a(pal.eq3, gm.containsMouse ? 0.36 : 0.26) }
            }
            border.width: 1.5
            border.color: pal.neon ? pal.hotPink : pal.cyan
            Row {
                anchors.centerIn: parent
                spacing: 10
                NeonGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20; height: 20
                    color: "white"
                    lineWidth: 2.2
                    path: "M12 20 L12 5 M6 11 L12 5 L18 11 M5 20 L19 20"
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: page.b && page.b.updating ? dl("Konsole açık…", "Konsole open…") : page.total > 0 ? dl("Güncelle", "Update") : dl("Yine de güncelle", "Update anyway")
                        color: "white"
                        font.family: page.retroFont
                        font.weight: Font.DemiBold
                        font.pixelSize: 15
                    }
                    Text {
                        text: page.b && page.b.updating ? dl("bitince sayı yenilenir", "count refreshes when done") : dl("Konsole açılır, şifreyi sen girersin", "Opens Konsole; you enter the password")
                        color: pal.a(pal.text, 0.75)
                        font.pixelSize: 10
                    }
                }
            }
            MouseArea {
                id: gm
                anchors.fill: parent
                hoverEnabled: true
                enabled: goBtn.can
                cursorShape: Qt.PointingHandCursor
                onClicked: { page.closeRequested(); page.b.runUpdate(); }
            }
        }
    }
}
