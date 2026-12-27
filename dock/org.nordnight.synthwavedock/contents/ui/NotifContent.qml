import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Bildirim geçmişi penceresi: neon kartlar, tek tek kapatma, hepsini temizleme.
Island {
    id: nc
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property var backend: null
    property string retroFont: ""
    signal closeRequested()
    signal openSettings()

    width: 400
    height: 500
    radius: 22
    borderWidth: 2
    pad: 0
    fillOpacity: 0.95

    SynthColors { id: pal }

    function plain(s) {
        return String(s || "").replace(/<br\s*\/?>/gi, " ").replace(/<[^>]*>/g, "")
            .replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;/g, "'");
    }
    function ago(d) {
        if (!d) return "";
        var s = Math.max(0, (Date.now() - new Date(d).getTime()) / 1000);
        if (s < 60) return dl("şimdi", "now");
        if (s < 3600) return dl(Math.floor(s / 60) + " dk önce", Math.floor(s / 60) + " min ago");
        if (s < 86400) return dl(Math.floor(s / 3600) + " sa önce", Math.floor(s / 3600) + " h ago");
        var g = Math.floor(s / 86400);
        return dl(g + " gün önce", g + (g === 1 ? " day ago" : " days ago"));
    }

    Text {
        x: 20; y: 18
        text: dl("BİLDİRİMLER", "NOTIFICATIONS")
        color: pal.cyan
        font.family: nc.retroFont
        font.weight: pal.weight
        font.pixelSize: 15
        font.letterSpacing: 2
    }
    Text {
        x: 20; y: 40
        text: nc.backend && nc.backend.total > 0 ? dl(nc.backend.total + " bildirim", nc.backend.total + (nc.backend.total === 1 ? " notification" : " notifications")) : dl("Sessiz bir gece", "A quiet night")
        color: pal.textDim
        font.pixelSize: 12
    }
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 20
        visible: nc.backend && nc.backend.total > 0
        width: clearText.implicitWidth + 28
        height: 30
        radius: 15
        color: clearMouse.containsMouse ? pal.a(pal.pink, 0.25) : pal.a(pal.pink, 0.12)
        border.width: 1.5
        border.color: pal.hotPink
        Text { id: clearText; anchors.centerIn: parent; text: dl("Hepsini temizle", "Clear all"); color: pal.text; font.pixelSize: 12 }
        MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nc.backend.clearAll() }
    }
    Rectangle { x: 16; y: 66; width: nc.width - 32; height: 1; color: pal.a(pal.violet, 0.4) }

    ListView {
        id: list
        x: 10; y: 74
        width: nc.width - 20
        height: footer.y - y - 6
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: nc.backend ? nc.backend.model : null
        delegate: Item {
            id: card
            required property int index
            required property var model
            width: list.width
            height: Math.max(64, textCol.implicitHeight + 20)
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: cardMouse.containsMouse ? pal.a(pal.cyan, 0.1) : pal.a(pal.deep, 0.6)
                border.width: 1
                border.color: pal.a(pal.violet, 0.5)
            }
            Kirigami.Icon {
                x: 12; y: 12
                width: 32; height: 32
                source: card.model.applicationIconName || card.model.iconName || "preferences-desktop-notification-bell"
            }
            Column {
                id: textCol
                x: 54; y: 10
                width: card.width - 54 - 34
                spacing: 2
                Text {
                    width: parent.width
                    text: (card.model.applicationName || "") + (card.model.created ? "  ·  " + nc.ago(card.model.updated || card.model.created) : "")
                    color: pal.textDim
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: nc.plain(card.model.summary)
                    color: pal.text
                    font.pixelSize: 14
                    font.bold: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: nc.plain(card.model.body)
                    color: pal.text
                    opacity: 0.85
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
            MouseArea {
                id: cardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { nc.backend.activate(card.index); nc.closeRequested(); }
            }
            Rectangle {   // kapat
                anchors.right: parent.right
                anchors.rightMargin: 8
                y: 8
                width: 22; height: 22; radius: 11
                visible: cardMouse.containsMouse || xMouse.containsMouse
                color: xMouse.containsMouse ? pal.a(pal.red, 0.4) : Qt.rgba(1, 1, 1, 0.08)
                NeonGlyph { anchors.centerIn: parent; width: 12; height: 12; color: pal.hotPink; lineWidth: 2.2; path: "M5 5 L19 19 M19 5 L5 19" }
                MouseArea { id: xMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nc.backend.close(card.index) }
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 40
            visible: list.count === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: dl("Hiç bildirim yok.\nKroko bile sessiz.", "No notifications.\nEven Kroko is quiet.")
            color: pal.textDim
            font.pixelSize: 14
        }
    }

    Item {
        id: footer
        x: 16
        width: nc.width - 32
        height: 46
        y: nc.height - height - 10
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: setText.implicitWidth + 36
            height: 34
            radius: 17
            color: setMouse.containsMouse ? pal.a(pal.violet, 0.3) : pal.a(pal.violet, 0.15)
            border.width: 1.5
            border.color: pal.violet
            Text { id: setText; anchors.centerIn: parent; text: dl("Bildirim ayarları", "Notification settings"); color: pal.text; font.pixelSize: 13 }
            MouseArea { id: setMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nc.openSettings() }
        }
    }

    Keys.onEscapePressed: nc.closeRequested()
}
