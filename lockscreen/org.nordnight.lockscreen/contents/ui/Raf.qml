import QtQuick

// Tren geçerken bardak rafı titrer: rafın olduğu küçük parça, bir iki piksel kayarak bir kez daha çizilir.
Item {
    id: r
    property var oda; property real titre: 0
    readonly property rect yer: Qt.rect(0.2935, 0.4315, 0.0690, 0.0235)
    x: yer.x * oda.width; y: yer.y * oda.height; width: yer.width * oda.width; height: yer.height * oda.height; z: 0.7
    visible: titre > 0.03; clip: true
    ShaderEffectSource {
        width: r.width; height: r.height
        sourceItem: r.visible ? r.oda.resimO : null; live: true; smooth: true
        sourceRect: Qt.rect(r.x, r.y, r.width, r.height)
        x: r.titre * r.oda.height * 0.0009 * Math.sin(r.oda.t * 61) ; y: r.titre * r.oda.height * 0.0008 * (Math.abs(Math.sin(r.oda.t * 47)) - 0.5)
    }
}
