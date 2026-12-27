import QtQuick

// Nord Gece v7: kış uykusundan yarı uyanmış bir boz ayı, yandan. (0,0) noktası arka ayaklarının dibi.
// "u" bir birimin piksel boyu (dört ayak üstünde boyu ~15u, uzunluğu ~28u).
// dikK 0..1: dört ayaktan arka ayakları üstüne doğrulur (sırtını ağaca sürterken, tabelaya yaslanırken).
// basAci: başın açısı (derece, - yukarı: esnerken, aya bakarken). agiz 0..1: esneme.
// pati 0..1: ön patisini kaldırıp vurur (buz deliği, odun yığını). adim: yürüyüş evresi (radyan).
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
    readonly property real sa: Math.sin(adim)
    readonly property real ca: Math.cos(adim)
    rotation: a.egim

    // arka bacaklar (uzaktaki koyu)
    Repeater {
        model: 2
        Rectangle {
            required property int index
            x: -a.u * (8.5 - index * 1.6); y: -a.u * 7.5
            width: a.u * 3.4; height: a.u * 7.8; radius: a.u * 1.4
            color: index === 0 ? a.koyu : a.renk
            transformOrigin: Item.Top
            rotation: a.yuruyor ? 18 * a.sa * (index === 0 ? 1 : -1) : (a.dikK > 0.5 ? -6 : 0)
            z: index === 0 ? -1 : 0
        }
    }
    // gövde, ön bacaklar ve baş: kalçanın etrafında döner (doğrulma)
    Item {
        transform: Rotation { origin.x: -a.u * 7; origin.y: -a.u * 7; angle: -80 * a.dikK }
        // uzaktaki ön bacak
        Rectangle {
            x: a.u * 5.0; y: -a.u * 7.5
            width: a.u * 3.2; height: a.u * 7.8; radius: a.u * 1.4
            color: a.koyu
            transformOrigin: Item.Top
            rotation: a.yuruyor ? -18 * a.sa : a.onKol * a.dikK - 8 * a.dikK
        }
        // gövde: omuzda kambur
        Rectangle { x: -a.u * 12.0; y: -a.u * 15.0; width: a.u * 23.0; height: a.u * 10.0; radius: a.u * 5.0; color: a.renk }
        Rectangle { x: a.u * 1.0; y: -a.u * 16.6; width: a.u * 10.0; height: a.u * 7.0; radius: a.u * 3.5; color: a.renk }   // kambur
        Rectangle { x: -a.u * 13.0; y: -a.u * 13.0; width: a.u * 3.0; height: a.u * 2.6; radius: width / 2; color: a.koyu }  // kuyruk
        // yakındaki ön bacak: pati kaldırır
        Rectangle {
            x: a.u * 6.6; y: -a.u * 7.8
            width: a.u * 3.6; height: a.u * 8.1; radius: a.u * 1.5
            color: a.renk
            transformOrigin: Item.Top
            rotation: a.yuruyor ? 18 * a.sa : a.onKol * a.dikK - 70 * a.pati * (1 - a.dikK)
            Rectangle { x: -a.u * 0.2; y: parent.height - a.u * 1.4; width: a.u * 4.2; height: a.u * 1.6; radius: height / 2; color: a.koyu }   // pençe
        }
        // baş
        Item {
            x: a.u * 11.0; y: -a.u * 12.5
            transform: Rotation { origin.x: -a.u * 1.5; origin.y: a.u * 1.0; angle: a.basAci }
            Rectangle { x: -a.u * 3.0; y: -a.u * 3.4; width: a.u * 7.2; height: a.u * 6.0; radius: a.u * 2.8; color: a.renk }
            Rectangle { x: -a.u * 2.0; y: -a.u * 4.6; width: a.u * 2.4; height: a.u * 2.4; radius: width / 2; color: a.renk }   // kulak
            Rectangle { x: -a.u * 1.4; y: -a.u * 4.0; width: a.u * 1.1; height: a.u * 1.1; radius: width / 2; color: a.koyu }
            Rectangle { x: a.u * 3.0; y: -a.u * 1.2; width: a.u * 3.4; height: a.u * 2.6; radius: a.u * 1.2; color: a.burun }   // burun
            Rectangle { x: a.u * 5.6; y: -a.u * 1.2; width: a.u * 1.1; height: a.u * 1.0; radius: a.u * 0.4; color: "#15171b" }
            Rectangle {   // gözler: uykulu, yarı kapalı
                x: a.u * 1.6; y: -a.u * 1.9
                width: Math.max(1.2, a.u * 0.8); height: Math.max(1, a.u * (a.agiz > 0.3 ? 0.15 : 0.45)); radius: height / 2
                color: "#15171b"
            }
            Rectangle {   // esnerken açılan alt çene
                visible: a.agiz > 0.03
                x: a.u * 2.4; y: a.u * 1.0
                width: a.u * 3.8; height: a.u * 1.4; radius: height / 2
                color: a.burun
                transformOrigin: Item.Left
                rotation: 38 * a.agiz
                Rectangle { x: 0; y: -a.u * 0.9; width: parent.width * 0.85; height: a.u * 1.0 * a.agiz; radius: height / 2; color: "#6a3a3e" }
            }
        }
    }
}
