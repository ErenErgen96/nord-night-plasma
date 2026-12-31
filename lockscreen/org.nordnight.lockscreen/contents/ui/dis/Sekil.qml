import QtQuick
import QtQuick.Shapes

// Nord Gece v8.1: tek renk, yumuşak kenarlı bir çizim parçası. "d" bir SVG yolu; birimi u pikseldir ve
// (0,0) noktası bu öğenin yeridir. Yol bir kez işlenir; hayvanlar bu parçaları yalnızca döndürüp
// ölçekleyerek oynatır, böylece hareket sırasında hiçbir şey yeniden çizilmez.
// cizgi > 0 ise yolun içi boyanmaz, o kalınlıkta (u) yuvarlak uçlu bir çizgi çekilir.
Shape {
    id: s
    property string d: ""
    property real u: 1
    property color renk: "#000000"
    property real cizgi: 0

    width: 0; height: 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        scale: Qt.size(s.u, s.u)
        fillRule: ShapePath.WindingFill
        fillColor: s.cizgi > 0 ? "transparent" : s.renk
        strokeColor: s.cizgi > 0 ? s.renk : "transparent"
        strokeWidth: s.cizgi > 0 ? Math.max(0.8, s.cizgi * s.u) : -1
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: s.d }
    }
}
