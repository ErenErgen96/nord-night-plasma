#!/usr/bin/env bash
# v21: güncelleme sayacı. Sistemde HİÇBİR ŞEYİ kurmaz ya da değiştirmez, sudo kullanmaz.
#   guncelleme.sh say        bekleyen güncellemeleri say (checkupdates + paru/yay -Qua)
#   guncelleme.sh onbellek   son sayımı yazdır (Plasma yeniden başlayınca hemen görünsün)
#   guncelleme.sh ac         Konsole'u açıp içinde "calistir"ı çalıştırır, pencere kapanınca döner
#   guncelleme.sh calistir   (Konsole içinde) güncellemeyi başlatır; şifreyi sen girersin
# checkupdates gerçek paket veritabanına dokunmaz, geçici bir kopya indirir.
# Çıktı satırları:
#   H|paru            AUR yardımcısı (paru, yay ya da boş)
#   R|ad|eski|yeni    resmi depo güncellemesi
#   A|ad|eski|yeni    AUR güncellemesi
#   RX|neden  AX|neden   sayılamadı
#   L|1               pacman şu an kilitli (başka bir kurulum çalışıyor)
#   T|epoch           sayımın zamanı
#   BUSY              başka bir sayım sürüyor
LC_ALL=C
export LC_ALL
have() { command -v "$1" >/dev/null 2>&1; }
mode="${1:-say}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SELF="$HERE/$(basename "${BASH_SOURCE[0]}")"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/synthwave-dock"
OUT="$CACHE/guncelleme.txt"

aur_helper() {
    if have paru; then echo paru; elif have yay; then echo yay; else echo ""; fi
}

# "ad eski -> yeni [ignored]" satırlarını "P|ad|eski|yeni" yap
to_lines() {
    local p="$1" name old arrow new extra
    while read -r name old arrow new extra; do
        [ -n "$name" ] && [ "$arrow" = "->" ] || continue
        [ "$extra" = "[ignored]" ] && continue
        echo "$p|$name|$old|$new"
    done
}

count() {
    local h r rc err a
    h="$(aur_helper)"
    echo "H|$h"
    [ -e /var/lib/pacman/db.lck ] && echo "L|1"
    if have checkupdates; then
        err="$(mktemp)"
        r="$(timeout 180 nice -n 19 checkupdates 2>"$err")"; rc=$?
        if [ $rc = 0 ] || [ $rc = 2 ]; then
            printf '%s\n' "$r" | to_lines R
        else
            m="$(grep -v '^\s*$' "$err" | tail -1)"
            [ $rc = 124 ] && m="zaman aşımı (ağ yavaş mı?)"
            echo "RX|${m:-checkupdates hata verdi (kod $rc)}"
        fi
        rm -f "$err"
    else
        echo "RX|checkupdates yok. Kurmak için bir kez: sudo pacman -S pacman-contrib"
    fi
    if [ -n "$h" ]; then
        err="$(mktemp)"
        a="$(timeout 90 nice -n 19 "$h" -Qua 2>"$err")"; rc=$?
        # paru/yay güncelleme yokken 1 döner; o durumda hata satırı da olmaz
        if [ -n "$a" ] || ! grep -qiE 'error|hata|fail' "$err"; then
            printf '%s\n' "$a" | to_lines A
        else
            m="$(grep -iE 'error|hata|fail' "$err" | tail -1 | sed 's/\x1b\[[0-9;]*m//g')"
            echo "AX|${m:-$h -Qua hata verdi}"
        fi
        rm -f "$err"
    fi
    echo "T|$(date +%s)"
}

case "$mode" in
say)
    mkdir -p "$CACHE"
    exec 9>"$CACHE/guncelleme.lock"
    if have flock && ! flock -n 9; then echo "BUSY"; exit 0; fi
    res="$(count)"
    printf '%s\n' "$res"
    printf '%s\n' "$res" > "$OUT.tmp" && mv -f "$OUT.tmp" "$OUT"
    ;;

onbellek)
    [ -f "$OUT" ] && cat "$OUT"
    ;;

ac)
    if have konsole; then
        konsole --separate -e bash "$SELF" calistir >/dev/null 2>&1
    elif have xdg-terminal-exec; then
        xdg-terminal-exec bash "$SELF" calistir >/dev/null 2>&1
    else
        echo "HATA|Konsole bulunamadı"
    fi
    ;;

