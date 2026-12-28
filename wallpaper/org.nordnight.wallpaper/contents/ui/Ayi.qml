import QtQuick

// Nord Gece v7: kış uykusundan yarı uyanmış bir boz ayı, yandan. (0,0) noktası arka ayaklarının dibi.
// "u" bir birimin piksel boyu (dört ayak üstünde boyu ~15u, uzunluğu ~28u).
// dikK 0..1: dört ayaktan arka ayakları üstüne doğrulur (sırtını ağaca sürterken, tabelaya yaslanırken).
// basAci: başın açısı (derece, - yukarı: esnerken, aya bakarken). agiz 0..1: esneme.
// pati 0..1: ön patisini kaldırıp vurur (buz deliği, odun yığını). adim: yürüyüş evresi (radyan).
// v8.1: aynı kambur, uykulu ayı; ama gövdesi tek parça bir kürk, bacakları eklemli, patileri tırnaklı,
// burnunun, kulağının ve kürkünün ayrıntısı var (ön planda 400 pikselden uzun görünüyor).
Item {
    id: a
    width: 0; height: 0
    property real u: 1
    property int yon: 1
    property real dikK: 0
    property real basAci: 0
    property real agiz: 0
    property real pati: 0
    property real adim: 0
    property bool yuruyor: false
    property real egim: 0                // müzikte sersem sersem sallanır
    property real onKol: 60              // doğrulunca ön kolların açısı (gövdeye göre): 60 aşağı sarkar, 10 öne uzanır
    property color renk: "#5a4535"
    property color koyu: "#3e3026"
    property color burun: "#8a735e"

    property real en: 1                  // v8: baharda zayıf (dar), sonbaharda şişman (geniş)
    property real boyK: 1
    transform: Scale { xScale: a.yon * a.en; yScale: a.boyK }
    rotation: a.egim
    readonly property color acik: Qt.tint(renk, Qt.rgba(burun.r, burun.g, burun.b, 0.35))
    readonly property color uzak: Qt.tint(renk, Qt.rgba(koyu.r, koyu.g, koyu.b, 0.85))
    readonly property color kara: Qt.darker(koyu, 1.9)
    readonly property real yay: yuruyor ? 0.35 * Math.abs(Math.sin(adim)) : 0      // yürürken gövde hafif iner kalkar

    component Ayak: Bacak {
        u: a.u
        w1: 3.7; w2: 3.0; ph: 1.7; pl: 4.5
        acik: 17; diz: 34
        yuruyor: a.yuruyor
        ekPati: "M2.55 -.55C3.1 -.6 3.6 -.1 3.75 .8C3.3 .45 2.95 .25 2.6 .2ZM1.75 -.35C2.3 -.35 2.75 .1 2.85 .85C2.45 .55 2.1 .4 1.75 .4ZM.95 -.25C1.45 -.2 1.85 .2 1.95 .85C1.55 .6 1.25 .5 .95 .5Z"
        renkEk: Qt.tint(a.kara, Qt.rgba(a.burun.r, a.burun.g, a.burun.b, 0.75))
    }
    // uzaktaki arka bacak
    Ayak { x: -a.u * 6.6; y: -a.u * 7.6; w0: 5.0; l1: 3.8; l2: 3.8; a1: a.dikK > 0.5 ? -8 : -6; a2: a.dikK > 0.5 ? 4 : 10; faz: a.adim; renk: a.uzak; renkPati: a.koyu }
    // yakındaki arka bacak: doğrulunca gövdenin önünde kalır
    Ayak { x: -a.u * 8.2; y: -a.u * 7.6; w0: 6.4; l1: 3.8; l2: 3.8; a1: a.dikK > 0.5 ? -10 : -8; a2: a.dikK > 0.5 ? 6 : 14; faz: a.adim + Math.PI; renk: a.renk; renkPati: a.koyu; z: 1 }
    // gövde, ön bacaklar ve baş: kalçanın etrafında döner (doğrulma)
    Item {
        y: -a.u * a.yay
        transform: Rotation { origin.x: -a.u * 7; origin.y: -a.u * 7; angle: -80 * a.dikK }
        // uzaktaki ön bacak
        Ayak {
            x: a.u * 7.4; y: -a.u * 8.0; w0: 4.6; l1: 4.1; l2: 3.9
            a1: a.yuruyor ? 1 : a.onKol * a.dikK - 8 * a.dikK; a2: -16 * a.dikK; patiDuz: 0.8 * (1 - a.dikK)
            faz: a.adim + Math.PI * 0.5; renk: a.uzak; renkPati: a.koyu
        }
        // kuyruk
        Sekil { u: a.u; renk: a.uzak; d: "M-11.8 -13.2C-13 -13.5 -14 -12.7 -14 -11.6C-13.9 -10.6 -12.8 -10.2 -11.9 -10.6Z" }
        // gövde: sağrı, hafif çukur bel, omuzda kambur, sarkık karın
        Sekil { u: a.u; renk: a.renk; d: "M-12.9 -9.6C-13.2 -13 -10.8 -15.2 -7.4 -15.2C-4.6 -15.2 -2.4 -14.7 -.2 -15.2C1.8 -15.8 3.6 -17 6 -16.9C9.2 -16.7 11.8 -14.8 12 -11.6C12.1 -8.8 10.4 -6.4 7.8 -5.3C5.4 -4.5 2 -4 -1.6 -4C-5 -4 -8.6 -4.4 -10.6 -5.6C-12.2 -6.6 -12.8 -8 -12.9 -9.6Z" }
        Sekil { u: a.u; renk: a.koyu; opacity: 0.38; d: "M7.8 -5.3C5.4 -4.5 2 -4 -1.6 -4C-5 -4 -8.6 -4.4 -10.6 -5.6C-7.6 -5.8 -4.6 -5.9 -1.6 -6C2 -6.1 5 -6.4 8.6 -7.6C8.4 -6.6 8.2 -5.9 7.8 -5.3Z" }       // karnın gölgesi
        Sekil { u: a.u; renk: a.acik; opacity: 0.55; d: "M-11.4 -13.4C-10.2 -14.8 -8.8 -15.2 -7.4 -15.2C-4.6 -15.2 -2.4 -14.7 -.2 -15.2C1.8 -15.8 3.6 -17 6 -16.9C7.6 -16.8 9 -16.2 10.1 -15.3C8.4 -15.7 6.8 -15.8 5.2 -15.5C3.2 -15 1.6 -14 -.4 -13.8C-3 -13.6 -5 -14.2 -7.2 -14.2C-8.8 -14.2 -10.2 -13.9 -11.4 -13.4Z" }   // sırtına vuran ışık
        // kürk: kısa tutamlar (yakından görünür)
        Sekil { visible: a.u > 4; u: a.u; renk: a.koyu; opacity: 0.5; cizgi: 0.16
                d: "M2 -13.6l-.5 1.1M3.6 -14.4l-.6 1.2M5.4 -14.2l-.6 1.2M4.4 -12.6l-.6 1.1M7 -13.6l-.6 1.2M2.6 -11.8l-.5 1M8.4 -12.2l-.6 1.1M6 -11.6l-.6 1.1M-10.6 -11.6l-.5 1.1M-9.2 -12.8l-.5 1.1M-7.6 -12l-.5 1.1M-9 -10.2l-.5 1.1M-6 -13l-.5 1M-7 -9.8l-.5 1M-4 -9.4l-.5 .9M-1.6 -10.6l-.5 1M.4 -8.8l-.5 .9M-2.6 -7.6l-.5 .8M-3.4 -12l-.5 .9" }
        // baş
        Item {
            x: a.u * 11.0; y: -a.u * 12.5
            transform: Rotation { origin.x: -a.u * 1.5; origin.y: a.u * 1.0; angle: a.basAci }
            Sekil { u: a.u; renk: a.uzak; d: "M1.7 -3.4C1 -4.6 1.5 -5.7 2.6 -5.6C3.5 -5.4 3.7 -4.3 3.1 -3.2Z" }                       // uzaktaki kulak
            Item {   // esnerken açılan alt çene
                visible: a.agiz > 0.03
                x: a.u * 2.4; y: a.u * 1.1
                rotation: 36 * a.agiz
                Sekil { u: a.u; renk: a.burun; d: "M-.8 -.4L4 -.5C4.6 -.3 4.6 .5 4 .8C2.6 1.3 .8 1.4 -.8 1.1Z" }
                Sekil { u: a.u; renk: "#7a4044"; d: "M-.8 -1.6L3.7 -.8C4 -.5 3.9 -.2 3.6 -.1L-.6 .2Z" }
                Sekil { u: a.u; renk: "#b06a6c"; d: "M0 -.5C1.2 -.9 2.4 -.8 3.1 -.4C2.4 0 1.2 .1 0 .1Z" }
                Sekil { u: a.u; renk: "#e6dcc8"; d: "M3 -.35L3.3 -1.1L3.6 -.3Z" }
            }
            Sekil { u: a.u; renk: a.renk; d: "M-4 2.4C-4.8 -.2 -4.2 -3 -2.2 -4C-.6 -4.7 1.6 -4.5 2.9 -3.3C3.7 -2.5 4.3 -1.6 4.6 -.6C4.8 .6 4.2 1.8 3 2.4C1.2 3.4 -2 3.7 -4 2.4Z" }
            Sekil { u: a.u; renk: a.burun; d: "M2.9 -1.2C4 -1.9 5.6 -1.8 6.5 -1.2C7.1 -.7 7.1 .4 6.5 .9C5.4 1.6 3.8 2.1 2.4 2C1.9 .9 2.1 -.5 2.9 -1.2Z" }        // burun ve ağız
            Sekil { visible: a.agiz <= 0.3; u: a.u; renk: a.koyu; cizgi: 0.22; d: "M6.6 .1C6.5 .8 5.6 1.1 4.5 .9C4.1 .8 3.8 .6 3.6 .2" }
            Sekil { u: a.u; renk: "#15171b"; d: "M5.7 -1.7C6.4 -2 7.3 -1.7 7.4 -1C7.4 -.4 6.9 0 6.4 -.1C5.9 -.3 5.4 -1.2 5.7 -1.7Z" }
            Sekil { visible: a.u > 4; u: a.u; renk: "#ffffff"; opacity: 0.25; d: "M6 -1.6C6.4 -1.7 6.8 -1.6 7 -1.4C6.7 -1.3 6.3 -1.3 6 -1.6Z" }
            Sekil { u: a.u; renk: a.renk; d: "M-2.7 -3.1C-3.3 -4.6 -2.7 -6 -1.3 -6.1C.1 -6.1 .8 -4.9 .4 -3.4Z" }                      // yakındaki kulak
            Sekil { u: a.u; renk: a.koyu; d: "M-2 -3.5C-2.4 -4.5 -2 -5.3 -1.2 -5.3C-.4 -5.3 0 -4.6 -.3 -3.6Z" }
            // gözler: uykulu, yarı kapalı; üstünde ağır bir göz kapağı
            Rectangle {
                x: a.u * 1.7; y: -a.u * 2.0
                width: Math.max(1.2, a.u * 0.85); height: Math.max(1, a.u * (a.agiz > 0.3 ? 0.15 : 0.50)); radius: height / 2
                color: "#15171b"
                Rectangle { visible: a.u > 4 && a.agiz <= 0.3; x: parent.width * 0.58; y: parent.height * 0.22; width: parent.width * 0.20; height: width; radius: width / 2; color: "#ffffff"; opacity: 0.7 }
            }
            Sekil { visible: a.u > 4; u: a.u; renk: a.koyu; cizgi: 0.24; d: "M1.4 -1.9C1.8 -2.3 2.4 -2.3 2.8 -1.9" }
        }
        // yakındaki ön bacak: pati kaldırır
        Ayak {
            x: a.u * 8.4; y: -a.u * 8.2; w0: 5.2; l1: 4.2; l2: 4.0
            a1: a.yuruyor ? 1 : a.onKol * a.dikK - 70 * a.pati * (1 - a.dikK); a2: -20 * a.dikK - 14 * a.pati * (1 - a.dikK); patiDuz: 0.8 * (1 - a.dikK) * (1 - a.pati)
            faz: a.adim + Math.PI * 1.5; renk: a.renk; renkPati: a.koyu
        }
    }
}
