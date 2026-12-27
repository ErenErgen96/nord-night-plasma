#!/usr/bin/env bash
# Nord Night (Nord Gece) wallpaper: install / update (writes over an older version, your settings stay). No sudo; installs under ~/.local/share/plasma/wallpapers.
# Nord Gece duvar kağıdı: kurulum / güncelleme (eski sürüm kuruluysa üstüne yazar, ayarların kalır). sudo gerekmez.
# Usage / Kullanım:
#   ./install.sh          install only (then pick it in the settings) / yalnızca kurar (sonra ayarlardan seçersin)
#   ./install.sh --sec    install and set it as the wallpaper right away (remembers the old one for uninstall.sh)
#                     kurar ve hemen duvar kağıdı yapar (eski duvar kağıdını uninstall.sh için not eder)
set -euo pipefail
ID=org.nordnight.wallpaper
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NOT="$HOME/.local/share/nord-gece-duvar"
# Türkçe sistemde Türkçe, değilse İngilizce
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) TRK=1 ;; *) TRK=0 ;; esac
m() { if [ "$TRK" = 1 ]; then echo "$1"; else echo "$2"; fi; }

command -v kpackagetool6 >/dev/null || { m "kpackagetool6 bulunamadı. Plasma 6 gerekli." "kpackagetool6 not found. Plasma 6 is required."; exit 1; }
QDBUS=$(command -v qdbus6 || command -v qdbus || true)
YENIDEN=0

if kpackagetool6 -t Plasma/Wallpaper -l 2>/dev/null | grep -qx "$ID"; then
    kpackagetool6 -t Plasma/Wallpaper -u "$HERE/$ID"
    m "Nord Gece kuruldu (eskisinin üstüne), masaüstü yeniden başlatılıyor (birkaç saniye kararabilir)..." \
      "Nord Night installed (over the old one), restarting the desktop (it may go dark for a few seconds)..."
    rm -rf "$HOME/.cache/plasmashell/qmlcache" 2>/dev/null || true
    systemctl --user restart plasma-plasmashell 2>/dev/null \
        || { kquitapp6 plasmashell >/dev/null 2>&1; (kstart plasmashell >/dev/null 2>&1 &); }
    YENIDEN=1
    m "Tamam. Zaten Nord Gece seçiliyse yeni sürüm hemen görünür." "Done. If Nord Night is already your wallpaper, the new version shows right away."
else
    kpackagetool6 -t Plasma/Wallpaper -i "$HERE/$ID"
    m "Nord Gece kuruldu." "Nord Night installed."
fi

# İsteğe bağlı parçalar: yoksa o kısımlar sessizce kapalı kalır / optional parts: those features just stay off without them
[ -x "$HOME/.local/bin/hud-stats" ] || m "Not: ~/.local/bin/hud-stats yok; tabelada sayı görünmez. İstersen: ../extras/install-extras.sh" \
                                        "Note: ~/.local/bin/hud-stats not found; the sign board shows no numbers. Optional: ../extras/install-extras.sh"
command -v busctl >/dev/null || m "Not: busctl yok; şarkı sözleri için çalan şarkı okunamaz." "Note: busctl not found; the playing song can't be read for lyrics."
[ -f "$HOME/.cache/synthwave-dock/konum.json" ] || m "Not: Synthwave Dock'un yer dosyası yok; sincap ve kuşlar dock'a konmaz (sahnenin geri kalanı aynı)." \
                                                    "Note: no Synthwave Dock position file; the squirrel and birds won't land on a dock (the rest of the scene is the same)."

# v7: boşta kalma süresi. Wayland'de Plasma bunu doğrudan vermiyor; swayidle varsa küçük bir kullanıcı servisi kurulur:
# 10 dakika dokunulmayınca ~/.cache/nord-gece/bosta dosyasına 10, bir saatte 60, dokununca 0 yazar. Kaldırmak: uninstall.sh
# Idle time: if swayidle exists, a small user service writes 10 / 60 / 0 to ~/.cache/nord-gece/bosta. Removed by uninstall.sh.
SERVIS="$HOME/.config/systemd/user/nord-gece-bosta.service"
if command -v swayidle >/dev/null; then
    mkdir -p "$(dirname "$SERVIS")" "$HOME/.cache/nord-gece"
    cat > "$SERVIS" <<'UNIT'
