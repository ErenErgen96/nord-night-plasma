.pragma library
// v8.3: tabelanın ve çitin ortak ahşap, kar ve ot çizimi (Canvas 2d). Renkler Qt.rgba, u: ekran yüksekliği.
function rgb(c, m, al) { return Qt.rgba(Math.min(1, c.r * m), Math.min(1, c.g * m), Math.min(1, c.b * m), al === undefined ? 1 : al); }
function ras(tohum) {           // küçük, tekrarlanabilir rastgelelik
    var s = tohum * 7919 + 17;
    return function () { s = (s * 16807) % 2147483647; return (s & 0xffffff) / 0xffffff; };
}
// yatay tahta: uçları düzensiz, üst kenarı ışıklı, damarlı ve budaklı
function tahta(ctx, x, y, w, h, A, tohum, u) {
    var r = ras(tohum + 1), m = 0.90 + 0.18 * r(), c = u * 0.0016;
    var xs = x - u * 0.0030 * r(), xe = x + w + u * 0.0030 * r();
    function yol() {
        ctx.beginPath();
        ctx.moveTo(xs + c * r(), y);
        ctx.lineTo(xe - c, y + c * 0.3);
        ctx.lineTo(xe, y + h * 0.35); ctx.lineTo(xe - c * 0.7, y + h * 0.55); ctx.lineTo(xe - c * 0.1, y + h - c * 0.4);
        ctx.lineTo(xs + c * 0.4, y + h);
        ctx.lineTo(xs, y + h * 0.62); ctx.lineTo(xs + c * 0.8, y + h * 0.40);
        ctx.closePath();
    }
    var g = ctx.createLinearGradient(0, y, 0, y + h);
    g.addColorStop(0.00, rgb(A, m * 1.28)); g.addColorStop(0.10, rgb(A, m * 1.06)); g.addColorStop(0.70, rgb(A, m * 0.96));
    g.addColorStop(0.92, rgb(A, m * 0.74)); g.addColorStop(1.00, rgb(A, m * 0.52));
    ctx.fillStyle = g; yol(); ctx.fill();
    ctx.save(); yol(); ctx.clip();
    // budak ve çevresinden dolanan damarlar
    var bx = x + w * (0.12 + 0.76 * r()), by = y + h * (0.35 + 0.35 * r()), br = h * (0.07 + 0.05 * r());
    ctx.lineWidth = Math.max(0.8, u * 0.00055);
    var n = Math.max(4, Math.round(h / (u * 0.0030)));
    for (var i = 0; i < n; i++) {
        var yy = y + h * (i + 0.5 + 0.5 * (r() - 0.5)) / n, d = yy - by, it = (d >= 0 ? 1 : -1) * br * 1.7 * Math.exp(-Math.abs(d) / (br * 2.2));
        ctx.strokeStyle = rgb(A, m * (r() < 0.3 ? 1.22 : 0.70), 0.30 + 0.30 * r());
        ctx.beginPath();
        ctx.moveTo(xs, yy);
        ctx.bezierCurveTo(xs + (bx - xs) * 0.5, yy + h * 0.05 * (r() - 0.5), bx - br * 4, yy, bx - br * 1.6, yy + it * 0.7);
        ctx.quadraticCurveTo(bx, yy + it * 1.3, bx + br * 1.6, yy + it * 0.7);
        ctx.bezierCurveTo(bx + br * 4, yy, xe - (xe - bx) * 0.4, yy + h * 0.06 * (r() - 0.5), xe, yy);
        ctx.stroke();
    }
    ctx.fillStyle = rgb(A, m * 0.48); ctx.beginPath(); ctx.ellipse(bx - br * 1.25, by - br * 0.75, br * 2.5, br * 1.5); ctx.fill();
    ctx.fillStyle = rgb(A, m * 0.72); ctx.beginPath(); ctx.ellipse(bx - br * 0.7, by - br * 0.4, br * 1.4, br * 0.8); ctx.fill();
    // uçtan giren çatlak
    ctx.strokeStyle = rgb(A, 0.34, 0.9); ctx.lineWidth = Math.max(1, u * 0.0007);
    var cy = y + h * (0.3 + 0.4 * r()), sag = r() < 0.5, L = u * (0.006 + 0.012 * r());
    ctx.beginPath(); ctx.moveTo(sag ? xe : xs, cy); ctx.lineTo((sag ? xe - L * 0.6 : xs + L * 0.6), cy + h * 0.03); ctx.lineTo((sag ? xe - L : xs + L), cy + h * 0.01); ctx.stroke();
    ctx.restore();
}
// dik yuvarlak direk: hafif kıvrık, budaklı; tepesi kesik
function direk(ctx, x, y0, y1, w, A, tohum, u) {
    var r = ras(tohum + 40), g = ctx.createLinearGradient(x - w / 2, 0, x + w / 2, 0);
    g.addColorStop(0.00, rgb(A, 0.46)); g.addColorStop(0.30, rgb(A, 0.80)); g.addColorStop(0.66, rgb(A, 1.12)); g.addColorStop(0.88, rgb(A, 0.84)); g.addColorStop(1.00, rgb(A, 0.55));
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.moveTo(x - w * 0.46, y0 + w * 0.12);
    ctx.quadraticCurveTo(x - w * 0.56, (y0 + y1) / 2, x - w * 0.56, y1);
    ctx.lineTo(x + w * 0.56, y1);
    ctx.quadraticCurveTo(x + w * 0.42, (y0 * 2 + y1) / 3, x + w * 0.46, y0 + w * 0.12);
    ctx.closePath(); ctx.fill();
    ctx.fillStyle = rgb(A, 1.34); ctx.beginPath(); ctx.ellipse(x - w * 0.46, y0, w * 0.92, w * 0.28); ctx.fill();
    ctx.strokeStyle = rgb(A, 0.80); ctx.lineWidth = Math.max(0.7, u * 0.0005); ctx.beginPath(); ctx.ellipse(x - w * 0.24, y0 + w * 0.06, w * 0.48, w * 0.15); ctx.stroke();
    for (var i = 0; i < 7; i++) {
        var xx = x + w * (0.80 * r() - 0.40), a = y0 + w * 0.4 + (y1 - y0 - w) * r() * 0.8;
        ctx.strokeStyle = rgb(A, 0.40, 0.55); ctx.beginPath(); ctx.moveTo(xx, a); ctx.lineTo(xx + w * 0.04 * (r() - 0.5), Math.min(y1, a + u * (0.006 + 0.016 * r()))); ctx.stroke();
    }
}
// eğik destek: a noktasından b noktasına kalas
function destek(ctx, ax, ay, bx, by, w, A) {
    var dx = bx - ax, dy = by - ay, L = Math.sqrt(dx * dx + dy * dy), nx = -dy / L * w / 2, ny = dx / L * w / 2;
    ctx.fillStyle = rgb(A, 0.66); ctx.beginPath(); ctx.moveTo(ax + nx, ay + ny); ctx.lineTo(bx + nx, by + ny); ctx.lineTo(bx - nx, by - ny); ctx.lineTo(ax - nx, ay - ny); ctx.closePath(); ctx.fill();
    ctx.fillStyle = rgb(A, 1.02); ctx.beginPath(); ctx.moveTo(ax - nx * 0.1, ay - ny * 0.1); ctx.lineTo(bx - nx * 0.1, by - ny * 0.1); ctx.lineTo(bx - nx * 0.9, by - ny * 0.9); ctx.lineTo(ax - nx * 0.9, ay - ny * 0.9); ctx.closePath(); ctx.fill();
}
function civi(ctx, x, y, u) {
    ctx.fillStyle = "#1c1f25"; ctx.beginPath(); ctx.arc(x, y, u * 0.0014, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = Qt.rgba(0.62, 0.66, 0.72, 0.75); ctx.beginPath(); ctx.arc(x - u * 0.0003, y - u * 0.0004, u * 0.0006, 0, Math.PI * 2); ctx.fill();
}
// bir kenarın üstüne oturan kar: kabarık, altı hafif sarkık. y: kenar
function karOrt(ctx, x0, x1, y, kal, K, tohum, u) {
    var r = ras(tohum + 90), n = Math.max(4, Math.round((x1 - x0) / (u * 0.011))), ust = [], alt = [], i;
    for (i = 0; i <= n; i++) {
        var q = i / n, kn = Math.min(1, Math.sqrt(Math.min(q, 1 - q) * n / 1.1));
        ust.push([x0 + (x1 - x0) * q, y - kal * (0.12 + (0.62 + 0.42 * r()) * kn)]);
        alt.push([x0 + (x1 - x0) * q, y + kal * (0.10 + 0.34 * r() * kn)]);
    }
    var g = ctx.createLinearGradient(0, y - kal, 0, y + kal * 0.45);
    g.addColorStop(0, rgb(K, 1.06)); g.addColorStop(0.55, rgb(K, 0.97)); g.addColorStop(1, rgb(K, 0.70));
    ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(alt[0][0], alt[0][1]); ctx.lineTo(ust[0][0], ust[0][1]);
    for (i = 1; i < n; i++) ctx.quadraticCurveTo(ust[i][0], ust[i][1], (ust[i][0] + ust[i + 1][0]) / 2, (ust[i][1] + ust[i + 1][1]) / 2);
    ctx.quadraticCurveTo(ust[n][0] + kal * 0.3, ust[n][1], alt[n][0], alt[n][1]);
    for (i = n - 1; i > 0; i--) ctx.quadraticCurveTo(alt[i][0], alt[i][1], (alt[i][0] + alt[i - 1][0]) / 2, (alt[i][1] + alt[i - 1][1]) / 2);
    ctx.closePath(); ctx.fill();
}
function sarkit(ctx, x, y, b, u) {
    var g = ctx.createLinearGradient(0, y, 0, y + b);
    g.addColorStop(0, Qt.rgba(0.86, 0.92, 1.0, 0.75)); g.addColorStop(1, Qt.rgba(0.80, 0.90, 1.0, 0.35));
    ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(x - u * 0.0009, y); ctx.lineTo(x + u * 0.0009, y); ctx.lineTo(x + u * 0.0001, y + b); ctx.closePath(); ctx.fill();
}
// direğin dibindeki yığın: üstü yuvarlak, eteği zemine karışıp kaybolur (kar ya da toprak)
function yigin(ctx, x, y, gen, yuk, D, sag) {
    var g = ctx.createLinearGradient(0, y - yuk, 0, y + yuk * 0.95);
    g.addColorStop(0, rgb(D, 1.07)); g.addColorStop(0.35, rgb(D, 0.99)); g.addColorStop(0.55, rgb(D, 0.95, 0.90)); g.addColorStop(0.80, rgb(D, 0.94, 0.38)); g.addColorStop(1, rgb(D, 0.94, 0));
    ctx.fillStyle = g; ctx.beginPath();
    ctx.moveTo(x - gen, y + yuk * 0.95);
    ctx.bezierCurveTo(x - gen * 0.72, y + yuk * 0.45, x - gen * 0.60, y - yuk * 0.25, x - gen * (sag ? 0.30 : 0.12), y - yuk * 0.82);
    ctx.bezierCurveTo(x - gen * 0.02, y - yuk * 1.06, x + gen * 0.20, y - yuk * 0.95, x + gen * (sag ? 0.26 : 0.40), y - yuk * 0.60);
    ctx.bezierCurveTo(x + gen * 0.58, y - yuk * 0.10, x + gen * 0.78, y + yuk * 0.40, x + gen, y + yuk * 0.95);
    ctx.closePath(); ctx.fill();
}
// çitin dibi boyunca savrulmuş kar (ya da toprak): tek parça, dalgalı; altı zemine karışır
function savrulma(ctx, x0, x1, y, yuk, D, tohum, u) {
    var r = ras(tohum + 140), n = 13, p = [], i;
    // uçlarda sıfıra iner, ortada iri dalgalar; rüzgâr soldan estiği için sağ yarı biraz daha yüksek
    for (i = 0; i <= n; i++) { var q = i / n, k = Math.min(1, Math.min(q, 1 - q) * 5.5); k = k * k * (3 - 2 * k); p.push([x0 + (x1 - x0) * q, y + yuk * 0.70 - yuk * k * (1.02 + 0.72 * r() + 0.15 * q)]); }
    var g = ctx.createLinearGradient(0, y - yuk * 1.05, 0, y + yuk * 0.72);
    g.addColorStop(0, rgb(D, 1.06)); g.addColorStop(0.45, rgb(D, 0.99)); g.addColorStop(0.66, rgb(D, 0.95, 0.92)); g.addColorStop(0.85, rgb(D, 0.94, 0.40)); g.addColorStop(1, rgb(D, 0.94, 0));
    ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(x0, y + yuk * 0.72); ctx.lineTo(p[0][0], p[0][1]);
    for (i = 1; i < n; i++) ctx.quadraticCurveTo(p[i][0], p[i][1], (p[i][0] + p[i + 1][0]) / 2, (p[i][1] + p[i + 1][1]) / 2);
    ctx.lineTo(p[n][0], p[n][1]); ctx.lineTo(x1, y + yuk * 0.72); ctx.closePath(); ctx.fill();
}
function tas(ctx, x, y, b, G, K, kar, u) {
    var g = ctx.createLinearGradient(0, y - b * 0.7, 0, y + b * 0.25);
    g.addColorStop(0, rgb(G, 1.25)); g.addColorStop(1, rgb(G, 0.60));
    ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(x - b, y + b * 0.22); ctx.bezierCurveTo(x - b * 1.05, y - b * 0.35, x - b * 0.55, y - b * 0.75, x - b * 0.05, y - b * 0.70);
    ctx.bezierCurveTo(x + b * 0.55, y - b * 0.72, x + b * 0.98, y - b * 0.25, x + b * 0.92, y + b * 0.22); ctx.closePath(); ctx.fill();
    if (kar > 0.45) karOrt(ctx, x - b * 0.72, x + b * 0.66, y - b * 0.52, b * 0.34, K, Math.round(b * 10) % 50, u);
}
// ot tutamı: kökten yelpaze gibi açılan ince yapraklar
function ot(ctx, x, y, gen, boy, C, tohum, u) {
    var r = ras(tohum + 200), n = 13;
    for (var i = 0; i < n; i++) {
        var q = (i + r()) / n * 2 - 1, xx = x + q * gen * 0.45, b = boy * (0.55 + 0.55 * r()) * (1 - 0.35 * Math.abs(q)), w = u * 0.0009, ux = xx + q * gen * 0.7 + gen * 0.15 * (r() - 0.5);
        ctx.fillStyle = rgb(C, 0.72 + 0.62 * r()); ctx.beginPath(); ctx.moveTo(xx - w, y);
        ctx.quadraticCurveTo(xx - w * 0.6, y - b * 0.6, ux, y - b); ctx.quadraticCurveTo(xx + w * 0.8, y - b * 0.5, xx + w, y); ctx.closePath(); ctx.fill();
    }
}
