.pragma library

// Kroko'nun drop hareketleri. Her hareket t = 0..1 için bir "poz" döndürür.
// Ölçüler Kroko'nun 64x64'lük çizim alanında, açılar derece.

var MOVES = ["glasses", "breakdance", "guitar", "moonwalk", "chain", "tail"];
var COMBO = ["moonwalk", "chain", "guitar", "breakdance", "glasses", "tail"];
var NAMES = {
    glasses: "Gözlük atma",
    breakdance: "Breakdance",
    guitar: "Gitar solosu",
    moonwalk: "Moonwalk",
    chain: "Zincir sallama",
    tail: "Kuyruk vuruşu"
};
// v23: İngilizce adlar (dil ayarı English iken)
var NAMES_EN = {
    glasses: "Shades toss",
    breakdance: "Breakdance",
    guitar: "Guitar solo",
    moonwalk: "Moonwalk",
    chain: "Chain swing",
    tail: "Tail slam"
};
function moveName(move, ing) {
    return (ing ? NAMES_EN : NAMES)[move] || move;
}
var DURATION = { glasses: 1700, breakdance: 2000, guitar: 2400, moonwalk: 2600, chain: 2000, tail: 1500 };
var SOFT = ["moonwalk", "chain"];   // hafif drop'ta eğilim
var HARD = ["glasses", "tail"];     // sert drop'ta eğilim
var SLAM_AT = 0.42;                 // kuyruk yere bu anda vuruyor

// ön kolun omuz noktası ve boyu (Kroko.qml ile aynı)
var ARM_X = 39.75, ARM_Y = 34, ARM_L = 11.5;

function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }
function seg(t, a, b) { return clamp((t - a) / (b - a), 0, 1); }
function sine(p) { return 0.5 - 0.5 * Math.cos(Math.PI * p); }
function outQ(p) { return 1 - (1 - p) * (1 - p); }
function inQ(p) { return p * p; }
function outBack(p) { var c = 1.70158; p -= 1; return 1 + (c + 1) * p * p * p + c * p * p; }
function arc(p) { return Math.sin(Math.PI * p); }
function lerp(a, b, p) { return a + (b - a) * p; }

function base() {
    return {
        x: 0, y: 0, rot: 0, ox: 32, oy: 44, sc: 1,
        fa: NaN, ba: NaN, tail: NaN, head: NaN, jaw: NaN,
        legA: 0, legB: 0,
        shX: 0, shY: 0, shR: 0,
        guitar: 0, gRot: 0,
        prop: 0, propA: 0, hx: 0, hy: 0,
        chain: 1,
        hat: 0, hatTip: 0,
        bursts: []
    };
}
var REST = base();

function hand(p, fa) {
    var r = fa * Math.PI / 180;
    p.hx = ARM_X - ARM_L * Math.sin(r);
    p.hy = ARM_Y + ARM_L * Math.cos(r);
}

// 1) gözlüğü havaya atar, takla attırır, burnunun ucunda yakalar
function glasses(t) {
    var p = base();
    var a = seg(t, 0, 0.14), f = seg(t, 0.14, 0.62), l = seg(t, 0.62, 0.82), r = seg(t, 0.82, 1);
    if (t < 0.14) {
        p.y = 2.5 * sine(a);
        p.head = 4 * sine(a);
        p.fa = lerp(-18, 20, sine(a));
    } else if (t < 0.62) {
        p.y = 2.5 * (1 - outQ(seg(f, 0, 0.2))) - 3.5 * arc(seg(f, 0, 0.45));
        p.shX = 20 * sine(f);
        p.shY = -11 * arc(f) + 1.5 * sine(f);
        p.shR = 720 * sine(f);
        p.head = f < 0.5 ? lerp(4, -12, sine(f * 2)) : lerp(-12, -6, sine((f - 0.5) * 2));
        p.fa = lerp(20, -130, outQ(seg(f, 0, 0.25)));
    } else if (t < 0.82) {
        p.shX = 20;
        p.shY = 1.5 - 1.5 * arc(seg(l, 0, 0.4));
        p.shR = 10 * Math.sin(l * Math.PI * 3) * (1 - l);
        p.head = -6;
        p.jaw = 8;
        p.fa = -100;
        p.ba = 130;
    } else {
        p.shX = lerp(20, 0, sine(r));
        p.shY = lerp(1.5, 0, sine(r)) - 6 * arc(r);
        p.shR = -360 * sine(r);
        p.head = lerp(-6, 0, sine(r));
        p.jaw = 8 * (1 - r);
    }
    return p;
}

