#!/usr/bin/env bash
# v18: dock'taki ekran görüntüsü düğmesi. Spectacle'ı arka plan kipinde çalıştırır:
# önizleme penceresi açılmaz, bildirim baloncuğu çıkmaz.
#   ekran.sh tam     tüm ekran
#   ekran.sh alan    alan seç (Esc: vazgeç)
#   ekran.sh klasor  görüntülerin kaydedildiği klasörü aç
# Çıktının son satırı: OK|dosya|pano  ·  IPTAL  ·  HATA|neden
# v23: dil. QML DOCK_DIL=en|tr verir; yoksa sistemin diline bakar.
case "${DOCK_DIL:-}" in en|tr) ;; *) case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) DOCK_DIL=tr ;; *) DOCK_DIL=en ;; esac ;; esac
t() { if [ "$DOCK_DIL" = en ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
have() { command -v "$1" >/dev/null 2>&1; }
mode="${1:-tam}"   # v19: kip en basta alinir (asagidaki set -- $1'i eziyordu)

# Kayıt klasörü: Spectacle'ın kendi ayarı, yoksa Resimler/Screenshots (Spectacle'ın varsayılanı)
dir=""
if have kreadconfig6; then
    for gk in "ImageSave imageSaveLocation" "General defaultSaveLocation"; do
        set -- $gk
        loc="$(kreadconfig6 --file spectaclerc --group "$1" --key "$2" 2>/dev/null)"
        if [ -n "$loc" ]; then
            loc="${loc#file://}"
            loc="$(printf '%b' "${loc//%/\\x}")"   # %20 gibi kodları çöz
            dir="${loc%/}"
            break
        fi
    done
fi
if [ -z "$dir" ]; then
    pics="$(xdg-user-dir PICTURES 2>/dev/null)"
    if [ -z "$pics" ] || [ "$pics" = "$HOME" ]; then pics="$HOME/Pictures"; fi
    dir="$pics/Screenshots"
fi

if [ "$mode" = "klasor" ]; then
    mkdir -p "$dir"
    setsid -f xdg-open "$dir" >/dev/null 2>&1 </dev/null
    echo "OK|$dir|"
    exit 0
fi
case "$mode" in
    tam)  flag=-f ;;
    alan) flag=-r ;;
    *)    echo "HATA|$(t "bilinmeyen kip: $mode" "unknown mode: $mode")"; exit 0 ;;
esac

have spectacle || { echo "HATA|$(t 'Spectacle kurulu değil (sudo pacman -S spectacle)' 'Spectacle is not installed (sudo pacman -S spectacle)')"; exit 0; }
mkdir -p "$dir" 2>/dev/null || { echo "HATA|$(t "klasör açılamadı: $dir" "couldn't create folder: $dir")"; exit 0; }

base="Screenshot_$(date +%Y%m%d_%H%M%S)"
f="$dir/$base.png"; i=1
while [ -e "$f" ]; do f="$dir/${base}_$i.png"; i=$((i + 1)); done

# dock'un ipucu balonu kaybolsun, görüntüye girmesin
sleep 0.35

# -b: pencere yok · -n: bildirim yok · -o: bu dosyaya kaydet
# v22: panoya kopyalamayi wl-copy yapar. Spectacle'a -c verilince Wayland'da panoyu
# tutmak icin arka planda acik kaliyordu; sonra Meta+Shift+S "No such object path
# /org/kde/spectacle" hatasi veriyordu. -c yalnizca wl-copy yoksa verilir.
clip=""
if ! { have wl-copy && [ -n "${WAYLAND_DISPLAY:-}" ]; }; then clip=-c; fi
timeout 180 spectacle -b -n $flag $clip -o "$f" >/dev/null 2>&1 </dev/null

if [ -s "$f" ]; then
    pano=spectacle
    # wl-copy kuruluysa panoya bir de o koysun: Spectacle kapanınca pano boşalırsa diye
    if have wl-copy && [ -n "${WAYLAND_DISPLAY:-}" ]; then
        setsid -f sh -c 'exec wl-copy --type image/png < "$1"' sh "$f" >/dev/null 2>&1 </dev/null
        pano=wl-copy
    fi
    echo "OK|$f|$pano"
elif [ "$mode" = "alan" ]; then
    echo "IPTAL"
else
    echo "HATA|$(t 'Spectacle görüntü kaydetmedi' "Spectacle didn't save a screenshot")"
fi
