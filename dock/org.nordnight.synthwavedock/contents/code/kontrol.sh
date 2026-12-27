#!/usr/bin/env bash
# Synthwave Dock kontrol paneli yardımcısı. Panel açıkken çağrılır; kapalıyken hiç çalışmaz.
# Çıktı satırları "ANAHTAR|değer|..." biçimindedir, QML tarafı ayrıştırır.
#   durum                      internet, güç profili, gece ışığı, VPN listesi
#   parlaklik                  monitör parlaklığı (Plasma'nın D-Bus servisi, yoksa ddcutil)
#   parlaklik-ayarla kde AD D  | parlaklik-ayarla ddc NO D
#   gece                       gece ışığını aç / kapat
#   profil AD                  güç profilini değiştir
#   vpn up|down AD             VPN bağlantısını aç / kapat
# v23: dil. QML DOCK_DIL=en|tr verir; yoksa sistemin diline bakar.
# (LC_ALL=C satırından önce olmalı, yoksa sistemin dili hep "C" görünür.)
case "${DOCK_DIL:-}" in en|tr) ;; *) case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) DOCK_DIL=tr ;; *) DOCK_DIL=en ;; esac ;; esac
t() { if [ "$DOCK_DIL" = en ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
LC_ALL=C
export LC_ALL

have() { command -v "$1" >/dev/null 2>&1; }

# busctl get-property çıktısından değeri al: 'b true' -> true, 's "Ad"' -> Ad, 'i 50' -> 50
prop() {
    busctl --user get-property "$1" "$2" "$3" "$4" 2>/dev/null | sed -e 's/^[a-z]* //' -e 's/^"//' -e 's/"$//'
}
NL_SVC=org.kde.KWin
NL_PATH=/org/kde/KWin/NightLight
NL_IF=org.kde.KWin.NightLight
nl() { prop $NL_SVC $NL_PATH $NL_IF "$1"; }
nlcall() { busctl --user call $NL_SVC $NL_PATH $NL_IF "$@" >/dev/null 2>&1; }
nl_toggle_shortcut() {
    dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/kwin \
        org.kde.kglobalaccel.Component.invokeShortcut string:'Toggle Night Color' >/dev/null 2>&1
}
night_line() {
    if ! have busctl; then echo "N|yok"; return; fi
    local av en ru inh temp
    av="$(nl available)"
    if [ -z "$av" ]; then echo "N|yok"; return; fi
    en="$(nl enabled)"; ru="$(nl running)"; inh="$(nl inhibited)"; temp="$(nl currentTemperature)"
    echo "N|$av|$en|$ru|$inh|$temp"
}

cmd="${1:-}"
case "$cmd" in
durum)
    if have nmcli; then
        echo "C|$(nmcli -t networking connectivity 2>/dev/null)"
        nmcli -t -f NAME,TYPE,ACTIVE connection show 2>/dev/null | grep -E ':(vpn|wireguard):(yes|no)$' | sed 's/^/V|/'
        nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | grep -E ':(802-11-wireless|802-3-ethernet)$' | sed 's/^/A|/'
    else
        echo "C|nmcli-yok"
    fi
    if have powerprofilesctl; then
        cur="$(powerprofilesctl get 2>/dev/null)"
        list="$(powerprofilesctl list 2>/dev/null | sed -n 's/^[ *]*\([a-z-]*\):$/\1/p' | tr '\n' ',')"
        echo "P|${cur}|${list}"
    else
        echo "P|yok|"
    fi
    night_line
    ;;

parlaklik)
    found=0
    if have busctl; then
        names="$(busctl --user get-property org.kde.ScreenBrightness /org/kde/ScreenBrightness org.kde.ScreenBrightness DisplaysDBusNames 2>/dev/null)"
        # 'as 2 "display0" "display1"'
        for n in $(echo "$names" | grep -o '"[^"]*"' | tr -d '"'); do
            p=/org/kde/ScreenBrightness/$n
            i=org.kde.ScreenBrightness.Display
            label="$(prop org.kde.ScreenBrightness "$p" $i Label)"
            cur="$(prop org.kde.ScreenBrightness "$p" $i Brightness)"
            max="$(prop org.kde.ScreenBrightness "$p" $i MaxBrightness)"
            if [ -n "$max" ] && [ "$max" -gt 0 ] 2>/dev/null; then
                echo "B|kde|$n|${label:-$(t Ekran Display)}|${cur:-0}|$max"
                found=1
            fi
        done
    fi
    if [ $found = 0 ] && have ddcutil; then
        det="$(timeout 12 ddcutil detect --brief 2>/dev/null)"
        no=0
        while IFS= read -r line; do
            case "$line" in
            Display\ *)
                no="${line#Display }"; no="${no%% *}"
                ;;
            *Monitor:*)
                if [ "$no" != 0 ]; then
                    label="$(echo "$line" | sed 's/.*Monitor: *//' | cut -d: -f2)"
                    v="$(timeout 6 ddcutil --display "$no" --brief getvcp 10 2>/dev/null)"
                    # 'VCP 10 C 50 100'
                    set -- $v
                    if [ "${3:-}" = C ] && [ -n "${5:-}" ]; then
                        echo "B|ddc|$no|${label:-$(t Monitör Monitor)}|$4|$5"
                        found=1
                    fi
                    no=0
                fi
                ;;
            esac
        done <<< "$det"
    fi
    if [ $found = 0 ]; then
        if ! have ddcutil; then
            echo "BX|$(t 'Plasma bu ekranın parlaklığını göremiyor ve ddcutil kurulu değil. Harici monitör için: sudo pacman -S ddcutil, sonra oturumu kapatıp aç.' "Plasma can't see this display's brightness and ddcutil isn't installed. For an external monitor: sudo pacman -S ddcutil, then log out and back in.")"
        elif ! ls /dev/i2c-* >/dev/null 2>&1; then
            echo "BX|$(t 'Monitörle konuşmak için i2c-dev modülü gerekiyor. Bir kez: sudo modprobe i2c-dev ; kalıcı olsun diye: echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf' 'Talking to the monitor needs the i2c-dev module. Once: sudo modprobe i2c-dev ; to make it permanent: echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf')"
        elif ! [ -r "$(ls /dev/i2c-* | head -1)" ] || ! [ -w "$(ls /dev/i2c-* | head -1)" ]; then
            echo "BX|$(t 'i2c aygıtlarına erişim izni yok. ddcutil paketinin kuralı yüklenmemiş olabilir; bir kez oturumu kapatıp aç ya da kullanıcını i2c grubuna ekle.' "No permission to access i2c devices. The ddcutil package's rule may not be loaded yet; log out and back in once, or add your user to the i2c group.")"
        else
            echo "BX|$(t "Monitör DDC/CI'a cevap vermedi. Monitörün kendi menüsünde DDC/CI seçeneği açık mı, bir bak." "The monitor didn't answer DDC/CI. Check that DDC/CI is turned on in the monitor's own menu.")"
        fi
    fi
    ;;

