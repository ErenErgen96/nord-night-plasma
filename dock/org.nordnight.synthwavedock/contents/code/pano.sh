#!/usr/bin/env bash
# v21: kontrol panelindeki pano geçmişi. Plasma'nın kendi pano geçmişini (Klipper) okur;
# hiçbir şeyi kendi başına saklamaz, kopyaladıklarını başka yere göndermez.
#   pano.sh liste [N]      son N kayıt (varsayılan 15)
#   pano.sh kopyala UUID   o kaydı tekrar panoya koy
#   pano.sh metin TEXT     (yedek yol) metni panoya koy
#   pano.sh temizle        geçmişi temizle (Plasma'nın kendi işlevi)
#   pano.sh menu           Plasma'nın pano menüsünü aç (Meta+V ile aynı)
# Çıktı satırları:
#   I|uuid|tür|yıldız|son_kullanım|resim_yolu|uzunluk|tek satır metin   (tür: text, url, image, other)
#   J|<json>   veritabanı okunamazsa D-Bus'tan gelen düz metin listesi
#   X|neden    hiçbiri olmadı
#   OK|...     kopyala / temizle sonucu, HATA|neden
# v23: dil. QML DOCK_DIL=en|tr verir; yoksa sistemin diline bakar.
case "${DOCK_DIL:-}" in en|tr) ;; *) case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) DOCK_DIL=tr ;; *) DOCK_DIL=en ;; esac ;; esac
t() { if [ "$DOCK_DIL" = en ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
# (dil yardımcısı LC_ALL=C.UTF-8 satırından önce: sistemin dili ona bakılarak bulunur)
LC_ALL=C.UTF-8
export LC_ALL
have() { command -v "$1" >/dev/null 2>&1; }

mode="${1:-liste}"
arg="${2:-}"
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/klipper"
DB="$DIR/history3.sqlite"
KL=(busctl --user call org.kde.klipper /klipper org.kde.klipper.klipper)

sql() { sqlite3 -readonly -batch -noheader -separator '|' "$DB" "$1" 2>/dev/null; }

case "$mode" in
liste)
    n="$arg"
    case "$n" in ''|*[!0-9]*) n=15 ;; esac
    [ "$n" -gt 50 ] && n=50
    if have sqlite3 && [ -r "$DB" ]; then
        out="$(sql "
SELECT m.uuid,
  CASE WHEN m.mimetypes LIKE '%text/uri-list%' THEN 'url'
       WHEN m.mimetypes LIKE '%text/%' AND length(coalesce(m.text,'')) > 0 THEN 'text'
       WHEN m.mimetypes LIKE '%image/%' OR m.mimetypes LIKE '%application/x-qt-image%' THEN 'image'
       ELSE 'other' END,
  coalesce(m.starred, 0),
  CAST(coalesce(m.last_used_time, m.added_time) AS INTEGER),
  coalesce((SELECT a.data_uuid FROM aux a WHERE a.uuid = m.uuid AND a.mimetype LIKE 'image/%'
            ORDER BY (a.mimetype = 'image/png') DESC, a.rowid ASC LIMIT 1), ''),
  length(coalesce(m.text, '')),
  replace(replace(replace(substr(coalesce(m.text, ''), 1, 240), char(10), ' '), char(13), ' '), char(9), ' ')
FROM main m
ORDER BY m.last_used_time DESC, m.added_time DESC
LIMIT $n;")"
        rc=$?
        if [ $rc = 0 ]; then
            echo "D|$DIR"
            # resim yolunu tam yap: data/<uuid>/<data_uuid>
            while IFS='|' read -r uuid kind star used img len rest; do
                [ -n "$uuid" ] || continue
                p=""
                [ -n "$img" ] && [ -f "$DIR/data/$uuid/$img" ] && p="$DIR/data/$uuid/$img"
                [ "$kind" = image ] && [ -z "$p" ] && kind=other
                echo "I|$uuid|$kind|$star|$used|$p|$len|$rest"
            done <<< "$out"
            exit 0
        fi
    fi
    # yedek: Plasma'nın D-Bus'u (yalnız metin)
    if have busctl; then
        j="$(busctl --user --json=short call org.kde.klipper /klipper org.kde.klipper.klipper getClipboardHistoryMenu 2>/dev/null)"
        if [ -n "$j" ]; then echo "J|$j"; exit 0; fi
    fi
    if ! have sqlite3; then
        echo "X|$(t "Pano geçmişi okunamadı: sqlite3 yok (sudo pacman -S sqlite) ve Plasma'nın pano servisi cevap vermedi." "Couldn't read clipboard history: sqlite3 is missing (sudo pacman -S sqlite) and Plasma's clipboard service didn't respond.")"
    else
        echo "X|$(t "Plasma'nın pano geçmişine ulaşılamadı. Panelde ya da sistem tepsisinde Pano öğesi açık mı?" "Couldn't reach Plasma's clipboard history. Is the Clipboard item enabled in the panel or system tray?")"
    fi
    ;;

