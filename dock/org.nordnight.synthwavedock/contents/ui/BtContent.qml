import QtQuick
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Kontrol panelinin Bluetooth sayfası: aç/kapat, eşleşmiş cihazlar (tıkla: bağlan / kes), pil yüzdesi.
// Yeni cihaz eşleme Plasma'nın kendi sihirbazında yapılır (şifre/onay ekranı orada).
Item {
    id: page
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }
    property var backend: null        // BluetoothBackend
    property string retroFont: ""
    signal back()
    signal openSettings()
    signal pairNew()

    SynthColors { id: pal }

    readonly property bool present: backend !== null && backend.present
    readonly property bool on: present && backend.on
    readonly property var devices: backend ? backend.devices : []
    readonly property string busy: backend ? backend.busyAddress : ""

    BackButton { x: 12; y: 16; onClicked: page.back() }
    Text {
        x: 52; y: 18
        text: "BLUETOOTH"
        color: pal.cyan
        font.family: page.retroFont
        font.weight: pal.weight
        font.pixelSize: 15
        font.letterSpacing: 2
    }
    Text {
        x: 52; y: 40
        text: !page.present ? dl("Bluetooth adaptörü bulunamadı", "No Bluetooth adapter found") : !page.on ? dl("Kapalı", "Off")
            : page.backend.connectedCount > 0
                ? dl(page.backend.connectedCount + " cihaz bağlı", page.backend.connectedCount + (page.backend.connectedCount === 1 ? " device" : " devices") + " connected")
                : dl("Açık, bağlı cihaz yok", "On, no devices connected")
        color: pal.textDim
        font.pixelSize: 12
    }
    NeonSwitch {
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 22
        checked: page.on
        enabled: page.present
        onToggled: page.backend.setOn(!page.on)
    }

    Rectangle { x: 16; y: 66; width: page.width - 32; height: 1; color: pal.a(pal.violet, 0.4) }

    ListView {
        id: devList
        x: 10; y: 74
        width: page.width - 20
        height: btFooter.y - y - 6
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: page.on ? page.devices : []
        delegate: Item {
            id: row
            width: devList.width
            height: 48
            readonly property bool isBusy: page.busy === modelData.address
            Rectangle {
                anchors.fill: parent
                radius: 12
                color: modelData.connected ? pal.a(pal.pink, 0.16) : (rowMouse.containsMouse ? pal.a(pal.cyan, 0.1) : "transparent")
                border.width: modelData.connected ? 1.5 : 0
                border.color: pal.hotPink
            }
            NeonGlyph {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20
                color: modelData.connected ? pal.hotPink : pal.cyan
                path: {
                    var i = String(modelData.icon);
                    if (i.indexOf("headset") !== -1 || i.indexOf("headphone") !== -1 || i.indexOf("audio") !== -1)
                        return "M4 15 L4 12 A8 8 0 0 1 20 12 L20 15 M4 14 L7 14 L7 20 L4 20 Z M20 14 L17 14 L17 20 L20 20 Z";
                    if (i.indexOf("mouse") !== -1)
                        return "M12 3 A5 5 0 0 1 17 8 L17 16 A5 5 0 0 1 7 16 L7 8 A5 5 0 0 1 12 3 Z M12 3 L12 9";
                    if (i.indexOf("keyboard") !== -1)
                        return "M3 7 L21 7 L21 17 L3 17 Z M6 10 L7 10 M10 10 L11 10 M14 10 L15 10 M18 10 L18 10 M7 14 L17 14";
                    if (i.indexOf("phone") !== -1)
                        return "M8 3 L16 3 L16 21 L8 21 Z M11 18 L13 18";
                    if (i.indexOf("joystick") !== -1 || i.indexOf("gaming") !== -1 || i.indexOf("input-gaming") !== -1)
                        return "M6 9 L18 9 A4 4 0 0 1 18 17 L15 17 L13 15 L11 15 L9 17 L6 17 A4 4 0 0 1 6 9 Z M7 13 L10 13 M8.5 11.5 L8.5 14.5 M15.5 12 L15.5 12 M17 14 L17 14";
                    return "M6.5 7.5 L17 16.5 L12 21 V3 L17 7.5 L6.5 16.5";
                }
            }
            Column {
                x: 48
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 48 - actionText.width - 24
                Text {
                    width: parent.width
                    text: modelData.name
                    color: modelData.connected ? "white" : pal.text
                    font.pixelSize: 14
                    elide: Text.ElideRight
                }
                Text {
                    visible: modelData.connected || row.isBusy || modelData.battery >= 0
                    text: row.isBusy ? (modelData.connected ? dl("Kesiliyor…", "Disconnecting…") : dl("Bağlanıyor…", "Connecting…"))
                        : (modelData.connected ? dl("Bağlı", "Connected") : dl("Eşleşmiş", "Paired"))
                          + (modelData.battery >= 0 ? dl(" · pil %" + modelData.battery, " · battery " + modelData.battery + "%") : "")
                    color: row.isBusy ? pal.amber : modelData.connected ? pal.green : pal.textDim
                    font.pixelSize: 11
                }
            }
            Text {
                id: actionText
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: rowMouse.containsMouse && !row.isBusy
                text: modelData.connected ? dl("Kes", "Disconnect") : dl("Bağlan", "Connect")
                color: modelData.connected ? pal.hotPink : pal.cyan
                font.pixelSize: 12
                font.bold: true
            }
            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: page.busy === ""
                onClicked: page.backend.toggleDevice(modelData.address)
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 40
            visible: devList.count === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: !page.present ? dl("Bilgisayarda Bluetooth görünmüyor ya da bluetooth servisi kapalı.", "No Bluetooth found on this computer, or the bluetooth service is off.")
                : !page.on ? dl("Bluetooth kapalı. Sağ üstteki anahtarla aç.", "Bluetooth is off. Turn it on with the switch at the top right.")
                : dl("Eşleşmiş cihaz yok. Aşağıdan yeni cihaz eşleyebilirsin.", "No paired devices. You can pair a new one below.")
            color: pal.textDim
            font.pixelSize: 13
        }
    }

    Row {
        id: btFooter
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.height - height - 14
        spacing: 10
        PillButton { text: dl("Yeni cihaz eşle", "Pair new device"); enabled: page.on; onClicked: page.pairNew() }
        PillButton { text: dl("Bluetooth ayarları", "Bluetooth Settings"); onClicked: page.openSettings() }
    }
}