parlaklik-ayarla)
    kind="$2"; id="$3"; val="$4"
    case "$val" in ''|*[!0-9]*) exit 2;; esac
    if [ "$kind" = kde ]; then
        case "$id" in ''|*[!A-Za-z0-9_]*) exit 2;; esac
        busctl --user call org.kde.ScreenBrightness /org/kde/ScreenBrightness/"$id" \
            org.kde.ScreenBrightness.Display SetBrightness iu "$val" 1
    elif [ "$kind" = ddc ]; then
        case "$id" in ''|*[!0-9]*) exit 2;; esac
        timeout 8 ddcutil --display "$id" --noverify setvcp 10 "$val"
    fi
    ;;

gece)
    ru="$(nl running)"; inh="$(nl inhibited)"; en="$(nl enabled)"
    if [ -z "$ru" ]; then echo "NX|$(t 'Gece ışığına ulaşılamadı.' "Couldn't reach Night Light.")"; night_line; exit 0; fi
    if [ "$ru" = true ]; then
        # Plasma 6.9+: elle kapat; eskisinde KWin'in "Gece ışığını duraklat" kısayolu
        nlcall deactivateManual b true || nl_toggle_shortcut
    else
        if [ "$inh" = true ]; then
            nl_toggle_shortcut; sleep 0.4
        fi
        if [ "$(nl running)" != true ]; then
            nlcall deactivateManual b false
            sleep 0.3
            if [ "$(nl running)" != true ] && ! nlcall activateManual b true; then
                if [ "$en" != true ]; then
                    echo "NX|$(t 'Gece ışığı sistem ayarlarında kapalı. Sağ tıkla ayarları açıp bir kez etkinleştir.' 'Night Light is off in System Settings. Right-click to open settings and enable it once.')"
                else
                    echo "NX|$(t 'Gece ışığı şu an programına göre kapalı (gündüz). Sağ tıkla saatlerini değiştirebilirsin.' "Night Light is off right now by its schedule (daytime). Right-click to change its times.")"
                fi
            fi
        fi
    fi
    sleep 0.4
    night_line
    ;;

profil)
    case "$2" in power-saver|balanced|performance) powerprofilesctl set "$2";; *) exit 2;; esac
    echo "P|$(powerprofilesctl get 2>/dev/null)|"
    ;;

vpn)
    case "$2" in up|down) nmcli connection "$2" id "$3";; *) exit 2;; esac
    ;;

*)
    echo "kullanım: $0 durum|parlaklik|parlaklik-ayarla|gece|profil|vpn" >&2
    exit 2
    ;;
esac
exit 0
