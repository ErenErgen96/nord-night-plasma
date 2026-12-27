import QtQuick

// Duvar saatine hizalı kare saati (performans v1).
// Bütün widget'lar aynı anlarda (saniyenin 1/30'luk dilimlerinde) ilerler; böylece Plasma
// ayrı ayrı gelen güncellemeleri tek karede çizer. 60 ya da 144 Hz yerine en fazla "fps" kadar kare.
// Kullanım: KareSaati { fps: 30; running: ...; onTick: dt => ... }   (dt saniye cinsinden)
Timer {
    id: ks

    property int fps: 30
    property double _last: 0
    signal tick(real dt)

    repeat: true
    interval: 33

    function _next() {
        var p = 1000 / Math.max(1, ks.fps);
        return Math.max(4, Math.round(p - (Date.now() % p)));
    }
    onRunningChanged: {
        if (running) {
            _last = Date.now();
            interval = _next();
        }
    }
    onTriggered: {
        var now = Date.now();
        var dt = Math.min(0.1, Math.max(0, (now - _last) / 1000));
        _last = now;
        interval = _next();
        tick(dt);
    }
}
