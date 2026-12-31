import QtQuick

// Açılıştaki dışarısı: masaüstündeki Nord Gece duvar kağıdının (v8.3) aynı karesi. Kamera hiç kesilmeden
// kulübenin alt penceresine uçar: her katman kendi uzaklığına göre büyür (yakın kıyı ve tabela önce geçip
// gider, dağlar neredeyse kıpırdamaz), yaklaşınca kulübenin yakın çekimi (Blender) devreye girer, camlar
// deliktir, arkasında odanın kendisi durur.
Item {
    id: d
    property var s: null
    property real zl: 0                   // ln(büyütme): 0 duvar kağıdı .. 7,6 camın içinden geçildi
    readonly property real bz: Math.exp(zl)
    readonly property real eh: height
    readonly property real aspect: height > 0 ? width / height : 16 / 9
    readonly property real yH: 0.665; readonly property real yM: yH + 0.004; readonly property real yB: yH + 0.003; readonly property real cabX: 0.20
    // varılan nokta: alt pencerenin sağ alt gözü
    readonly property real ux: -0.0114; readonly property real uy: 0.0163
    readonly property real wx: cabX + ux / aspect; readonly property real wy: yB - uy
    readonly property real pk: { var k = Math.max(0, Math.min(1, (bz - 1) / 5.0)); return 1 - Math.pow(1 - k, 2.2); }
    readonly property real px: (0.5 - wx) * pk; readonly property real py: (0.455 - wy) * pk
    readonly property real yol: 110 - 110 / bz                                   // kameranın gittiği yol (metre)
    function kb(u) { return yol < u * 0.985 ? u / (u - yol) : 0; }              // u metredeki katmanın büyütmesi, 0: geride kaldı
    function kat(u) { var k = kb(u); return k > 0 ? Qt.vector4d(wx * (1 - k) + px, wy * (1 - k) + py, k, 1) : Qt.vector4d(0, 0, 1, 0); }
    readonly property real yMs: wy + (yM - wy) * bz + py                         // kıyı çizgisinin ekrandaki yeri
    readonly property bool uzakta: bz < 34                                       // cephe ekranı kaplayınca dışarısı çizilmez
    readonly property real yakin: Math.max(0, Math.min(1, (bz - 2.2) / 2.2))     // yakın çekime geçiş
    // pencerenin ekrandaki yeri (camların tümü, piksel)
    function ekx(u) { return (wx + (cabX + u / aspect - wx) * bz + px) * width; }
    function eky(u) { return (wy + (yB - u - wy) * bz + py) * height; }
    readonly property rect pencere: Qt.rect(ekx(-0.02405), eky(0.03055), ekx(-0.00715) - ekx(-0.02405), eky(0.01105) - eky(0.03055))
    property real isikK: 1                // pencerenin ışığı (yaklaşınca söner)
    readonly property bool hazir: dagB.status === Image.Ready
    readonly property real gece: s ? s.gece : 1
    readonly property color sicak: "#ebcb8b"
    function mx(a, b, k) { return Qt.rgba(a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, 1); }
    function mxr(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1); }
    readonly property color camRenk: mx([0.30, 0.34, 0.42], [0.07, 0.08, 0.10], gece)
    readonly property color pervaz: mx([0.70, 0.69, 0.66], [0.29, 0.295, 0.33], gece)
    readonly property color kapiRenk: mx([0.44, 0.195, 0.185], [0.185, 0.085, 0.092], gece)
    readonly property real karanlik: Math.max(0, Math.min(1, (gece - 0.25) / 0.35))
    readonly property real t: s ? s.t : 0
    readonly property real titreme: 0.05 * Math.sin(t * 2.3) + 0.035 * Math.sin(t * 5.7 + 1.3) + 0.025 * Math.sin(t * 11.3 + 0.4)
    readonly property real pIsik: Math.max(0, Math.min(1.25, (karanlik * 0.80 + (0.18 + 0.30 * titreme) * Math.max(0.25, karanlik)))) * isikK
    function camK(k) { return mxr(camRenk, Qt.rgba(Math.min(1, sicak.r * (0.60 + 0.55 * k)), Math.min(1, sicak.g * (0.60 + 0.55 * k)), Math.min(1, sicak.b * (0.60 + 0.55 * k)), 1), Math.min(1, k * 1.15)); }

    Rectangle { anchors.fill: parent; color: "#2e3440"; visible: d.uzakta }
    // ---- gökyüzü ----
    Item {
        id: gok
        anchors.fill: parent; visible: d.uzakta
        layer.enabled: true; layer.smooth: true; layer.mipmap: true
        layer.textureSize: Qt.size(Math.max(16, Math.round(width * 0.5)), Math.max(16, Math.round(height * 0.5)))
        ShaderEffect {
            anchors.fill: parent
            property real time: d.t; property real enerji: 0; property real nabiz: 0; property real nabizX: 1; property real nabizYas: 10
            property real aspect: d.aspect; property real gece: d.gece; property real bulut: d.s ? d.s.bulut : 0
            property real aurora: d.s ? d.s.aurora : 1; property real stars: gece * Math.max(0, 1 - bulut * 1.3); property real parlak: 1
            property real aurT: d.s ? d.s.aurT : 0; property real yazK: d.s ? d.s.mev.yazK : 0
            property vector4d kay: Qt.vector4d(d.px, d.py, 1, 1)
            fragmentShader: Qt.resolvedUrl("shaders/sky.frag.qsb")
        }
        Ay { visible: ay.visible; opacity: ay.opacity; x: ay.x; y: ay.y; width: ay.width; height: ay.height; renk: "#eceff4"; golge: "#3b4252"; parilti: 0.25 }
    }
    Ay {
        id: ay
        readonly property real k: Math.max(-0.08, Math.min(1.08, d.s ? d.s.ayP : 0.5))
        visible: opacity > 0.02 && d.uzakta
        opacity: Math.max(0, (d.gece - 0.25) / 0.75) * (1 - 0.85 * (d.s ? d.s.bulut : 0))
        width: d.eh * 0.055; height: width
        x: d.width * (0.06 + 0.88 * k + d.px) - width / 2; y: d.eh * (0.60 - 0.47 * Math.sin(Math.PI * Math.max(0, Math.min(1, k))) + d.py) - height / 2
        renk: "#eceff4"; golge: "#3b4252"; parilti: 0.25
    }
    // ---- göl: ekrandaki gökyüzünü ve karayı kıyı çizgisinde aynalar, zoom'da da doğru kalır ----
    property bool golYedek: false
    ShaderEffect {
        x: 0; y: Math.max(0, d.eh * (d.yMs - 0.004 * d.bz)); width: d.width; height: Math.max(1, d.eh - y)
        visible: d.uzakta && d.yMs < 1.0
        property real time: d.t; property real enerji: 0; property real nabiz: 0; property real aspect: d.aspect
        property rect alan: Qt.rect(0, y / Math.max(1, d.eh), 1, height / Math.max(1, d.eh)); property real yM: d.yMs
        property real gece: d.gece; property real parlak: 1; property var gokTex: gok; property var karaTex: kara
        property real parca: d.s ? d.s.mev.parca : 0; property real yazK: d.s ? d.s.mev.yazK : 0
        fragmentShader: Qt.resolvedUrl(d.golYedek ? "shaders/gol_taban_basit.frag.qsb" : "shaders/gol_taban.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error && !d.golYedek) d.golYedek = true
    }
    readonly property rect hayatR: Qt.rect((ekx(0) - 0.19 * eh * bz) / Math.max(1, width), (eky(0) - 0.17 * eh * bz) / Math.max(1, eh), 0.43 * eh * bz / Math.max(1, width), 0.19 * bz)
    ShaderEffect {   // pencerelerin göldeki ışığı
        readonly property real x0: Math.max(0, d.hayatR.x - 0.012); readonly property real x1: Math.min(1, d.hayatR.x + d.hayatR.width + 0.012)
        x: x0 * d.width; y: d.eh * d.yMs; width: (x1 - x0) * d.width; height: Math.max(1, Math.min(d.eh * 0.32 * Math.max(1, d.bz), d.eh - y))
        visible: d.uzakta && d.bz < 12 && d.yMs < 0.985
        opacity: Math.max(0, Math.min(1, (0.985 - d.yMs) / 0.05))
        property real time: d.t; property real enerji: 0; property real nabiz: 0; property real aspect: d.aspect
        property rect alan: Qt.rect(x0, d.yMs, x1 - x0, height / Math.max(1, d.eh)); property real yM: d.yMs
        property real gece: d.gece; property real parlak: 1; property real glow: d.pIsik / Math.max(1, Math.pow(d.bz, 0.8))
        property point win: Qt.point(d.ekx(-0.0156) / Math.max(1, d.width), d.eky(0.0208) / Math.max(1, d.eh)); property rect hayatR: d.hayatR
        property point ates: Qt.point(0, 0); property real atesIsik: 0
        property var gokTex: gok; property var karaTex: kara; property var hayatTex: bosK; property var hayatArkaTex: arkaK
        property real parca: d.s ? d.s.mev.parca : 0; property real yazK: d.s ? d.s.mev.yazK : 0
        fragmentShader: Qt.resolvedUrl(d.golYedek ? "shaders/gol_ust_basit.frag.qsb" : "shaders/gol_ust.frag.qsb")
    }
    // ---- kara ----
    component Resim: Image { visible: false; asynchronous: false; cache: false; smooth: true; mipmap: true }
    Resim { id: dagB; source: Qt.resolvedUrl("resim/oncam.png") }
    Resim { id: orm; source: Qt.resolvedUrl("resim/orman.png") }
    Resim { id: klb; source: Qt.resolvedUrl("resim/kulube.png") }
    component Kara: ShaderEffect {
        property real aspect: d.aspect; property real gece: d.gece; property real bulut: d.s ? d.s.bulut : 0; property real parlak: 1
        property real pxU: 1 / Math.max(1, d.eh); property real yH: d.yH; property real cabX: d.cabX
        property real bandY0: 0; property real bandY1: 1; property real yalnizOrman: 0; property real bandX0: 0; property real bandX1: 1; property real yiginDagik: 0
        property vector4d mevA: d.s ? d.s.mevA : Qt.vector4d(1, 1, 0, 0); property vector4d mevB: d.s ? d.s.mevB : Qt.vector4d(0, 0, 0, 1)
        property vector4d kY: d.kat(16); property vector4d kK: d.kat(110); property vector4d kA: d.kat(135); property vector4d kT: d.kat(420); property vector4d kD: d.kat(5200)
        property real dolu: 0; property real evYok: 0
        property var onCamTex: dagB; property var ormanTex: orm; property var kulubeTex: klb
        fragmentShader: Qt.resolvedUrl("shaders/manzara.frag.qsb")
    }
    Item {
        id: kara
        anchors.fill: parent; visible: d.uzakta
        layer.enabled: true; layer.smooth: true; layer.mipmap: true
        Kara { anchors.fill: parent }
    }
    // ---- kulübenin pencereleri, kapısı, dumanı (duvar kağıdındaki hâliyle) ----
    ShaderEffectSource { id: bosK; sourceItem: Item { width: 4; height: 4 } visible: false }
    Item {
        id: arka
        visible: d.bz < 9
        x: d.hayatR.x * d.width; y: d.hayatR.y * d.eh; width: d.hayatR.width * d.width; height: d.hayatR.height * d.eh
        readonly property real u: d.eh * d.bz                      // bir birim (ekran yüksekliği) kaç piksel
        readonly property real ox: 0.19 * u; readonly property real oy: 0.17 * u
        Repeater {   // duman
            model: 10
            Image {
                required property int index
                readonly property real p: ((d.t / 15) + index / 10) % 1
                source: Qt.resolvedUrl("resim/duman.png"); asynchronous: false
                width: arka.u * 0.02 * (0.20 + p * 0.85); height: width
                x: arka.ox + (0.0189 + p * 0.024 + 0.0045 * Math.sin(d.t * 0.33 + index * 2.1 + p * 5.0) * p) * arka.u - width / 2
                y: arka.oy + (-0.0820 - p * 0.090) * arka.u - height / 2
                opacity: (0.30 + 0.12 * (1 - d.gece)) * Math.min(1, p / 0.10) * Math.pow(1 - p, 1.2)
            }
        }
        Item {   // alt pencere
            x: arka.ox - 0.02405 * arka.u; y: arka.oy - 0.03055 * arka.u; width: 0.0169 * arka.u; height: 0.0195 * arka.u; clip: true
            opacity: 1 - d.yakin
            Rectangle { anchors.fill: parent; color: d.camK(d.pIsik) }
            Rectangle { width: parent.width * 0.20; height: parent.height; color: Qt.rgba(0.55, 0.30, 0.22, 0.55 * Math.min(1, d.pIsik + 0.2)) }
            Rectangle { x: parent.width * 0.80; width: parent.width * 0.20; height: parent.height; color: Qt.rgba(0.55, 0.30, 0.22, 0.55 * Math.min(1, d.pIsik + 0.2)) }
            Rectangle { x: parent.width / 2 - width / 2; width: Math.max(1, parent.width * 0.075); height: parent.height; color: d.pervaz }
            Rectangle { y: parent.height * 0.46 - height / 2; width: parent.width; height: Math.max(1, parent.width * 0.065); color: d.pervaz }
        }
        Item {   // çatı penceresi
            x: arka.ox - 0.0052 * arka.u; y: arka.oy - 0.05525 * arka.u; width: 0.0104 * arka.u; height: 0.0117 * arka.u
            opacity: 1 - d.yakin
            Rectangle { anchors.fill: parent; color: d.camK(d.karanlik * 0.62 * 0.85) }
            Rectangle { x: parent.width / 2 - width / 2; width: Math.max(1, parent.width * 0.11); height: parent.height; color: d.pervaz }
            Rectangle { y: parent.height * 0.48 - height / 2; width: parent.width; height: Math.max(1, parent.width * 0.09); color: d.pervaz }
        }
        Rectangle {   // kapı
            id: kapi
            x: arka.ox + 0.0104 * arka.u; y: arka.oy - 0.0273 * arka.u; width: 0.0130 * arka.u; height: 0.0273 * arka.u; color: d.kapiRenk; opacity: 1 - d.yakin
            Repeater { model: 3; Rectangle { required property int index; x: kapi.width * (0.25 * (index + 1)) - width / 2; width: Math.max(1, kapi.width * 0.035); height: kapi.height; color: Qt.darker(d.kapiRenk, 1.35) } }
            Rectangle { width: Math.max(1, kapi.width * 0.05); height: kapi.height; color: Qt.lighter(d.kapiRenk, 1.25) }
            Rectangle { y: kapi.height * 0.15; width: kapi.width * 0.62; height: Math.max(1, kapi.height * 0.028); color: "#1b1d22" }
            Rectangle { y: kapi.height * 0.80; width: kapi.width * 0.62; height: Math.max(1, kapi.height * 0.028); color: "#1b1d22" }
            Rectangle { x: kapi.width * 0.30; y: kapi.height * 0.24; width: kapi.width * 0.40; height: kapi.height * 0.20; color: d.camK(d.pIsik * 0.9); border.width: Math.max(1, kapi.width * 0.06); border.color: Qt.darker(d.kapiRenk, 1.9) }
            Rectangle { x: parent.width * 0.80; y: parent.height * 0.54; width: Math.max(1, parent.width * 0.09); height: width; radius: width / 2; color: d.mx([0.75, 0.65, 0.45], [0.40, 0.35, 0.26], d.gece) }
        }
    }
    ShaderEffectSource { id: arkaK; sourceItem: arka; hideSource: false; visible: false; smooth: true; mipmap: true; live: d.bz < 2.2; textureSize: Qt.size(Math.max(8, Math.min(2048, Math.round(d.eh * 1.03))), Math.max(8, Math.min(2048, Math.round(d.eh * 0.456)))) }   // yaklaşınca donar: camların yansıması suda yanık kalır
    Image {   // pencerenin çevresindeki hale
        source: Qt.resolvedUrl("resim/hale.png"); visible: d.bz < 12
        width: d.eh * 0.075 * d.bz; height: width; x: d.ekx(-0.0156) - width / 2; y: d.eky(0.0208) - height / 2
        opacity: Math.max(0, Math.min(1, d.pIsik * (0.35 + 0.65 * d.gece))) * 0.55 * (1 - d.yakin * 0.7)
    }
    // ---- odanın kendisi buraya, cephenin arkasına girer ----
    property alias odaYeri: odaY
    Item { id: odaY; anchors.fill: parent }
    Item {   // camın kendisi: uzaktan sıcak ışık, yaklaşınca gökyüzünün soluk yansıması
        x: d.pencere.x; y: d.pencere.y; width: d.pencere.width; height: d.pencere.height; clip: true
        visible: d.yakin > 0 && d.bz < 160
        readonly property real u: Math.max(0, Math.min(1, (d.bz - 6) / 26))
        Rectangle { anchors.fill: parent; color: d.camK(d.pIsik); opacity: d.karanlik * d.isikK * (1 - parent.u) * 0.85 + (1 - d.karanlik) * (1 - parent.u) * 0.7 }
        Rectangle {
            anchors.fill: parent; opacity: 0.55 * (1 - Math.max(0, Math.min(1, (d.bz - 14) / 90))) * (1 - 0.5 * d.isikK * d.karanlik)
            gradient: Gradient { GradientStop { position: 0; color: d.mx([0.62, 0.74, 0.90], [0.20, 0.27, 0.36], d.gece) } GradientStop { position: 0.45; color: Qt.rgba(0.3, 0.4, 0.5, 0.35) } GradientStop { position: 1; color: "#00000000" } }
        }
    }
    // ---- yakın çekim ----
    readonly property string mevEk: (s && s.mev.agacKar > 0.5) ? "1" : "0"
    component Cephe: Item {
        id: c
        property string ad; property real x0; property real x1; property real y0; property real y1; property real gor: 1
        x: d.ekx(x0); y: d.eky(y1); width: d.ekx(x1) - x; height: d.eky(y0) - y
        visible: gor > 0.003; opacity: gor
        Image { id: iN; visible: false; asynchronous: true; cache: false; smooth: true; mipmap: true; source: d.gece > 0.01 ? Qt.resolvedUrl("resim/c/" + c.ad + "_gece_" + d.mevEk + ".jpg") : "" }
        Image { id: iG; visible: false; asynchronous: true; cache: false; smooth: true; mipmap: true; source: d.gece < 0.99 ? Qt.resolvedUrl("resim/c/" + c.ad + "_gun_" + d.mevEk + ".jpg") : "" }
        Image { id: iM; visible: false; asynchronous: true; cache: false; smooth: true; mipmap: true; source: Qt.resolvedUrl("resim/c/" + c.ad + "_" + d.mevEk + "_m.png") }
        readonly property bool tamam: iM.status === Image.Ready && (d.gece <= 0.01 || iN.status === Image.Ready) && (d.gece >= 0.99 || iG.status === Image.Ready)
        ShaderEffect {
            anchors.fill: parent; visible: c.tamam
            property real gece: d.gece; property real kar: 0; property real bulut: d.s ? d.s.bulut : 0
            property vector4d isi: Qt.vector4d(c.x1 - c.x0, c.y1 - c.y0, 1 / (0.018 * 0.018), c.ad === "ev" ? 1 : 0); property point penM: Qt.point((-0.0156 - c.x0) / (c.x1 - c.x0), (c.y1 - 0.0208) / (c.y1 - c.y0)); property real penG: d.pIsik * d.karanlik * 0.55
            property var tGece: iN; property var tGun: iG; property var maske: iM
            fragmentShader: Qt.resolvedUrl("shaders/cephe.frag.qsb")
        }
    }
    Cephe { id: cEv; ad: "ev"; x0: -0.062; x1: 0.062; y0: -0.0075; y1: 0.0865; gor: d.yakin * (d.bz > 60 ? 0 : 1) }
    Cephe { id: cPen; ad: "pen"; x0: -0.0376; x1: 0.0064; y0: 0.00705; y1: 0.03455; gor: Math.max(0, Math.min(1, (d.bz - 9) / 5)) }
    readonly property bool yakinHazir: cEv.tamam && cPen.tamam
    // ---- ön plan: tabela ve çit ----
    Loader {
        id: tab
        readonly property real k: d.kb(9)
        active: d.bz < 1.6; visible: k > 0 && k < 14
        source: "dis/Tabela.qml"
        x: d.width * (d.wx + (0.085 - d.wx) * k + d.px); y: d.eh * (d.wy + (0.958 - d.wy) * k + d.py) - (item ? item.height * k : 0)
        transform: Scale { xScale: Math.max(0.01, tab.k); yScale: xScale }
        onLoaded: { item.eh = Qt.binding(function () { return d.eh; }); item.gece = Qt.binding(function () { return d.gece; }); item.t = Qt.binding(function () { return d.t; }); item.karK = Qt.binding(function () { return d.s ? d.s.mev.kar : 1; }); item.zeminRenk = Qt.binding(function () { return d.zeminRenk; }); }
    }
    Loader {
        id: cit
        readonly property real k: d.kb(9)
        active: d.bz < 1.6; visible: k > 0 && k < 14
        source: "dis/Cit.qml"
        x: d.width * (d.wx + (0.655 - d.wx) * k + d.px); y: d.eh * (d.wy + (0.962 - d.wy) * k + d.py) - (item ? item.height * k : 0)
        transform: Scale { xScale: Math.max(0.01, cit.k); yScale: xScale }
        onLoaded: { item.eh = Qt.binding(function () { return d.eh; }); item.gece = Qt.binding(function () { return d.gece; }); item.karK = Qt.binding(function () { return d.s ? d.s.mev.kar : 1; }); item.zemin = Qt.binding(function () { return d.zeminRenk; }); }
    }
    readonly property color zeminRenk: {
        var m = s ? s.mev : { yesil: 0, sari: 0, camur: 0 }, g = gece;
        function k(a, b, q) { return [a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q, a[2] + (b[2] - a[2]) * q]; }
        var c = k(k([0.50, 0.47, 0.38], [0.17, 0.16, 0.14], g), k([0.37, 0.50, 0.35], [0.11, 0.155, 0.13], g), m.yesil);
        c = k(c, k([0.60, 0.50, 0.31], [0.20, 0.17, 0.12], g), m.sari * (1 - 0.4 * m.yesil)); c = k(c, k([0.37, 0.31, 0.26], [0.13, 0.11, 0.10], g), m.camur * 0.35);
        return Qt.rgba(c[0], c[1], c[2], 1);
    }
    // ---- yağış ----
    Yagis { anchors.fill: parent; tur: d.s ? d.s.yagis : ""; t: d.t; renk: "#d8dee9"; visible: tur !== "" && d.bz < 40; opacity: Math.max(0, 1 - d.zl / 3.7) }
}
