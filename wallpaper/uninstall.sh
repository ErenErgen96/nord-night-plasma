#!/usr/bin/env bash
# Nord Gece.yi kaldırır ve önceki duvar kağıdına döner. / Removes Nord Night and goes back to the previous wallpaper.
# Önceki duvar kağıdı "install.sh --sec" ile not edildiyse ona, edilmediyse düz resim duvar kağıdına (org.kde.image) döner.
set -uo pipefail
ID=org.nordnight.wallpaper
NOT="$HOME/.local/share/nord-gece-duvar"
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) TRK=1 ;; *) TRK=0 ;; esac
m() { if [ "$TRK" = 1 ]; then echo "$1"; else echo "$2"; fi; }
QDBUS=$(command -v qdbus6 || command -v qdbus || true)
onceki=org.kde.image
[ -s "$NOT/onceki-duvar-kagidi" ] && onceki=$(cat "$NOT/onceki-duvar-kagidi")
if [ -n "$QDBUS" ]; then
    "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
        "var d = desktops(); for (var i = 0; i < d.length; i++) { if (d[i].wallpaperPlugin == '$ID') d[i].wallpaperPlugin = '$onceki'; }" >/dev/null \
        && m "Duvar kağıdı geri alındı: $onceki" "Wallpaper restored: $onceki"
else
    m "qdbus6 yok: masaüstüne sağ tık > Masaüstü ve Duvar Kağıdı Ayarları'ndan eski duvar kağıdını seç." "qdbus6 not found: right-click the desktop > Desktop and Wallpaper and pick your old wallpaper."
fi
if kpackagetool6 -t Plasma/Wallpaper -r "$ID" 2>/dev/null; then m "Nord Gece kaldırıldı." "Nord Night removed."; else m "Nord Gece zaten kurulu değil." "Nord Night isn't installed."; fi
rm -rf "$NOT"
if [ -f "$HOME/.config/systemd/user/nord-gece-bosta.service" ]; then
    systemctl --user disable --now nord-gece-bosta.service >/dev/null 2>&1 || true
    rm -f "$HOME/.config/systemd/user/nord-gece-bosta.service"
    systemctl --user daemon-reload
    rm -rf "$HOME/.cache/nord-gece"
    m "Boşta kalma servisi kaldırıldı." "Idle service removed."
fi
