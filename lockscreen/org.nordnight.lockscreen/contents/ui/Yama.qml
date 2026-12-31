import QtQuick

// Oda resminin bir parçasının başka hâli (gitarsız duvar, açılan kapı): aynı ışık karışımı, kendi resimleri.
Item {
    id: y
    property var oda; property string ad: ""; property rect yer; property real gor: 0; property int kare: 0; property int kareN: 1
    property bool iste: gor > 0.001
    property bool yukle: false                    // bir kez yüklenince kalır: her olayda yeniden yüklemek belleği şişiriyordu
    onIsteChanged: if (iste) yukle = true
    Component.onCompleted: if (iste) yukle = true
    x: yer.x * oda.width; y: yer.y * oda.height; width: yer.width * oda.width; height: yer.height * oda.height
    visible: gor > 0.001
    opacity: gor
    component R: Image { visible: false; asynchronous: true; cache: false; smooth: true }
    R { id: a; source: y.yukle && y.oda.geceVar ? Qt.resolvedUrl("resim/y/" + y.ad + "_atesA.jpg") : "" }
    R { id: b; source: y.yukle && y.oda.geceVar ? Qt.resolvedUrl("resim/y/" + y.ad + "_atesB.jpg") : "" }
    R { id: l; source: y.yukle && y.oda.geceVar ? Qt.resolvedUrl("resim/y/" + y.ad + "_lamba.jpg") : "" }
    R { id: m; source: y.yukle && y.oda.geceVar ? Qt.resolvedUrl("resim/y/" + y.ad + "_ay.jpg") : "" }
    R { id: g; source: y.yukle && y.oda.gunVar ? Qt.resolvedUrl("resim/y/" + y.ad + "_gun.jpg") : "" }
    R { id: u; source: y.yukle && y.oda.gunVar ? Qt.resolvedUrl("resim/y/" + y.ad + "_gunes.jpg") : "" }
    R { id: ma; source: y.yukle ? Qt.resolvedUrl("resim/y/" + y.ad + "_m.png") : "" }
    readonly property bool hazir: ma.status === Image.Ready && (!oda.geceVar || (a.status === Image.Ready && b.status === Image.Ready && m.status === Image.Ready)) && (!oda.gunVar || g.status === Image.Ready)
    ShaderEffect {
        anchors.fill: parent
        visible: y.hazir
        property vector4d bolge: Qt.vector4d(y.yer.x, y.yer.y, y.yer.width, y.yer.height)
        property point krk: Qt.point(y.kare, y.kareN)
        property real rA: y.oda.atesI * y.oda.atesK * (0.5 + 0.34 * y.oda.tr2); property real rB: y.oda.atesI * y.oda.atesK * (0.5 - 0.34 * y.oda.tr2)
        property real rL: y.oda.lamba; property real rAy: y.oda.ayI; property real rGun: y.oda.gunI * 1.45 * (0.10 + 0.90 * y.oda.perde); property real rGunes: y.oda.gunI * 7.0 * y.oda.perde * (y.oda.s ? y.oda.s.gunesK : 1)
        property var tA: a; property var tB: b; property var tL: l; property var tAy: m; property var tGun: g; property var tGunes: u; property var maske: ma
        fragmentShader: Qt.resolvedUrl("shaders/yama.frag.qsb")
    }
}
