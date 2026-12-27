import QtQuick

// Disko topunun panele düşen ışık benekleri. Fareyi engellemez, yazıların okunmasını
// bozmasın diye soluk. Kendi zamanlayıcısı yok; phase dışarıdan artar.
Item {
    id: lights
    property real phase: 0
    property bool dancing: false
    property int count: 22
    enabled: false                    // tıklamaları alttakine bırak

    SynthColors { id: pal }
    readonly property var tints: [pal.hotPink, pal.cyan, "#ffffff", pal.violet, pal.sunTop, pal.cyan, "#ffffff", pal.pink]

    Repeater {
        model: lights.count
        delegate: Item {
            id: speck
            // her benek için sabit rastgele başlangıç (index'ten türetilir)
            readonly property real u: (index * 0.6180339) % 1
            readonly property real v: 0.06 + ((index * 0.3819660 + 0.17) % 1) * 0.9
            readonly property real sz: 3 + ((index * 7) % 4)
            readonly property real speed: 0.55 + ((index * 3) % 4) * 0.12
            // top döndükçe benekler yana kayar, kenardan çıkıp öbür yandan girer
            readonly property real px: (u + lights.phase * speed) % 1.15 - 0.075
            readonly property real tw: Math.sin((lights.phase * 9 + index * 1.7) * 3.14159)
            readonly property color tint: lights.tints[index % lights.tints.length]
            x: px * lights.width
            y: v * lights.height + Math.sin(lights.phase * 6.283 + index) * 4
            // kenarlarda sön, arada parılda
            opacity: Math.min(1, Math.min(px, 1 - px) * 8) * (0.5 + 0.3 * tw) * (lights.dancing ? 1.3 : 1)
            visible: opacity > 0.02
            Rectangle {   // hale
                anchors.centerIn: parent
                width: speck.sz * 3.2; height: width
                radius: width / 2
                color: speck.tint
                opacity: 0.18
            }
            Rectangle {   // parlak çekirdek: aynadan yansıyan küçük kare
                anchors.centerIn: parent
                width: speck.sz * (lights.dancing ? 1.3 : 1); height: width
                radius: 1
                rotation: 45
                color: Qt.lighter(speck.tint, 1.35)
            }
        }
    }
}
