#!/bin/sh
# Senkron Sözler: açık MPRIS oynatıcılarının durumunu okur (sadece okur, hiçbir şeyi değiştirmez).
# Her oynatıcı için: "@@ ad", sonra Identity, sonra PlaybackStatus / Metadata / Position (busctl JSON).
B="busctl --user --timeout=1"
for n in $($B --no-legend list 2>/dev/null | awk '$1 ~ /^org\.mpris\.MediaPlayer2\./ && $2 != "-" { print $1 }'); do
    echo "@@ $n"
    $B --json=short get-property "$n" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2 Identity 2>/dev/null || echo null
    $B --json=short get-property "$n" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player PlaybackStatus Metadata Position 2>/dev/null
done
echo "@@end"
