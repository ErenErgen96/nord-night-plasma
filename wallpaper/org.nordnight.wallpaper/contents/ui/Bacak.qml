import QtQuick

// Nord Gece v8.1: iki eklemli bacak. (0,0) kalça ya da omuz; bacak aşağı uzanır, hayvan sağa bakar.
// a1, a2: üst ve alt parçanın açısı (derece, + geriye). yuruyor iken "faz" ile adım atar: ayak öne
// giderken diz bükülüp yerden kalkar, geriye giderken düz basar.
Item {
    id: b
    width: 0; height: 0
    property real u: 1
    property real l1: 2.6                // üst ve alt parçanın boyu (u)
    property real l2: 2.4
    property real w0: 1.8                // kalça, diz, bilek kalınlığı (u)
    property real w1: 0.9
    property real w2: 0.6
    property real patiDuz: 0.8           // 1: pati hep yere paralel, 0: bacakla birlikte döner
    property real pl: 1.1                // patinin boyu ve yüksekliği (u)
    property real ph: 0.55
    property real a1: 0
    property real a2: 0
    property bool yuruyor: false
    property real faz: 0
    property real acik: 22               // adımın genişliği (derece)
    property real diz: 40                // öne giderken bükülme (derece)
    property color renk: "#000000"
    property color renkAlt: renk
    property color renkPati: renkAlt
    property string ekPati: ""           // pençe gibi ek çizim (patinin yerinde)
    property color renkEk: "#000000"

    function kapsul(a, c, L) {
        var p = a / 2, q = c / 2;
        return "M" + (-p) + " 0A" + p + " " + p + " 0 0 1 " + p + " 0L" + q + " " + L + "A" + q + " " + q + " 0 0 1 " + (-q) + " " + L + "Z";
    }
    function pati() {
        var h = ph, l = pl, s = -w2 / 2;
        return "M" + (s + h * 0.2) + " " + (h * 0.5) + "C" + (s - h * 0.3) + " " + (h * 0.5) + " " + (s - h * 0.25) + " " + (-h * 0.3) + " " + s + " " + (-h * 0.7)
             + "C" + (s + l * 0.4) + " " + (-h) + " " + (s + l) + " " + (-h * 0.9) + " " + (s + l) + " " + (h * 0.5) + "Z";
    }
    rotation: a1 + (yuruyor ? acik * Math.sin(faz) : 0)
    readonly property real bukum: yuruyor ? diz * Math.max(0, -Math.cos(faz)) : 0
    Item {
        y: b.l1 * b.u
        rotation: b.a2 + b.bukum
        Sekil { u: b.u; renk: b.renkAlt; d: b.kapsul(b.w1, b.w2, b.l2 - Math.max(b.ph, b.w2) / 2) }
        Item {
            y: (b.l2 - b.ph / 2) * b.u
            rotation: -(b.a1 + b.a2 + (b.yuruyor ? b.acik * Math.sin(b.faz) : 0) + b.bukum * 0.55) * b.patiDuz
            Sekil { u: b.u; renk: b.renkPati; d: b.pati() }
            Sekil { visible: b.ekPati !== ""; u: b.u; renk: b.renkEk; d: b.ekPati }
        }
    }
    Sekil { u: b.u; renk: b.renk; d: b.kapsul(b.w0, b.w1, b.l1) }
}