kopyala)
    case "$arg" in ''|*[!A-Za-z0-9_-]*) echo "HATA|$(t 'geçersiz kayıt' 'invalid item')"; exit 0 ;; esac
    have sqlite3 && [ -r "$DB" ] || { echo "HATA|$(t 'pano veritabanı okunamadı' "couldn't read the clipboard database")"; exit 0; }
    mimes="$(sql "SELECT mimetypes FROM main WHERE uuid='$arg';")"
    [ -n "$mimes" ] || { echo "HATA|$(t 'kayıt artık geçmişte yok' 'item is no longer in history')"; exit 0; }
    file_of() {   # mime türünün veri dosyası
        local d
        d="$(sql "SELECT data_uuid FROM aux WHERE uuid='$arg' AND mimetype='$1' LIMIT 1;")"
        [ -n "$d" ] && [ -f "$DIR/data/$arg/$d" ] && echo "$DIR/data/$arg/$d"
    }
    want=""
    case ",$mimes," in
        *,text/uri-list,*) want=text/uri-list ;;
        *,image/png,*)     want=image/png ;;
        *,text/plain\;charset=utf-8,*|*,text/plain,*|*,UTF8_STRING,*) want=text ;;
        *image/*)          want="$(echo "$mimes" | tr ',' '\n' | grep '^image/' | head -1)" ;;
    esac
    if [ "$want" = text ] || [ -z "$want" ]; then
        f="$(file_of 'text/plain;charset=utf-8')"; [ -n "$f" ] || f="$(file_of text/plain)"
        if [ -n "$f" ]; then
            t="$(cat "$f"; printf x)"; t="${t%x}"
        else
            t="$(sql "SELECT text FROM main WHERE uuid='$arg';"; printf x)"; t="${t%x}"; t="${t%$'\n'}"
        fi
        [ -n "$t" ] || { echo "HATA|$(t 'bu kaydın metni yok' 'this item has no text')"; exit 0; }
        if "${KL[@]}" setClipboardContents s "$t" >/dev/null 2>&1; then echo "OK|text"; exit 0; fi
        if have wl-copy; then printf '%s' "$t" | wl-copy >/dev/null 2>&1; echo "OK|text"; exit 0; fi
        echo "HATA|$(t 'panoya yazılamadı' "couldn't write to the clipboard")"; exit 0
    fi
    f="$(file_of "$want")"
    [ -n "$f" ] || { echo "HATA|$(t 'kaydın verisi bulunamadı' "item's data not found")"; exit 0; }
    have wl-copy || { echo "HATA|$(t 'resim ve dosyalar için wl-clipboard gerekli: sudo pacman -S wl-clipboard' 'images and files need wl-clipboard: sudo pacman -S wl-clipboard')"; exit 0; }
    wl-copy --type "$want" < "$f" >/dev/null 2>&1
    echo "OK|$want"
    ;;

metin)
    [ -n "$arg" ] || { echo "HATA|$(t 'boş' 'empty')"; exit 0; }
    "${KL[@]}" setClipboardContents s "$arg" >/dev/null 2>&1 && echo "OK|text" || echo "HATA|$(t 'panoya yazılamadı' "couldn't write to the clipboard")"
    ;;

temizle)
    "${KL[@]}" clearClipboardHistory >/dev/null 2>&1 && echo "OK|temiz" || echo "HATA|$(t "Plasma'nın pano servisi cevap vermedi" "Plasma's clipboard service didn't respond")"
    ;;

menu)
    "${KL[@]}" showKlipperPopupMenu >/dev/null 2>&1 || echo "HATA|$(t "Plasma'nın pano servisi cevap vermedi" "Plasma's clipboard service didn't respond")"
    ;;

*)
    echo "kullanım: $0 liste|kopyala UUID|temizle|menu" >&2
    exit 2
    ;;
esac
exit 0
