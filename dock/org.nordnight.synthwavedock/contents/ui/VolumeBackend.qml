import QtQuick
import org.kde.plasma.private.volume

// plasma-pa üzerinden varsayılan çıkışın ses düzeyi. Yüklenemezse main.qml bunu yok sayar.
Item {
    id: vb

    SinkModel { id: sinkModel }
    SourceModel { id: sourceModel }

    readonly property var sink: {
        try {
            if (typeof PreferredDevice !== "undefined" && PreferredDevice.sink)
                return PreferredDevice.sink;
        } catch (e) {}
        return sinkModel.preferredSink || null;
    }
    readonly property real normal: {
        try { return PulseAudio.NormalVolume; } catch (e) { return 65536; }
    }
    readonly property bool ready: sink !== null && sink !== undefined
    readonly property real level: ready ? sink.volume / normal : 0
    readonly property bool muted: ready ? sink.muted : false
    readonly property string deviceName: ready ? (sink.description || "") : ""

    // mikrofon (varsayılan giriş): kontrol panelindeki "Mikrofon" kutusu
    readonly property var source: {
        try {
            if (typeof PreferredDevice !== "undefined" && PreferredDevice.source)
                return PreferredDevice.source;
        } catch (e) {}
        return sourceModel.defaultSource || null;
    }
    readonly property bool micReady: source !== null && source !== undefined
    readonly property bool micMuted: micReady ? source.muted : false
    readonly property string micName: micReady ? (source.description || "") : ""
    function toggleMic() {
        if (micReady)
            source.muted = !source.muted;
    }

    function toggleMute() {
        if (ready)
            sink.muted = !sink.muted;
    }
    function step(dir) {
        if (!ready)
            return;
        var pct = Math.round(level * 100) + dir * 5;
        pct = Math.max(0, Math.min(100, pct));
        sink.volume = Math.round(pct / 100 * normal);
        if (dir > 0 && sink.muted)
            sink.muted = false;
    }
}