// 2) sırtüstü yatar, fırıldak gibi döner, donma pozuyla kalkar
function breakdance(t) {
    var p = base();
    var d = seg(t, 0, 0.16), s = seg(t, 0.16, 0.84), u = seg(t, 0.84, 1);
    p.ox = 32; p.oy = 38;
    if (t < 0.16) {
        p.rot = -85 * sine(d);
        p.y = -1 * sine(d);
        p.sc = 1 - 0.3 * sine(d);
        p.fa = lerp(-18, -150, d);
    } else if (t < 0.84) {
        p.rot = -85 - 720 * sine(s);
        p.y = -1;
        p.sc = 0.7;
        var k = Math.sin(s * Math.PI * 10);
        p.legA = 3.5 * Math.max(0, k);
        p.legB = 3.5 * Math.max(0, -k);
        p.fa = -150;
        p.ba = 150;
        p.tail = 30;
    } else {
        p.rot = lerp(-805, -720, outBack(u));
        p.y = -1 * (1 - outQ(u)) - 2.5 * arc(u);
        p.sc = lerp(0.7, 1, u);
        p.fa = -165;
        p.ba = 25;
        p.jaw = 6;
    }
    return p;
}

// 3) elinde neon gitar belirir, dizleri üstünde kayar, solo atar
function guitar(t) {
    var p = base();
    var i = seg(t, 0, 0.1), k = seg(t, 0.1, 0.2), sl = seg(t, 0.12, 0.5), so = seg(t, 0.5, 0.86), o = seg(t, 0.86, 1);
    p.guitar = t < 0.1 ? outBack(i) : (t > 0.86 ? 1 - sine(o) : 1);
    p.ox = 30; p.oy = 58;
    var knee = t < 0.86 ? sine(k) : 1 - sine(o);
    p.y = 4.5 * knee;
    p.legA = 4.5 * knee;
    p.legB = 4.5 * knee;
    p.rot = -13 * knee;
    p.x = t < 0.5 ? 12 * outQ(sl) : (t < 0.86 ? 12 : lerp(12, 0, sine(o)));
    p.fa = -72 + (t >= 0.5 && t < 0.86 ? 6 * Math.sin(so * Math.PI * 6) : 0);
    p.ba = 40 + (t >= 0.5 && t < 0.86 ? 22 * Math.sin(so * Math.PI * 16) : 0);
    p.gRot = t >= 0.5 && t < 0.86 ? 4 * Math.sin(so * Math.PI * 8) : 0;
    p.head = t >= 0.5 && t < 0.86 ? 4 + 9 * Math.sin(so * Math.PI * 8) : -4 * knee;
    p.jaw = t >= 0.5 && t < 0.86 ? 10 : 0;
    p.bursts = [
        { p: seg(t, 0.5, 0.78), x: 58, y: 34, kind: 3 },
        { p: seg(t, 0.66, 0.94), x: 58, y: 34, kind: 3 }
    ];
    return p;
}