calistir)
    # Nord renkleri
    c() { printf '\033[38;2;%sm' "$1"; }
    FROST="$(c '136;192;208')"; LILAC="$(c '180;142;173')"; GREEN="$(c '163;190;140')"
    YEL="$(c '235;203;139')"; RED="$(c '191;97;106')"; DIM="$(c '129;161;193')"; B=$'\033[1m'; N=$'\033[0m'
    printf '\033]30;Sistem güncellemesi\007'
    clear
    printf '\n  %s%s╭──────────────────────────────────────────╮%s\n' "$B" "$FROST" "$N"
    printf '  %s%s│%s   %s✦  SİSTEM GÜNCELLEMESİ%s                 %s%s│%s\n' "$B" "$FROST" "$N" "$LILAC$B" "$N" "$B" "$FROST" "$N"
    printf '  %s%s╰──────────────────────────────────────────╯%s\n\n' "$B" "$FROST" "$N"
    if [ -f "$OUT" ]; then
        nr="$(grep -c '^R|' "$OUT")"; na="$(grep -c '^A|' "$OUT")"
        printf '  Son sayım: %s%s resmi%s · %s%s AUR%s\n' "$FROST$B" "$nr" "$N" "$LILAC$B" "$na" "$N"
        imp="$(grep -E '^R\|(linux[a-z0-9-]*|nvidia[a-z0-9-]*|plasma-workspace|kwin|mesa|systemd|glibc|qt6-base)\|' "$OUT" | head -8)"
        if [ -n "$imp" ]; then
            printf '  %sÖne çıkanlar:%s\n' "$DIM" "$N"
            while IFS='|' read -r _ name old new; do
                printf '    %s•%s %-24s %s%s%s → %s%s%s\n' "$YEL" "$N" "$name" "$DIM" "$old" "$N" "$GREEN" "$new" "$N"
            done <<< "$imp"
        fi
        echo
    fi
    if [ -e /var/lib/pacman/db.lck ]; then
        printf '  %s%sDİKKAT:%s pacman kilitli (/var/lib/pacman/db.lck). Başka bir kurulum sürüyor olabilir.\n' "$B" "$RED" "$N"
        printf '  Hiçbiri çalışmıyorsa kilidi kaldırmak için: sudo rm /var/lib/pacman/db.lck\n\n'
    fi
    h="$(aur_helper)"
    if [ -n "$h" ]; then
        printf '  %sÇalışacak komut:%s %s -Syu   %s(resmi depolar + AUR)%s\n' "$DIM" "$N" "$h" "$DIM" "$N"
    else
        printf '  %sÇalışacak komut:%s sudo pacman -Syu\n' "$DIM" "$N"
    fi
    printf '  %sŞifreyi ve onayları sen girersin. Vazgeçmek için Ctrl+C.%s\n\n' "$DIM" "$N"
    if [ -n "$h" ]; then "$h" -Syu; else sudo pacman -Syu; fi
    rc=$?
    echo
    if [ $rc = 0 ]; then
        printf '  %s%s✔ Güncelleme bitti.%s\n' "$B" "$GREEN" "$N"
    else
        printf '  %s%s✘ Güncelleme yarıda kaldı (kod %s).%s Yukarıdaki mesaja bak.\n' "$B" "$RED" "$rc" "$N"
    fi
    if [ ! -d "/usr/lib/modules/$(uname -r)" ]; then
        printf '  %s%s↻ Çekirdek güncellendi:%s yeni çekirdek yeniden başlatınca devreye girer.\n' "$B" "$YEL" "$N"
    fi
    pn="$(find /etc -name '*.pacnew' 2>/dev/null | wc -l)"
    if [ "$pn" -gt 0 ]; then
        printf '  %s%s .pacnew dosyası var:%s ayar dosyalarının yeni hali. Bakmak için: sudo pacdiff\n' "$DIM" "$pn" "$N"
    fi
    echo
    read -rp "  Kapatmak için Enter'a bas. " _
    ;;

*)
    echo "kullanım: $0 say|onbellek|ac|calistir" >&2
    exit 2
    ;;
esac
exit 0
