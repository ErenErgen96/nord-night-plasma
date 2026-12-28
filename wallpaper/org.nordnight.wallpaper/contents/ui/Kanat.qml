import QtQuick

// Nord Gece v8.1: yandan uçan bir kuşun kanadı. (0,0) omuz; kuş sağa bakar.
// Kanat iki parçadır: gövdeye yakın "ic" ve uçtaki "dis". Yollar kanat dimdik yukarıdayken çizilir;
// kanat inip kalktıkça dikey ölçekleri değişir (bize doğru ve bizden uzağa açılan bir kanadın yandan
// görünüşü). Kalkarken ucu geriden gelir ve biraz toplanır, inerken açılır ve düzleşir.
// guc 1: tam çırpar, 0: kanatları "suzul" açısında açık tutup süzülür.
Item {
    id: k
    width: 0; height: 0
    property real u: 1
    property real boy: 5                 // iç parçanın uzunluğu (u)
    property string ic: ""
    property string dis: ""
    property string desenIc: ""          // kanadın üstündeki bantlar, benekler (çizgi)
    property string desenDis: ""
    property real desenKalin: 0.4
    property real faz: 0
    property real guc: 1
    property real genlik: 0.95           // omuzun salınımı (radyan)
    property real suzul: 0.32            // süzülürken kanadın yukarı açısı (radyan)
    property real egik: 0.12             // kanadın geriye yatıklığı
    property color renk: "#000000"
    property color renkUc: renk
    property color renkDesen: "#000000"

    readonly property real sn: Math.sin(faz)
    readonly property real cs: Math.cos(faz)
    readonly property real a1: suzul * (1 - 0.6 * guc) + genlik * guc * sn
    readonly property real a2: a1 - (0.70 * cs - 0.12) * guc - 0.12 * (1 - guc)
    function kis(v) { return Math.abs(v) < 0.06 ? (v < 0 ? -0.06 : 0.06) : v; }   // tam yandan bakınca da ince bir çizgi kalır
    readonly property real y1: kis(Math.sin(a1))
    readonly property real y2: kis(Math.sin(a2) * (1 - 0.28 * guc * Math.max(0, cs)))   // kalkarken toplanır
    readonly property real geri: egik + 0.16 * guc * Math.max(0, cs)                    // ve ucu geride kalır
    Item {
        x: -k.boy * k.geri * k.u; y: -k.boy * k.y1 * k.u
        transform: Scale { yScale: k.y2 }
        Sekil { u: k.u; renk: k.renkUc; d: k.dis }
        Sekil { visible: k.desenDis !== "" && opacity > 0.02; opacity: Math.min(1, (Math.abs(k.y2) - 0.12) * 4); u: k.u; renk: k.renkDesen; cizgi: k.desenKalin; d: k.desenDis }
    }
    Item {
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, k.geri, 0, 0,  0, k.y1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1) }
        Sekil { u: k.u; renk: k.renk; d: k.ic }
        Sekil { visible: k.desenIc !== "" && opacity > 0.02; opacity: Math.min(1, (Math.abs(k.y1) - 0.12) * 4); u: k.u; renk: k.renkDesen; cizgi: k.desenKalin; d: k.desenIc }
    }
}