// 4) adacığın bir ucundan öbürüne geri geri kayar, sonunda şapka hareketi
function moonwalk(t) {
    var p = base();
    var g = seg(t, 0, 0.12), m = seg(t, 0.12, 0.72), h = seg(t, 0.72, 0.88), b = seg(t, 0.88, 1);
    p.ox = 32; p.oy = 60;
    p.hat = t < 0.1 ? outBack(seg(t, 0, 0.1)) : (t > 0.93 ? 1 - seg(t, 0.93, 1) : 1);
    if (t < 0.12) {
        p.x = 13 * sine(g);
        p.y = -2 * arc(g);
    } else if (t < 0.72) {
        p.x = lerp(13, -15, m);
        var ph = Math.sin(m * Math.PI * 8);
        p.legA = 2.8 * Math.max(0, ph);
        p.legB = 2.8 * Math.max(0, -ph);
        p.rot = 3;
        p.fa = -30 + 12 * ph;
        p.ba = 30 - 12 * ph;
        p.head = 4;
    } else if (t < 0.88) {
        var up = outBack(seg(h, 0, 0.45));
        p.x = -15;
        p.fa = lerp(-30, -172, up);
        p.ba = 30;
        p.head = 10 * sine(seg(h, 0, 0.45));
        p.hatTip = arc(h);
        p.rot = 3 * (1 - h);
    } else {
        p.x = lerp(-15, 0, sine(b));
        p.y = -4 * arc(b);
        p.fa = lerp(-172, -18, sine(b));
        p.head = 10 * (1 - sine(b));
    }
    return p;
}

// 5) altın zinciri pervane gibi çevirir, etrafa küçük konfetiler saçılır
function chain(t) {
    var p = base();
    var u = seg(t, 0, 0.15), s = seg(t, 0.15, 0.85), d = seg(t, 0.85, 1);
    p.chain = t < 0.1 || t > 0.9 ? 1 : 0;
    p.prop = t < 0.15 ? clamp(outBack(u), 0, 1.1) : (t > 0.85 ? 1 - sine(d) : 1);
    p.fa = t < 0.15 ? lerp(-18, -120, outBack(u)) : (t > 0.85 ? lerp(-120, -18, sine(d)) : -120 + 5 * Math.sin(s * Math.PI * 12));
    p.propA = 300 * u + 360 * 7 * s + 200 * d;
    p.head = -6 * (t > 0.85 ? 1 - d : sine(u));
    p.jaw = t > 0.15 && t < 0.85 ? 7 : 0;
    p.ba = 60;
    hand(p, p.fa);
    p.bursts = [
        { p: seg(t, 0.28, 0.68), x: p.hx, y: p.hy, kind: 0 },
        { p: seg(t, 0.52, 0.94), x: p.hx, y: p.hy, kind: 1 }
    ];
    return p;
}

// 6) kuyruğunu yere vurur: dock sarsılır, adacıkların kenarı neon çakar
function tail(t) {
    var p = base();
    var up = seg(t, 0, 0.34), sl = seg(t, 0.34, SLAM_AT), rec = seg(t, SLAM_AT, 1);
    p.ox = 32; p.oy = 60;
    if (t < 0.34) {
        p.tail = lerp(4, 48, sine(up));
        p.rot = 6 * sine(up);
        p.y = 1.5 * sine(up);
        p.head = -5 * sine(up);
        p.fa = lerp(-18, -60, sine(up));
        p.ba = lerp(18, 70, sine(up));
    } else if (t < SLAM_AT) {
        p.tail = lerp(48, -14, inQ(sl));
        p.rot = lerp(6, -3, sl);
        p.y = 1.5;
        p.head = lerp(-5, 6, sl);
        p.fa = -60;
        p.ba = 70;
    } else {
        p.tail = 4 - 18 * Math.exp(-5 * rec) * Math.cos(rec * Math.PI * 4);
        p.rot = -3 * (1 - sine(rec));
        p.y = -3 * arc(seg(rec, 0, 0.35));
        p.head = 6 * Math.exp(-4 * rec) * Math.cos(rec * Math.PI * 6);
        p.jaw = 12 * (1 - sine(seg(rec, 0, 0.6)));
        p.fa = lerp(-60, -18, sine(rec));
        p.ba = lerp(70, 18, sine(rec));
        p.bursts = [{ p: seg(t, SLAM_AT, 0.9), x: 5, y: 57, kind: 2 }];
    }
    return p;
}

