import QtQuick
import "Parcalar.js" as T

// Kuklanın tek parçası. (0,0) noktası eklemdir; parça oradan döner. Renk resmi ve yüzey yönü resmi
// parca.frag'da o anki ışıkla (ateş, lamba, pencere) aydınlatılır.
Item {
    id: p
    property string ad: ""
    property var kr: null                 // Karakter
    property var rs: null                 // Resimler
    property real sol: 1                  // sönüklük (uzak taraftaki kol ve bacak biraz koyu)
    readonly property var o: T.P[ad] !== undefined ? T.P[ad] : [1, 1, 0, 0, 100]
    readonly property real k: kr ? kr.m / o[4] : 1
    width: 0; height: 0
    ShaderEffect {
        visible: p.ad !== "" && p.kr !== null
        x: -p.o[2] * p.k; y: -p.o[3] * p.k; width: p.o[0] * p.k; height: p.o[1] * p.k
        property var alb: p.rs ? p.rs.al(p.ad) : null
        property var nor: p.rs ? p.rs.al(p.ad + "_n") : null
        property vector4d kare: p.kr.kare
        property real derinlik: p.kr.d
        property real ters: 0
        property real parlakE: 1
        property real aynali: p.kr.yon
        property vector4d is1: p.kr.is.is1; property vector4d rn1: Qt.vector4d(p.kr.is.rn1.x * p.sol, p.kr.is.rn1.y * p.sol, p.kr.is.rn1.z * p.sol, 1)
        property vector4d is2: p.kr.is.is2; property vector4d rn2: p.kr.is.rn2
        property vector4d is3: p.kr.is.is3; property vector4d rn3: p.kr.is.rn3
        property vector4d ort: Qt.vector4d(p.kr.is.ort.x * p.sol, p.kr.is.ort.y * p.sol, p.kr.is.ort.z * p.sol, 1)
        property vector4d arka: p.kr.is.arka
        property vector4d ust: Qt.vector4d(p.kr.is.ust.x * p.sol, p.kr.is.ust.y * p.sol, p.kr.is.ust.z * p.sol, 1)
        vertexShader: Qt.resolvedUrl("shaders/parca.vert.qsb")
        fragmentShader: Qt.resolvedUrl("shaders/parca.frag.qsb")
    }
}
