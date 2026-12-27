#!/usr/bin/env bash
# Optional helpers: hud-stats (sign board numbers) and hud-audio (beat reactions).
# İsteğe bağlı yardımcılar: hud-stats (tabeladaki sayılar) ve hud-audio (müziğe tepki).
# Installs to ~/.local/bin and a user service for hud-audio. No sudo.
# Usage / Kullanım: ./install-extras.sh            (keeps existing files / var olanlara dokunmaz)
#                   ./install-extras.sh --force    (overwrites them / üstüne yazar)
#                   ./install-extras.sh --remove   (removes them / kaldırır)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
UNIT="$HOME/.config/systemd/user/hud-audio.service"
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) TRK=1 ;; *) TRK=0 ;; esac
m() { if [ "$TRK" = 1 ]; then echo "$1"; else echo "$2"; fi; }

if [ "${1:-}" = "--remove" ]; then
    systemctl --user disable --now hud-audio.service >/dev/null 2>&1 || true
    rm -f "$UNIT" "$BIN/hud-stats" "$BIN/hud-audio"
    systemctl --user daemon-reload
    m "hud-stats ve hud-audio kaldırıldı." "hud-stats and hud-audio removed."
    exit 0
fi

mkdir -p "$BIN" "$(dirname "$UNIT")"
for f in hud-stats hud-audio; do
    if [ -e "$BIN/$f" ] && [ "${1:-}" != "--force" ]; then
        m "$BIN/$f zaten var, dokunulmadı (üstüne yazmak için --force)." "$BIN/$f already exists, left as is (use --force to overwrite)."
    else
        install -m 755 "$HERE/$f" "$BIN/$f"
        m "Kuruldu: $BIN/$f" "Installed: $BIN/$f"
    fi
done

install -m 644 "$HERE/hud-audio.service" "$UNIT"
systemctl --user daemon-reload
systemctl --user enable --now hud-audio.service >/dev/null 2>&1 \
    && m "hud-audio servisi çalışıyor (127.0.0.1:8899)." "hud-audio service running (127.0.0.1:8899)." \
    || m "hud-audio başlatılamadı: systemctl --user status hud-audio" "hud-audio didn't start: systemctl --user status hud-audio"

command -v parec >/dev/null || m "Not: hud-audio için parec gerekli (Arch: libpulse, Debian/Ubuntu: pulseaudio-utils)." \
                                 "Note: hud-audio needs parec (Arch: libpulse, Debian/Ubuntu: pulseaudio-utils)."
python3 -c 'import numpy' 2>/dev/null || m "Not: numpy yoksa ekolayzer bantları boş kalır (Arch: python-numpy)." \
                                          "Note: without numpy the equalizer bands stay empty (Arch: python-numpy)."
command -v nvidia-smi >/dev/null || ls /sys/class/drm/card*/device/gpu_busy_percent >/dev/null 2>&1 \
    || m "Not: ekran kartı okunamadı; tabelada GPU satırı boş kalır." "Note: no supported GPU found; the GPU line on the sign board stays empty."
echo
m "Mullvad doğrulaması (isteğe bağlı): echo MULLVAD_CHECK=1 >> ~/.config/hud-stats.conf" \
  "Optional Mullvad check: echo MULLVAD_CHECK=1 >> ~/.config/hud-stats.conf"