[Unit]
Description=Nord Night wallpaper: writes idle time (sleeping cat and squirrel, lullaby mode)
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStartPre=/bin/sh -c 'mkdir -p "%h/.cache/nord-gece" && echo 0 > "%h/.cache/nord-gece/bosta"'
ExecStart=/usr/bin/swayidle -w timeout 600 'echo 10 > "%h/.cache/nord-gece/bosta"' resume 'echo 0 > "%h/.cache/nord-gece/bosta"' timeout 3600 'echo 60 > "%h/.cache/nord-gece/bosta"' resume 'echo 0 > "%h/.cache/nord-gece/bosta"'
Restart=on-failure
RestartSec=20

[Install]
WantedBy=graphical-session.target
UNIT
    systemctl --user daemon-reload
    if systemctl --user enable --now nord-gece-bosta.service >/dev/null 2>&1; then
        m "Boşta kalma servisi çalışıyor (swayidle)." "Idle service running (swayidle)."
    else
        m "Not: boşta kalma servisi başlatılamadı: systemctl --user status nord-gece-bosta" "Note: the idle service didn't start: systemctl --user status nord-gece-bosta"
    fi
    systemctl --user restart nord-gece-bosta.service >/dev/null 2>&1 || true
else
    m "Not: swayidle yok. Kedinin ve sincabın sen yokken uyuması ve ninni modu için swayidle'ı kurup bu install.sh'yi yeniden çalıştır." \
      "Note: swayidle not found. For the cat and squirrel to sleep while you're away, and for lullaby mode, install swayidle and run install.sh again."
    m "      (Arch/CachyOS: sudo pacman -S swayidle. Yoksa duvar kağıdı yalnızca masaüstünde fare kıpırdamasına bakar.)" \
      "      (Arch: sudo pacman -S swayidle. Without it the wallpaper only watches mouse movement on the desktop.)"
fi

if [ "${1:-}" = "--sec" ]; then
    [ -n "$QDBUS" ] || { m "qdbus6 bulunamadı; ayarlardan elle seç." "qdbus6 not found; pick it in the settings yourself."; exit 0; }
    [ "$YENIDEN" = 1 ] && sleep 6
    mkdir -p "$NOT"
    onceki=$("$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
        "print(desktops()[0].wallpaperPlugin)" 2>/dev/null | tr -d '[:space:]' || true)
    if [ -n "$onceki" ] && [ "$onceki" != "$ID" ]; then
        echo "$onceki" > "$NOT/onceki-duvar-kagidi"
        m "Eski duvar kağıdı not edildi: $onceki" "Old wallpaper remembered: $onceki"
    fi
    "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
        "var d = desktops(); for (var i = 0; i < d.length; i++) { d[i].wallpaperPlugin = '$ID'; }" >/dev/null
    m "Nord Gece duvar kağıdı yapıldı." "Nord Night is now your wallpaper."
else
    m "Seçmek için: masaüstüne sağ tık > Masaüstü ve Duvar Kağıdı Ayarları > Duvar kağıdı türü: Nord Gece > Uygula" \
      "To pick it: right-click the desktop > Desktop and Wallpaper > Wallpaper type: Nord Night > Apply"
    m "(Listede yoksa: systemctl --user restart plasma-plasmashell, sonra tekrar bak.)" "(Not in the list? systemctl --user restart plasma-plasmashell, then look again.)"
fi
m "Konum: ayarlardaki Konum kutusuna şehrini yaz ve Bul'a bas (boşsa saat dilimindeki şehir kullanılır)." \
  "Location: type your city in the Location box in the settings and press Find (empty = the city of your time zone)."
