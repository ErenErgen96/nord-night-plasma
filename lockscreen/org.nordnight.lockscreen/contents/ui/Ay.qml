import QtQuick

// Gerçek evresiyle ay. Saatte bir yeniden çizilir, başka zaman hiç çizilmez.
Item {
    id: ay
    property color renk: "#eceff4"
    property color golge: "#3b4252"
    property real parilti: 0.25          // hale (müzikle hafifçe büyür)
    property real evre: 0                // 0 yeni ay, 0.5 dolunay, 1 yeni ay
    property real gercekEvre: 0          // v7: gökteki gerçek evre (kurtlar bakar)

    // 6 Ocak 2000 18:14 UTC yeni ay; kavuşum ayı 29,53 gün
    function hesapla() {
        var gun = (Date.now() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000;
        var e = (gun / 29.530588853) % 1;
        e = e < 0 ? e + 1 : e;
        gercekEvre = e;
        // v7: hiçbir gece aysız kalmasın: yeni aya çok yakın günlerde ince bir hilal kalır
        evre = Math.max(0.075, Math.min(0.925, e));
    }
    Component.onCompleted: hesapla()
    Timer { interval: 3600000; running: true; repeat: true; onTriggered: ay.hesapla() }

    // hale: yumuşak ışık, müzikle hafifçe genişler (yalnızca ölçek değişir, yeniden çizim yok)
    Canvas {
        id: hale
        anchors.centerIn: parent
        width: parent.width * 3.2; height: width
        scale: 1 + ay.parilti * 0.25
        opacity: 0.35 + 0.65 * (1 - Math.abs(ay.evre - 0.5) * 1.6)
        property color c: ay.renk
        onCChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var r = width / 2;
            var g = ctx.createRadialGradient(r, r, r * 0.28, r, r, r);
            g.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.22));
            g.addColorStop(0.35, Qt.rgba(c.r, c.g, c.b, 0.08));
            g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);
        }
    }
    Canvas {
        id: cv
        anchors.fill: parent
        property real e: ay.evre
        property color c1: ay.renk
        property color c2: ay.golge
        onEChanged: requestPaint()
        onC1Changed: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var r = Math.min(width, height) / 2 - 1, cx = width / 2, cy = height / 2;
            if (r <= 0) return;
            // karanlık disk (çok soluk: gökyüzü görünsün)
            ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2);
            ctx.fillStyle = Qt.rgba(c2.r, c2.g, c2.b, 0.35); ctx.fill();
            // aydınlık kısım: dış yarım daire + sonlandırıcı elips
            var waxing = e < 0.5;
            var k = Math.cos(e * 2 * Math.PI);          // 1 yeni, -1 dolunay
            ctx.beginPath();
            ctx.save();
            ctx.translate(cx, cy);
            if (!waxing) ctx.scale(-1, 1);
            ctx.arc(0, 0, r, -Math.PI / 2, Math.PI / 2, false);    // sağ yarı
            ctx.scale(Math.max(0.001, Math.abs(k)), 1);
            ctx.arc(0, 0, r, Math.PI / 2, -Math.PI / 2, k > 0);
            ctx.restore();
            ctx.closePath();
            ctx.fillStyle = Qt.rgba(c1.r, c1.g, c1.b, 0.95);
            ctx.fill();
            // denizler: birkaç soluk leke (yalnızca aydınlık kısımda görünür)
            ctx.save();
            ctx.clip();
            ctx.fillStyle = Qt.rgba(c2.r, c2.g, c2.b, 0.08);
            var lek = [[-0.35, -0.30, 0.22], [0.25, -0.38, 0.15], [0.12, 0.10, 0.26], [-0.40, 0.30, 0.16], [0.45, 0.35, 0.13], [-0.05, 0.55, 0.12]];
            for (var i = 0; i < lek.length; i++) {
                ctx.beginPath();
                ctx.arc(cx + lek[i][0] * r, cy + lek[i][1] * r, lek[i][2] * r, 0, Math.PI * 2);
                ctx.fill();
            }
            ctx.restore();
        }
    }
}
