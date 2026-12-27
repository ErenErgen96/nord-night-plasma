#!/usr/bin/env bash
# Synthwave Dock: install / update. No sudo; installs under ~/.local/share/plasma/plasmoids.
# Synthwave Dock kurulum / güncelleme. sudo gerekmez.
# Usage / Kullanım: ./install.sh            install or update / kur ya da güncelle
#                   ./install.sh --restart  also restart Plasma after an update / güncelleyip Plasma'yı yeniden başlat
set -euo pipefail
ID=org.nordnight.synthwavedock
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) TRK=1 ;; *) TRK=0 ;; esac
m() { if [ "$TRK" = 1 ]; then echo "$1"; else echo "$2"; fi; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

command -v kpackagetool6 >/dev/null || { m "kpackagetool6 bulunamadı. Plasma 6 gerekli." "kpackagetool6 not found. Plasma 6 is required."; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cp -r "$HERE/$ID" "$TMP/"

# Dock'a ilk açılışta sabitlenecek uygulamalar: sadece sisteminde gerçekten olanlar.
dirs=("$HOME/.local/share/applications" /usr/share/applications
      "$HOME/.local/share/flatpak/exports/share/applications" /var/lib/flatpak/exports/share/applications)
find_desktop() {
    for name in "$@"; do
        for d in "${dirs[@]}"; do
            if [ -f "$d/$name.desktop" ]; then echo "applications:$name.desktop"; return; fi
        done
    done
}
launchers=()
# Dosya yöneticisi, varsayılan tarayıcın ve terminal. Sonra dock'tan istediğini ekleyip çıkarabilirsin.
# File manager, your default browser and a terminal. Pin or unpin anything later from the dock.
browser="$(xdg-settings get default-web-browser 2>/dev/null | sed 's/\.desktop$//' || true)"
for group in "org.kde.dolphin" \
             "$browser firefox org.mozilla.firefox chromium" \
             "org.kde.konsole"; do
    r="$(find_desktop $group)"
    [ -n "$r" ] && launchers+=("$r")
done
joined="$(IFS=,; echo "${launchers[*]}")"
sed -i "s|@LAUNCHERS@|$joined|" "$TMP/$ID/contents/config/main.xml"
m "Sabitlenecek uygulamalar: ${joined:-yok}" "Pinned apps: ${joined:-none}"
VER="$(sed -n 's/.*"Version": *"\([^"]*\)".*/\1/p' "$HERE/$ID/metadata.json" | head -1)"

if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -q "$ID"; then
    kpackagetool6 -t Plasma/Applet -u "$TMP/$ID"
    m "Synthwave Dock güncellendi (v${VER:-?})." "Synthwave Dock updated (v${VER:-?})."
    if [ "${1:-}" = "--restart" ]; then
        systemctl --user restart plasma-plasmashell
    else
        m "Değişikliklerin görünmesi için: systemctl --user restart plasma-plasmashell" "To see the changes: systemctl --user restart plasma-plasmashell"
    fi
else
    kpackagetool6 -t Plasma/Applet -i "$TMP/$ID"
    m "Synthwave Dock kuruldu (v${VER:-?})." "Synthwave Dock installed (v${VER:-?})."
    m "Panele sağ tık > Widget ekle > 'Synthwave Dock'. Panel düzeni için: ./setup-panel.sh" \
      "Right-click a panel > Add Widgets > 'Synthwave Dock'. For the floating island layout: ./setup-panel.sh"
fi

# İsteğe bağlı parçalar / optional parts
command -v spectacle >/dev/null || m "Not: Spectacle yok, ekran görüntüsü düğmesi çalışmaz." "Note: Spectacle not found; the screenshot button won't work."
command -v checkupdates >/dev/null || m "Not: güncellemeleri saymak için pacman-contrib (checkupdates) gerekli (Arch tabanlı sistemler)." "Note: counting updates needs pacman-contrib (checkupdates), Arch-based systems only."
command -v sqlite3 >/dev/null || m "Not: pano geçmişi için sqlite3 gerekli." "Note: clipboard history needs sqlite3."
command -v wl-copy >/dev/null || m "Not: panodan resim ve dosya geri kopyalamak için wl-clipboard gerekli." "Note: copying images and files back from the clipboard history needs wl-clipboard."
command -v jq >/dev/null || m "Not: jq varsa VPN ülke listesi daha hızlı okunur." "Note: with jq installed the VPN country list loads faster."
if command -v tailscale >/dev/null; then
    m "Tailscale bulundu: VPN yazısına tıkla bağlan, sağ tık ülke seç. Bir kez gerekli: sudo tailscale set --operator=\$USER" \
      "Tailscale found: click the VPN label to connect, right-click to pick a country. Needed once: sudo tailscale set --operator=\$USER"
fi
if command -v curl >/dev/null && curl -s -m 1 http://127.0.0.1:8899/audio >/dev/null; then
    m "Ses servisi çalışıyor: ekolayzer ve Kroko vuruşa göre dans edecek." "Audio service is running: the equalizer and Kroko follow the beat."
else
    m "Ses servisi yok: ekolayzer gizlenir, Kroko sabit tempoyla dans eder. İstersen: ../extras/install-extras.sh" \
      "No audio service: the equalizer hides and Kroko dances to a fixed tempo. Optional: ../extras/install-extras.sh"
fi