var FN = { glasses: glasses, breakdance: breakdance, guitar: guitar, moonwalk: moonwalk, chain: chain, tail: tail };

function pose(move, t) {
    var f = FN[move];
    return f ? f(clamp(t, 0, 1)) : REST;
}

// ---------- parçacıklar ----------
function rnd(n) {
    var x = Math.sin(n * 12.9898 + 78.233) * 43758.5453;
    return x - Math.floor(x);
}
var CONFETTI = ["#ff2e97", "#00f0ff", "#ffd319", "#b967ff", "#7cff6b", "#ff8a3d"];

// bir patlamadaki j. parçanın hali; görünmüyorsa null
function particle(b, j, n) {
    if (!b || b.p <= 0 || b.p >= 1)
        return null;
    var p = b.p, k = b.kind, r1 = rnd(j + k * 31), r2 = rnd(j * 3.7 + k * 7), r3 = rnd(j * 9.1 + k);
    var ang, sp, g, size, col;
    if (k === 2) {          // toz bulutu
        ang = -Math.PI * (0.08 + 0.84 * (j + r1 * 0.6) / n);
        sp = 5 + 6 * r2;
        g = 3;
        size = 2 + 1.6 * r3;
        col = "#c9a6ff";
    } else if (k === 3) {   // gitar kıvılcımı
        ang = -Math.PI * (0.05 + 0.75 * r1);
        sp = 8 + 10 * r2;
        g = 10;
        size = 0.9 + 0.8 * r3;
        col = ["#00f0ff", "#ff2e97", "#ffd319"][j % 3];
    } else {                // konfeti
        ang = Math.PI * 2 * (j + 0.7 * r1) / n + k * 0.4;
        sp = 9 + 11 * r2;
        g = 14;
        size = 1.1 + 0.9 * r3;
        col = CONFETTI[(j + k) % CONFETTI.length];
    }
    var e = outQ(p);
    return {
        x: b.x + Math.cos(ang) * sp * e,
        y: b.y + Math.sin(ang) * sp * e + g * p * p,
        s: size,
        r: (r3 - 0.5) * 900 * p,
        o: 1 - Math.pow(p, 1.6),
        c: col,
        round: k === 2
    };
}

// ---------- torba ----------
function shuffled(last) {
    var a = MOVES.slice();
    for (var i = a.length - 1; i > 0; --i) {
        var j = Math.floor(Math.random() * (i + 1));
        var x = a[i]; a[i] = a[j]; a[j] = x;
    }
    if (a[0] === last) {   // torba değişirken bile art arda aynısı gelmesin
        var x2 = a[0]; a[0] = a[1]; a[1] = x2;
    }
    return a;
}

// torbadan bir hareket çeker; strength 0..1 (drop sertliği, bilinmiyorsa -1)
function draw(state, strength) {
    if (!state.bag || state.bag.length === 0)
        state.bag = shuffled(state.last);
    var want = strength < 0 ? [] : (strength < 0.35 ? SOFT : (strength > 0.65 ? HARD : []));
    // bir önceki hareket torbada kaldıysa (yeni torba) seçilmez
    var ok = [];
    for (var i = 0; i < state.bag.length; ++i)
        if (state.bag[i] !== state.last || state.bag.length === 1)
            ok.push(i);
    var idx = ok[0];
    if (want.length && Math.random() < 0.75) {
        for (var j = 0; j < ok.length; ++j) {
            if (want.indexOf(state.bag[ok[j]]) !== -1) { idx = ok[j]; break; }
        }
    }
    var m = state.bag.splice(idx, 1)[0];
    state.last = m;
    return m;
}
