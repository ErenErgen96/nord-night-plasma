import QtQuick

// Odada duran bir karakter ya da eşya: içindeki parçalar bir katmanda toplanır, sonra derinliğine göre
// eşyaların önüne ya da arkasına konur. x, y metre (y yerden yukarı), d kameradan uzaklık (metre).
Item {
    id: c
    property var oda: null
    property var is: oda ? oda.isik : null
    property real kx: 0
    property real ky: 0
    property real d: 7
    property int yon: 1                   // 1 sağa, -1 sola bakar
    property real yonG: yon               // dönerken aradan geçer (kâğıt kukla gibi)
    property real pay: 0                  // derinlik payı: bir eşyanın içine biraz gömülsün
    property real solM: 0.9; property real sagM: 0.9; property real ustM: 1.9; property real altM: 0.1
    property real gor: 1
    default property alias parcalar: kok.data
    readonly property real m: oda ? oda.mpx(d) : 100         // bir metre kaç piksel
    readonly property vector4d kare: Qt.vector4d(kx - solM, ky + ustM, solM + sagM, ustM + altM)
    readonly property alias katman: katK
    visible: gor > 0.004 && oda !== null
    opacity: gor
    z: 100 - d * 10
    x: oda ? oda.ex(kx - solM, d) : 0
    y: oda ? oda.ey(ky + ustM, d) : 0
    width: (solM + sagM) * m; height: (ustM + altM) * m
    Item {
        id: kat
        anchors.fill: parent
        Item { id: kok; x: c.solM * c.m; y: c.ustM * c.m; transform: Scale { xScale: c.yonG } }
    }
    // kat görünür durur, hideSource gizler: gizli bir öğenin içindeki parça sonradan görünür olunca Qt onu çizmiyor
    ShaderEffectSource { id: katK; sourceItem: kat; hideSource: true; visible: false; smooth: true }
    ShaderEffect {
        anchors.fill: parent
        property var source: katK
        property var derin: c.oda ? c.oda.derinTex : null
        property vector4d yerE: c.oda ? Qt.vector4d(c.x / c.oda.width, c.y / c.oda.height, c.width / c.oda.width, c.height / c.oda.height) : Qt.vector4d(0, 0, 1, 1)
        property real derinlik: c.d
        property real pay: c.pay
        property point px: Qt.point(1 / 3840, 1 / 2160)
        fragmentShader: Qt.resolvedUrl("shaders/karakter.frag.qsb")
    }
}
