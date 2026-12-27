import QtQuick
import QtQuick.Shapes
import "KrokoMoves.js" as Moves

// Kroko: güneş gözlüklü, altın zincirli, seksenler ruhlu dansçı timsah.
// Müzik çalınca vuruşa göre zıplar, kollarıyla disko yapar, kuyruğunu sallar.
// Müzik yokken gözlüğünü alnına itip uyur; arada bir derin nefes alır, o kadar.
Item {
    id: kroko

    property bool dancing: false
    property int beatNo: 0
    property real bass: 0
    property int beatMs: 480
    property bool peek: false          // fare üstündeyken uyuyan Kroko bir gözünü açar
    // performans v1: görünmüyorken (gizli, saydam, kapalı menü penceresi) ya da "frozen" iken
    // hiçbir animasyon çalışmaz. Görünmeyen bir animasyon bile Plasma'ya sürekli kare çizdirir.
    property bool frozen: false
    readonly property bool live: !frozen && visible && (Window.window ? Window.window.visible : true)
    readonly property bool dancingNow: dancing && live

    function spin() {
        spinAnim.restart();
    }
    function hop() {
        if (!spinAnim.running && !moving)
            hopAnim.restart();
    }

    // ---------- drop hareketleri (KrokoMoves.js) ----------
    property string move: ""
    property real mt: 0
    property var queue: []
    property bool _slammed: false
    readonly property bool moving: move !== ""
    readonly property var pz: moving ? Moves.pose(move, mt) : Moves.REST
    signal slam()               // kuyruk yere vurdu
    signal moveStarted(string name)

    function playMove(name) {
        queue = [];
        _start(name);
    }
    function playCombo() {
        var q = Moves.COMBO.slice();
        var first = q.shift();
        queue = q;
        _start(first);
    }
    function _start(name) {
        spinAnim.stop();
        hopAnim.stop();
        actor.jump = 0;
        actor.spinAngle = 0;
        _slammed = false;
        move = name;
        moveAnim.duration = Moves.DURATION[name] || 1500;
        mt = 0;
        moveAnim.restart();
        moveStarted(name);
    }
    function _next() {
        if (queue.length) {
            var q = queue.slice();
            var n = q.shift();
            queue = q;
            _start(n);
        } else {
            move = "";
            mt = 0;
        }
    }
    onMtChanged: {
        if (move === "tail" && !_slammed && mt >= Moves.SLAM_AT) {
            _slammed = true;
            slam();
        }
    }
    NumberAnimation {
        id: moveAnim
        target: kroko
        property: "mt"
        from: 0; to: 1
        onFinished: Qt.callLater(kroko._next)
    }

    SynthColors { id: pal }

    readonly property bool awake: dancingNow || moving || spinAnim.running || hopAnim.running
    readonly property bool even: beatNo % 2 === 0
    onLiveChanged: {
        if (!live) {
            bobAnim.stop(); breathAnim.stop(); spinAnim.stop(); hopAnim.stop();
            actor.bob = 0; actor.breath = 0; actor.jump = 0; actor.spinAngle = 0;
            if (moving) { moveAnim.stop(); queue = []; move = ""; mt = 0; }
        }
    }

    onBeatNoChanged: {
        if (!dancingNow)
            return;
        bobAnim.restart();
        if (beatNo % 32 === 31 && !moving)
            spinAnim.restart();
    }

    // Uyurken 14 sn'de bir, 1.5 sn süren nefes. Gerisi tamamen hareketsiz.
    Timer {
        interval: 14000
        repeat: true
        running: !kroko.dancingNow && kroko.live
        onTriggered: breathAnim.restart()
    }

    Item {
        id: rig
        width: 64
        height: 64
        scale: kroko.height / 64
        transformOrigin: Item.TopLeft

        Rectangle {   // gölge
            x: 17; y: 58.5
            width: 30; height: 4.5
            radius: height / 2
            color: Qt.rgba(0, 0, 0, 0.4)
            scale: 1 - actor.bob * 0.04 - actor.jump * 0.03
        }

        Item {
            id: actor
            width: 64
            height: 64
            property real bob: 0
            property real jump: 0
            property real breath: 0
            property real spinAngle: 0
            property real sway: kroko.dancingNow && !kroko.moving ? (kroko.even ? -1 : 1) : 0
            Behavior on sway { NumberAnimation { duration: 160; easing.type: Easing.InOutQuad } }

            transform: [
                Scale {
                    origin.x: 32; origin.y: 61
                    yScale: 1 - actor.bob * 0.018 + actor.breath * 0.035
                    xScale: 1 + actor.bob * 0.012
                },
                Rotation {
                    origin.x: 32; origin.y: 40
                    axis { x: 0; y: 1; z: 0 }
                    angle: actor.spinAngle
                },
                Rotation {   // drop hareketi: yatma, eğilme, fırıldak
                    origin.x: kroko.pz.ox; origin.y: kroko.pz.oy
                    angle: kroko.pz.rot
                },
                Scale {
                    origin.x: 32; origin.y: 60
                    xScale: kroko.pz.sc; yScale: kroko.pz.sc
                },
                Translate { x: actor.sway + kroko.pz.x; y: actor.bob - actor.jump + kroko.pz.y }
            ]

            // kuyruk
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                transform: Rotation {
                    origin.x: 25; origin.y: 49
                    angle: kroko.moving && !isNaN(kroko.pz.tail) ? kroko.pz.tail : (kroko.dancingNow ? (kroko.even ? 10 : -8) : 4)
                    Behavior on angle { enabled: !kroko.moving; NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
                }
                ShapePath {
                    strokeWidth: -1; strokeColor: "transparent"
                    fillColor: pal.croc
                    PathSvg { path: "M27,44 C17,45 9,51 3.5,45.5 C4.5,54 15,57.5 28,54 Z" }
                }
                ShapePath {
                    strokeWidth: -1; strokeColor: "transparent"
                    fillColor: pal.crocDark
                    PathSvg { path: "M8,48.6 l1.2,-2.6 l1.4,2.9 Z M13,49.6 l1.4,-2.8 l1.5,3.1 Z M18.5,49.4 l1.4,-2.9 l1.5,3 Z" }
                }
            }

            // arka kol
            Rectangle {
                x: 19.5; y: 33
                width: 4.5; height: 14
                radius: 2.25
                color: pal.crocDark
                transformOrigin: Item.Top
                rotation: kroko.moving && !isNaN(kroko.pz.ba) ? kroko.pz.ba : (kroko.dancingNow && kroko.beatNo % 4 >= 2 ? 138 : 18)
                Behavior on rotation { enabled: !kroko.moving; NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
            }

            // bacaklar ve ayaklar
            Item {
                y: kroko.moving ? -kroko.pz.legA : (kroko.dancingNow && !kroko.even ? -2.4 : 0)
                Behavior on y { enabled: !kroko.moving; NumberAnimation { duration: 120 } }
                Rectangle { x: 23.5; y: 50; width: 7; height: 10; radius: 3; color: pal.crocDark }
                Rectangle { x: 23.5; y: 57; width: 10.5; height: 4.2; radius: 2.1; color: pal.crocDark }
            }
            Item {
                y: kroko.moving ? -kroko.pz.legB : (kroko.dancingNow && kroko.even ? -2.4 : 0)
                Behavior on y { enabled: !kroko.moving; NumberAnimation { duration: 120 } }
                Rectangle { x: 33.5; y: 50; width: 7; height: 10; radius: 3; color: pal.crocDark }
                Rectangle { x: 33.5; y: 57; width: 10.5; height: 4.2; radius: 2.1; color: pal.crocDark }
            }

            // gövde
            Rectangle {
                x: 19; y: 27.5
                width: 25; height: 28
                radius: 12.5
                color: pal.croc
            }
            Shape {   // sırt dikenleri
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1; strokeColor: "transparent"
                    fillColor: pal.crocDark
                    PathSvg { path: "M20.5,32 l-3.2,1.8 l3.2,2 Z M19.3,38 l-3.4,2 l3.4,2 Z M19.6,44 l-3.2,2 l3.2,2 Z" }
                }
            }
            Rectangle {   // karın
                x: 28; y: 31
                width: 13.5; height: 23
                radius: 6.7
                color: pal.crocBelly
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        x: 1.5; width: 10.5
                        y: 6 + index * 5
                        height: 0.9
                        color: "#a6e391"
                    }
                }
            }

            // altın zincir
            Shape {
                anchors.fill: parent
                opacity: kroko.pz.chain
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: pal.gold
                    strokeWidth: 1.3
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [0.9, 0.7]
                    PathSvg { path: "M24.5,30.5 Q32.5,37.5 40.5,30.5" }
                }
            }
            Rectangle {
                opacity: kroko.pz.chain
                x: 31; y: 33.4
                width: 3.4; height: 3.4
                radius: 1.7
                color: pal.gold
                border.width: 0.5
                border.color: "#b8860b"
            }

            // neon elektro gitar (gitar solosu)
            Item {
                id: guitar
                width: 64; height: 64
                visible: kroko.pz.guitar > 0.01
                opacity: Math.min(1, kroko.pz.guitar)
                transform: [
                    Scale { origin.x: 31; origin.y: 48; xScale: kroko.pz.guitar; yScale: kroko.pz.guitar },
                    Rotation { origin.x: 31; origin.y: 48; angle: kroko.pz.gRot }
                ]
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {   // sap: hale
                        strokeColor: Qt.rgba(0, 0.94, 1, 0.35)
                        strokeWidth: 3.2
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathSvg { path: "M36.5,45.2 L55.5,35.6" }
                    }
                    ShapePath {   // sap
                        strokeColor: pal.cyan
                        strokeWidth: 1.4
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathSvg { path: "M36.5,45.2 L55.5,35.6" }
                    }
                    ShapePath {   // kafa
                        strokeColor: pal.cyan
                        strokeWidth: 0.7
                        fillColor: "#1a0b2e"
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M55,35.4 L59.4,32.4 L60.2,33.8 L56.2,36.6 Z" }
                    }
                    ShapePath {   // gövde: hale
                        strokeColor: Qt.rgba(1, 0.18, 0.6, 0.35)
                        strokeWidth: 2.6
                        fillColor: "transparent"
                        PathSvg { path: "M24,46 C24,42 28,41.5 31,43.5 C33,41.5 37,41.8 38.5,44.5 C40,47.5 38,52 34,52.5 C31,53 30,51.5 27.5,52.5 C24.5,53.5 22.5,50 24,46 Z" }
                    }
                    ShapePath {   // gövde
                        strokeColor: pal.hotPink
                        strokeWidth: 1
                        fillColor: "#2a0f45"
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M24,46 C24,42 28,41.5 31,43.5 C33,41.5 37,41.8 38.5,44.5 C40,47.5 38,52 34,52.5 C31,53 30,51.5 27.5,52.5 C24.5,53.5 22.5,50 24,46 Z" }
                    }
                    ShapePath {   // manyetikler ve teller
                        strokeColor: pal.gold
                        strokeWidth: 0.6
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathSvg { path: "M28.2,45.6 L30.4,50 M31.6,45 L33.6,49.2 M27.5,48.4 L36.5,45.2" }
                    }
                }
            }

            // ön kol (disko kolu)
            Rectangle {
                z: 1   // dans ederken çenenin önünde kalsın
                x: 37.5; y: 34
                width: 4.5; height: 12.5
                radius: 2.25
                color: pal.croc
                border.width: 0.6
                border.color: pal.crocDark
                transformOrigin: Item.Top
                rotation: kroko.moving && !isNaN(kroko.pz.fa) ? kroko.pz.fa : (kroko.dancingNow && kroko.beatNo % 4 < 2 ? -104 : -18)
                Behavior on rotation { enabled: !kroko.moving; NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
            }

            // pervane gibi dönen altın zincir (zincir sallama)
            Item {
                z: 2
                visible: kroko.pz.prop > 0.01
                opacity: Math.min(1, kroko.pz.prop)
                x: kroko.pz.hx - 10; y: kroko.pz.hy - 10
                width: 20; height: 20
                scale: Math.max(0.01, kroko.pz.prop)
                Rectangle {   // hız izi
                    anchors.centerIn: parent
                    width: 19; height: 19
                    radius: 9.5
                    color: "transparent"
                    border.width: 1.1
                    border.color: Qt.rgba(1, 0.83, 0.1, 0.4)
                }
                Item {
                    anchors.fill: parent
                    rotation: kroko.pz.propA
                    Repeater {   // zincirin bir önceki iki konumu, soluk
                        model: 3
                        Item {
                            required property int index
                            anchors.fill: parent
                            rotation: -index * 22
                            opacity: 1 - index * 0.38
                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    strokeColor: pal.gold
                                    strokeWidth: 1.3
                                    fillColor: "transparent"
                                    capStyle: ShapePath.RoundCap
                                    strokeStyle: ShapePath.DashLine
                                    dashPattern: [0.9, 0.7]
                                    PathSvg { path: "M10,10 L10,1.6" }
                                }
                            }
                            Rectangle {
                                x: 8.3; y: 0
                                width: 3.4; height: 3.4
                                radius: 1.7
                                color: pal.gold
                                border.width: 0.5
                                border.color: "#b8860b"
                            }
                        }
                    }
                }
            }

            // konfeti, kıvılcım ve toz parçacıkları
            Item {
                z: 3
                anchors.fill: parent
                visible: kroko.moving && kroko.pz.bursts.length > 0
                Repeater {
                    model: 24
                    Rectangle {
                        required property int index
                        readonly property var q: Moves.particle(kroko.pz.bursts[Math.floor(index / 12)], index % 12, 12)
                        visible: q !== null
                        width: q ? q.s : 0
                        height: q ? (q.round ? q.s : q.s * 0.55) : 0
                        radius: q && q.round ? q.s / 2 : 0.2
                        x: q ? q.x - width / 2 : 0
                        y: q ? q.y - height / 2 : 0
                        rotation: q ? q.r : 0
                        opacity: q ? q.o : 0
                        color: q ? q.c : "transparent"
                    }
                }
            }

            // kafa
            Item {
                id: head
                width: 64; height: 64
                transform: Rotation {
                    origin.x: 22; origin.y: 28
                    angle: kroko.moving && !isNaN(kroko.pz.head) ? kroko.pz.head : (kroko.awake ? (kroko.dancingNow ? (kroko.even ? 6 : -7) : 0) : 11)
                    Behavior on angle { enabled: !kroko.moving; NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                }

                // ağız içi
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1; strokeColor: "transparent"
                        fillColor: "#7a1240"
                        PathSvg { path: "M21,27 L52,24.4 L51,28.5 L26,31 Z" }
                    }
                }
                // alt çene
                Item {
                    id: jaw
                    width: 64; height: 64
                    transform: Rotation {
                        origin.x: 20; origin.y: 27
                        angle: kroko.moving && !isNaN(kroko.pz.jaw) ? kroko.pz.jaw : (kroko.dancingNow ? Math.min(15, kroko.bass * 18) : 0)
                        Behavior on angle { enabled: !kroko.moving; NumberAnimation { duration: 60 } }
                    }
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1; strokeColor: "transparent"
                            fillColor: "#26c27e"
                            PathSvg { path: "M19,26.5 L52,24.3 C55,24.5 56,26 54,27.8 C50,30.5 40,31.5 28,31.5 C22,31.5 18.5,29.5 19,26.5 Z" }
                        }
                    }
                }
                // üst kafa ve burun
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1; strokeColor: "transparent"
                        fillColor: pal.croc
                        PathSvg { path: "M17,25 C15,16 21,10 27,10 C29,6 35,6 36,11 L52,15 C57,15 59,17 58,20 C58,23 55,24 52,24 L22,27 C19,27 17,27 17,25 Z" }
                    }
                    ShapePath {   // burun deliği ve pullar
                        strokeWidth: -1; strokeColor: "transparent"
                        fillColor: pal.crocDark
                        PathSvg { path: "M54,16.6 a1.1,1 0 1,0 2.2,0 a1.1,1 0 1,0 -2.2,0 Z M40,17.5 a0.9,0.8 0 1,0 1.8,0 a0.9,0.8 0 1,0 -1.8,0 Z M44.5,18.8 a0.9,0.8 0 1,0 1.8,0 a0.9,0.8 0 1,0 -1.8,0 Z M42,21 a0.8,0.7 0 1,0 1.6,0 a0.8,0.7 0 1,0 -1.6,0 Z" }
                    }
                    ShapePath {   // üst dişler
                        strokeWidth: -1; strokeColor: "transparent"
                        fillColor: "white"
                        PathSvg { path: "M38.6,25.6 L40.1,27.9 L41.6,25.4 Z M44.2,25.1 L45.7,27.4 L47.2,24.9 Z M49.6,24.7 L51,26.8 L52.4,24.5 Z" }
                    }
                }
                // alt dişler (çeneyle birlikte döner)
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    transform: Rotation {
                        origin.x: 20; origin.y: 27
                        angle: kroko.moving && !isNaN(kroko.pz.jaw) ? kroko.pz.jaw : (kroko.dancingNow ? Math.min(15, kroko.bass * 18) : 0)
                        Behavior on angle { enabled: !kroko.moving; NumberAnimation { duration: 60 } }
                    }
                    ShapePath {
                        strokeWidth: -1; strokeColor: "transparent"
                        fillColor: "white"
                        PathSvg { path: "M41.3,25.9 L42.7,23.8 L44.1,25.8 Z M46.8,25.5 L48.2,23.4 L49.6,25.3 Z" }
                    }
                }

                // göz: açık ya da uyku çizgisi
                Item {
                    visible: !kroko.awake && kroko.peek
                    Rectangle { x: 28; y: 7.6; width: 6.2; height: 6.2; radius: 3.1; color: "white" }
                    Rectangle { x: 31; y: 9.4; width: 2.8; height: 3; radius: 1.4; color: "#1a0b2e" }
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    visible: !kroko.awake && !kroko.peek
                    ShapePath {
                        strokeColor: "#0e4d33"
                        strokeWidth: 1.2
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathSvg { path: "M28,10.6 Q31,13.4 34.2,10.6" }
                    }
                }

                // güneş gözlüğü: uyurken alına kalkar
                Item {
                    id: shades
                    width: 64; height: 64
                    transform: [
                        Rotation {   // gözlük atma: takla
                            origin.x: 31.8; origin.y: 11.3
                            angle: kroko.pz.shR
                        },
                        Translate { x: kroko.pz.shX; y: kroko.pz.shY },
                        Rotation {
                            origin.x: 31; origin.y: 11
                            angle: kroko.awake ? 0 : -14
                            Behavior on angle { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                        },
                        Translate {
                            y: kroko.awake ? 0 : -5.6
                            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                        }
                    ]
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {   // sap
                            strokeColor: "#1a0b2e"
                            strokeWidth: 1.3
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: "M26.5,9.2 L18.2,12.6" }
                        }
                        ShapePath {   // cam
                            strokeColor: "#1a0b2e"
                            strokeWidth: 1.1
                            joinStyle: ShapePath.RoundJoin
                            fillGradient: LinearGradient {
                                x1: 0; y1: 8; x2: 0; y2: 14.5
                                GradientStop { position: 0.0; color: pal.hotPink }
                                GradientStop { position: 0.55; color: pal.violet }
                                GradientStop { position: 1.0; color: pal.cyan }
                            }
                            PathSvg { path: "M26,8 L37.6,8.4 C37.9,12.2 36.4,14.6 32.8,14.6 L29.2,14.6 C27,14.6 25.7,12 26,8 Z" }
                        }
                        ShapePath {   // parıltı
                            strokeColor: Qt.rgba(1, 1, 1, 0.85)
                            strokeWidth: 0.8
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: "M29,12.6 L31.6,9.6 M31.8,12.9 L33.4,11" }
                        }
                    }
                }

                // fötr şapka (moonwalk)
                Item {
                    width: 64; height: 64
                    visible: kroko.pz.hat > 0.01
                    transform: [
                        Scale { origin.x: 31; origin.y: 8.4; xScale: Math.max(0.01, kroko.pz.hat); yScale: Math.max(0.01, kroko.pz.hat) },
                        Rotation { origin.x: 23; origin.y: 8.4; angle: 18 * kroko.pz.hatTip },
                        Translate { y: -1.6 * kroko.pz.hatTip }
                    ]
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {   // tepe
                            strokeColor: "#0d0618"
                            strokeWidth: 0.5
                            fillColor: "#24123d"
                            joinStyle: ShapePath.RoundJoin
                            PathSvg { path: "M25.2,8.2 L26.2,2.8 C28,1.3 30.4,2.7 31.2,2.2 C32.1,1.6 34.4,1.3 35.8,2.8 L36.8,8.2 Z" }
                        }
                        ShapePath {   // kurdele
                            strokeWidth: -1; strokeColor: "transparent"
                            fillColor: pal.hotPink
                            PathSvg { path: "M25.5,6.2 L36.5,6.2 L36.9,7.6 L25.1,7.6 Z" }
                        }
                        ShapePath {   // siper
                            strokeColor: pal.hotPink
                            strokeWidth: 0.4
                            fillColor: "#1a0b2e"
                            PathSvg { path: "M21.2,8.7 C24,7.2 38,7.0 41,8.3 C38,9.8 24,10 21.2,8.7 Z" }
                        }
                    }
                }

                // Zzz
                Item {
                    visible: !kroko.awake
                    opacity: 0.85 - actor.breath * 0.25
                    y: -actor.breath * 2.5
                    Text { x: 40; y: 6; text: "z"; color: pal.cyan; font.pixelSize: 5; font.bold: true }
                    Text { x: 45; y: 2; text: "z"; color: pal.hotPink; font.pixelSize: 7; font.bold: true }
                    Text { x: 51; y: -2.5; text: "Z"; color: pal.cyan; font.pixelSize: 9; font.bold: true }
                }
            }
        }
    }

    SequentialAnimation {
        id: bobAnim
        NumberAnimation { target: actor; property: "bob"; to: 2.4; duration: Math.round(kroko.beatMs * 0.22); easing.type: Easing.OutQuad }
        NumberAnimation { target: actor; property: "bob"; to: 0; duration: Math.round(kroko.beatMs * 0.4); easing.type: Easing.OutBack }
    }
    SequentialAnimation {
        id: breathAnim
        NumberAnimation { target: actor; property: "breath"; to: 1; duration: 650; easing.type: Easing.InOutSine }
        NumberAnimation { target: actor; property: "breath"; to: 0; duration: 900; easing.type: Easing.InOutSine }
    }
    ParallelAnimation {
        id: spinAnim
        NumberAnimation { target: actor; property: "spinAngle"; from: 0; to: 360; duration: 620; easing.type: Easing.InOutCubic }
        SequentialAnimation {
            NumberAnimation { target: actor; property: "jump"; to: 6; duration: 280; easing.type: Easing.OutQuad }
            NumberAnimation { target: actor; property: "jump"; to: 0; duration: 340; easing.type: Easing.OutBounce }
        }
    }
    SequentialAnimation {
        id: hopAnim
        NumberAnimation { target: actor; property: "jump"; to: 4; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { target: actor; property: "jump"; to: 0; duration: 260; easing.type: Easing.OutBounce }
    }
}
