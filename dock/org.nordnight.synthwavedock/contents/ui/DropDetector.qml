import QtQuick

// Drop anını yakalar: hologramdaki konfetiyle aynı mantık.
// Son 3 saniyenin bas ortalamasına göre anlık bas birden fırlarsa "drop" sayılır,
// iki drop arasında en az cooldownSec saniye beklenir.
QtObject {
    id: det

    property real ratio: 1.8          // anlık bas, ortalamanın en az bu katı olmalı
    property real minBass: 0.45       // ve en az bu kadar güçlü (0..1)
    property int cooldownSec: 25
    property int windowMs: 3000
    property bool enabled: true

    signal drop(real strength)        // strength 0 (hafif) .. 1 (sert)

    property var _buf: []
    property double _last: 0

    function reset() {
        _buf = [];
    }

    function feed(bass) {
        var now = Date.now();
        var b = Number(bass) || 0;
        var buf = _buf;
        // okuma arası uzadıysa (müzik durdu, servis yavaşladı) eski örnekler geçersiz
        if (buf.length && now - buf[buf.length - 1].t > 1000)
            buf.length = 0;
        while (buf.length && now - buf[0].t > windowMs)
            buf.shift();
        var span = buf.length ? now - buf[0].t : 0;
        var sum = 0;
        for (var i = 0; i < buf.length; ++i)
            sum += buf[i].b;
        var avg = buf.length ? sum / buf.length : 0;
        buf.push({ t: now, b: b });
        if (!enabled || buf.length < 9 || span < windowMs * 0.6)
            return;
        if (now - _last < cooldownSec * 1000)
            return;
        if (b >= minBass && b >= avg * ratio) {
            _last = now;
            var jump = Math.min(1, Math.max(0, (b / Math.max(avg, 0.02) - ratio) / ratio));
            var power = Math.min(1, Math.max(0, (b - minBass) / Math.max(0.05, 1 - minBass)));
            drop(0.5 * jump + 0.5 * power);
        }
    }
}
