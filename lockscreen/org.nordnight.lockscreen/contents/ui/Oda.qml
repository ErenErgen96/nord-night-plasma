import QtQuick

// Kulübenin içi: ışıkla karışan oda resmi, pencere, perde, ateş, kapı, karakterlerin yeri.
// Bütün ölçüler metre: x sağa (0 ekranın ortası), y yerden yukarı, d kameradan uzaklık.
Item {
    id: o
    property var s: null                  // Sahne
    property real t: 0
    property bool gunVar: false           // gündüz resimleri yüklensin mi
    property bool geceVar: true
    readonly property alias resimler: rs
    readonly property alias derinTex: iDerin
    readonly property alias isik: isiklar
    readonly property alias resimO: odaResmi
    readonly property bool hazir: iDerin.status === Image.Ready && (!geceVar || (rA.status === Image.Ready && rB.status === Image.Ready && rAy.status === Image.Ready)) && (!gunVar || (rGun.status === Image.Ready))

    // ---- ışık düzeyleri (Sahne sürer) ----
    property real ates: 0                 // 0 sönük, 0,12 köz, 1 harlı
    property real kor: 0
    readonly property real atesK: 2.7
    property real yay: 99
    property real lamba: 0
    property bool hata: false      // resim ya da gölgelendirici eksikse hazır resme dönülür
    property real gece: 1
    property real perde: 1
    property real kibritGuc: 0
    property real kibX: 2.4; property real kibY: 0.5; property real kibD: 7.0
    property real karartma: 1
    readonly property real tvK: 3.0
    property real karYer: 0; property real karMi: 1
    property real tr1: 0; property real tr2: 0       // titreme
    readonly property real atesI: ates * (1 + 0.16 * tr1)
    readonly property real ayI: (0.55 + 0.45 * perde) * gece * ayK
    property real ayAc: 1                 // açılışta 0,45: önce karanlık
    property real ayK: (0.75 - 0.35 * Math.min(1, ates)) * ayAc   // ateş yanınca göz ona alışır, ay ışığı geri çekilir
    readonly property real gunI: 1 - gece

    readonly property real kg: 9.8 / 8.6
    readonly property real ky: 9.8 / 8.6 * 9 / 16
    function mpx(d) { return width / (kg * d); }
    function ex(x, d) { return width * (x / (kg * d) + 0.5); }
    function ey(y, d) { return height * (0.455 - (y - 1.55) / (ky * d)); }

    Resimler { id: rs }
    // ateşin ve lambanın 4K resimleri bir kez yüklenince kalır (gündüz ateş yanıp söndükçe yeniden yüklenmesin)
    readonly property bool atesIste: geceVar || ates > 0.001; readonly property bool lambaIste: geceVar || lamba > 0.001
    property bool atesYuk: false; property bool lambaYuk: false
    onAtesIsteChanged: if (atesIste) atesYuk = true
    onLambaIsteChanged: if (lambaIste) lambaYuk = true
    Component.onCompleted: { if (atesIste) atesYuk = true; if (lambaIste) lambaYuk = true; }
    component Isik: Image { visible: false; asynchronous: true; cache: false; smooth: true; mipmap: false; fillMode: Image.Stretch; onStatusChanged: if (status === Image.Error) o.hata = true }
    Isik { id: rA; source: o.atesYuk ? Qt.resolvedUrl("resim/atesA.jpg") : "" }
    Isik { id: rB; source: o.atesYuk ? Qt.resolvedUrl("resim/atesB.jpg") : "" }
    Isik { id: rL; source: o.lambaYuk ? Qt.resolvedUrl("resim/lamba.jpg") : "" }
    Isik { id: rAy; source: o.geceVar ? Qt.resolvedUrl("resim/ay.jpg") : "" }
    Isik { id: rGun; source: o.gunVar ? Qt.resolvedUrl("resim/gun.jpg") : "" }
    Isik { id: rGunes; source: o.gunVar ? Qt.resolvedUrl("resim/gunes.jpg") : "" }
    property real tv: 0                   // televizyonun ışığı (0 kapalı) ve rengi: Televizyon.qml sürer
    property color tvRenk: "#ffffff"
    property bool tvYuk: false
    onTvChanged: if (tv > 0.001) tvYuk = true
    Image { id: rTv; visible: false; asynchronous: true; cache: false; smooth: true; source: o.tvYuk ? Qt.resolvedUrl("resim/tv.jpg") : "" }
    Isik { id: iDerin; smooth: false; source: Qt.resolvedUrl("resim/derin.png") }
    Isik { id: iDelik; source: Qt.resolvedUrl("resim/delik.png") }

    // karakterlerin gördüğü ışık (oda resmindekiyle uyumlu)
    QtObject {
        id: isiklar
        readonly property real y: o.yay > 50 ? 1 : Math.max(0, Math.min(1, (o.yay - 0.4) / 2.2))
        readonly property vector4d is1: Qt.vector4d(2.47 + 0.05 * o.tr2, 0.62 + 0.05 * o.tr1, 7.05, o.atesI * 7.5 * y)
        readonly property vector4d rn1: Qt.vector4d(1.0, 0.50, 0.20, 1)
        readonly property vector4d is2: Qt.vector4d(-1.67, 0.94, 6.58, o.lamba * 0.55)
        readonly property vector4d rn2: Qt.vector4d(1.0, 0.62, 0.30, 1)
        // üçüncü ışık: açılışta kibrit, sonra televizyon (ikisi aynı anda olmaz)
        readonly property bool kb: o.kibritGuc > 0.001
        readonly property vector4d is3: kb ? Qt.vector4d(o.kibX, o.kibY, o.kibD - 0.10, o.kibritGuc * 0.55) : Qt.vector4d(2.25, 1.90, 6.95, o.tv * 1.25)
        readonly property vector4d rn3: kb ? Qt.vector4d(1.0, 0.60, 0.26, 1) : Qt.vector4d(Math.pow(o.tvRenk.r, 2.2), Math.pow(o.tvRenk.g, 2.2), Math.pow(o.tvRenk.b, 2.2), 1)
        readonly property real ga: o.gunI * (0.25 + 0.75 * o.perde)
        readonly property vector4d ort: Qt.vector4d(o.atesI * y * 0.17 + o.ayI * 0.012 + ga * 0.225 + o.lamba * 0.03, o.atesI * y * 0.085 + o.ayI * 0.017 + ga * 0.215 + o.lamba * 0.018, o.atesI * y * 0.040 + o.ayI * 0.030 + ga * 0.21 + o.lamba * 0.008, 1)
        readonly property vector4d arka: Qt.vector4d(o.ayI * 0.09 + ga * 1.0, o.ayI * 0.14 + ga * 1.05, o.ayI * 0.26 + ga * 1.1, 1)
        readonly property vector4d ust: Qt.vector4d(ga * 0.24, ga * 0.225, ga * 0.205, 1)
    }

    property var adam: null
    property var kedi: null
    ShaderEffect {
        id: odaResmi
        anchors.fill: parent
        z: 0
        property real iA: o.atesI * o.atesK * (0.5 + 0.34 * o.tr2)
        property real iB: o.atesI * o.atesK * (0.5 - 0.34 * o.tr2)
        property real iL: o.lamba
        property real iAy: o.ayI
        property real iGun: o.gunI * 1.45
        property real iGunes: o.gunI * 7.0 * (o.s ? o.s.gunesK : 1)
        property real yay: o.yay
        property real perde: o.perde
        property real t: o.t
        property vector4d kibrit: Qt.vector4d(o.kibX, o.kibY, o.kibD, o.kibritGuc)
        property vector4d kibritR: Qt.vector4d(1.0, 0.55, 0.22, 1)
        property vector4d s1: o.adam ? Qt.vector4d(o.adam.kare.x, o.adam.kare.y, o.adam.kare.z, o.adam.kare.w) : Qt.vector4d(0, 0, 1, 1)
        property vector4d s2: o.kedi ? Qt.vector4d(o.kedi.kare.x, o.kedi.kare.y, o.kedi.kare.z, o.kedi.kare.w) : Qt.vector4d(0, 0, 1, 1)
        property vector4d sd: Qt.vector4d(o.adam ? o.adam.d : 7, o.kedi ? o.kedi.d : 7, o.adam ? o.adam.gor : 0, o.kedi ? o.kedi.gor : 0)
        property vector4d y1: o.adam ? Qt.vector4d(o.adam.kx + 0.03 * o.adam.yon, o.adam.d, 0.30, o.adam.gor * (o.adam.ky > 0.02 || o.adam.kal > 0.5 && o.adam.any > 0.3 ? 0.0 : 0.50)) : Qt.vector4d(0, 0, 1, 0)
        property vector4d y2: o.kedi ? Qt.vector4d(o.kedi.kx, o.kedi.d - 0.02, 0.26, o.kedi.gor * (o.kedi.ky > 0.05 ? 0.0 : 0.55)) : Qt.vector4d(0, 0, 1, 0)
        property real karartma: o.karartma
        property vector4d tvR: Qt.vector4d(Math.pow(o.tvRenk.r, 2.2), Math.pow(o.tvRenk.g, 2.2), Math.pow(o.tvRenk.b, 2.2), o.tv * o.tvK)
        property var tTv: rTv
        property vector4d karY: Qt.vector4d(o.karYer, o.karMi, 0, 0)
        property var tA: rA; property var tB: rB; property var tL: rL; property var tAy: rAy; property var tGun: rGun; property var tGunes: rGunes
        property var derin: iDerin
        property var siluet1: o.adam ? o.adam.katman : iDerin
        property var siluet2: o.kedi ? o.kedi.katman : iDerin
        fragmentShader: Qt.resolvedUrl("shaders/oda.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error) { console.warn("Nord Night lock screen: room shader:", log); o.hata = true; }
    }

    // ---- pencere ---- (delik.png'nin kapladığı yer; oda resmine göre 0..1)
    readonly property rect pen: Qt.rect(0.4055, 0.3705, 0.1385, 0.1800)
    property real bugu: 0
    property real buguR: 0.12
    property point buguY: Qt.point(0.5, 0.55)
    property real tren: -1
    readonly property alias camOnu: camOn
    Item {
        id: penAlan
        x: o.pen.x * o.width; y: o.pen.y * o.height; width: o.pen.width * o.width; height: o.pen.height * o.height
        z: 1
        // gizli öğelerin içindeki katmanlar çizilmez; o yüzden görünür durup kaynak olunca gizlenirler
        Arka { id: disari; anchors.fill: parent; s: o.s; tren: o.tren }
        Item { id: camOn; anchors.fill: parent; clip: true }
        ShaderEffectSource { id: disK; sourceItem: disari; hideSource: true; visible: false; smooth: true }
        ShaderEffectSource { id: onK; sourceItem: camOn; hideSource: true; visible: false; smooth: true }
        ShaderEffect {
            anchors.fill: parent
            property vector4d yerE: Qt.vector4d(o.pen.x, o.pen.y, o.pen.width, o.pen.height)
            property real buz: o.s ? o.s.mev.kar : 1
            property real bugu: o.bugu; property point buguY: o.buguY; property real buguR: o.buguR
            property real ates: o.atesI; property real gece: o.gece; property real en: width / Math.max(1, height); property real t: o.t
            property var dis: disK; property var on: onK; property var delik: iDelik
            fragmentShader: Qt.resolvedUrl("shaders/pencere.frag.qsb")
        }
    }
    // ---- perde ----
    property real perdeTitre: 0
    property real perdeGolge: 0           // kapalı perdenin arkasında duran ayının gölgesi
    ShaderEffect {
        id: perdeE
        readonly property real d: 8.42
        x: o.ex(-1.30, d); y: o.ey(2.285, d); width: o.ex(0.80, d) - x; height: o.ey(0.70, d) - y
        z: 100 - d * 10
        property real acik: o.perde; property real t: o.t; property real en: width / Math.max(1, height)
        property real ates: o.atesI * isiklar.y * 0.50; property real gun: o.gunI; property real ay: o.gece * o.ayK; property real lamba: o.lamba * 0.45
        property real golgeK: o.perdeGolge; property point golgeY: Qt.point(0.50, 0.52); property real titre: o.perdeTitre
        fragmentShader: Qt.resolvedUrl("shaders/perde.frag.qsb")
    }
    ShaderEffect {   // gün ışığı hüzmesi
        visible: guc > 0.01
        x: o.ex(-1.45, 7.3); y: o.ey(2.05, 8.5); width: o.ex(0.95, 7.3) - x; height: o.ey(0.0, 6.3) - y
        z: 36
        property real guc: o.gunI * o.perde * (o.s ? o.s.gunesK : 1); property real t: o.t
        fragmentShader: Qt.resolvedUrl("shaders/huzme.frag.qsb")
    }
    // ---- ateş ----
    property real atesRuzgar: 0
    ShaderEffect {
        readonly property real d: 7.60
        readonly property real bx: 2.86
        x: o.ex(bx - 0.46, d); width: o.ex(bx + 0.46, d) - x; y: o.ey(1.06, d); height: o.ey(0.26, d) - y
        z: 100 - d * 10
        visible: guc > 0.003 || kor > 0.01
        property vector4d yerE: Qt.vector4d(x / o.width, y / o.height, width / o.width, height / o.height)
        property point px: Qt.point(1 / 3840, 1 / 2160)
        property real t: o.t; property real guc: Math.max(0, Math.min(1, o.ates * (1 + 0.06 * o.tr1))); property real kor: o.kor
        property real derinlik: 7.36; property real ruzgar: o.atesRuzgar; property real en: width / Math.max(1, height)
        property var derin: iDerin
        fragmentShader: Qt.resolvedUrl("shaders/ates.frag.qsb")
    }
    // kıvılcımlar
    property real kivilcim: 0             // 0..1: odun atınca parlar
    Repeater {
        model: 16
        Rectangle {
            required property int index
            readonly property real om: 1.5 + (index * 37 % 11) * 0.12
            readonly property real p: ((o.t / om) + index * 0.37) % 1
            readonly property real a: o.ates * (index < 4 ? 0.5 : 0) + o.kivilcim * (1 - p)
            visible: a > 0.02
            width: o.height * 0.0016 * (1 - 0.5 * p); height: width * 1.5; radius: width / 2
            x: o.ex(2.80 + ((index * 53 % 17) / 17 - 0.5) * 0.45 + 0.05 * Math.sin(p * 9 + index), 7.5); y: o.ey(0.38 + p * (0.45 + (index % 5) * 0.07), 7.5)
            z: 26
            color: Qt.rgba(1, 0.62 - 0.25 * p, 0.22, 1); opacity: Math.min(1, a) * Math.sin(Math.PI * Math.min(1, p * 1.05))
        }
    }
    // gaz lambasının alevi ve halesi
    Item {
        x: o.ex(-1.667, 6.58); y: o.ey(0.925, 6.58); z: 36; visible: o.lamba > 0.005
        readonly property real u: o.mpx(6.5)
        Rectangle { width: parent.u * 0.018; height: parent.u * (0.050 + 0.004 * o.tr1); x: -width / 2; y: -height * 0.8; radius: width / 2; color: "#fff0c4"; opacity: Math.min(1, o.lamba * 1.4) }
        Image { source: Qt.resolvedUrl("resim/hale.png"); width: parent.u * 0.62; height: width; x: -width / 2; y: -height / 2 - parent.u * 0.02; opacity: o.lamba * (0.62 + 0.05 * o.tr1); smooth: true; asynchronous: true }
    }
    // kibritin alevi
    Item {
        x: o.ex(o.kibX, o.kibD); y: o.ey(o.kibY, o.kibD); z: 100 - o.kibD * 10 + 1.5; visible: o.kibritGuc > 0.01
        readonly property real u: o.mpx(o.kibD)
        Image { source: Qt.resolvedUrl("resim/hale.png"); width: parent.u * 0.55 * Math.sqrt(o.kibritGuc); height: width; x: -width / 2; y: -height / 2; opacity: Math.min(1, o.kibritGuc) * 0.8; asynchronous: true }
        Rectangle { width: parent.u * 0.014; height: parent.u * (0.034 + 0.006 * Math.sin(o.t * 21)) * Math.min(1.5, o.kibritGuc); x: -width / 2; y: -height; radius: width / 2; color: "#ffe9b0"; rotation: 5 * Math.sin(o.t * 13); transformOrigin: Item.Bottom }
    }
    // toz: gündüz hüzmenin içinde ağır ağır döner
    Repeater {
        model: o.gunI > 0.05 ? 26 : 0
        Rectangle {
            required property int index
            readonly property real r1: (index * 7919 % 997) / 997; readonly property real r2: (index * 4801 % 991) / 991
            width: o.height * (0.0011 + 0.0010 * r1); height: width; radius: width / 2; z: 37; color: "#fff3d8"
            x: o.ex(-1.1 + 1.6 * r1 + 0.10 * Math.sin(o.t * 0.13 + index), 7.4); y: o.ey(0.3 + ((r2 + o.t * 0.006 * (0.5 + r1)) % 1) * 1.5, 7.4)
            opacity: o.gunI * o.perde * (o.s ? o.s.gunesK : 1) * (0.10 + 0.40 * Math.pow(0.5 + 0.5 * Math.sin(o.t * (0.4 + r2) + index * 2.4), 2))
        }
    }
}
