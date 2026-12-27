#!/usr/bin/env bash
# Synthwave Dock: Tailscale üzerinden Mullvad exit node yardımcısı.
# sudo istemez: bir kez "sudo tailscale set --operator=$USER" yapılmış olmalı.
#   durum                    küçük durum (tailscale status --json --peers=false)
#   liste                    exit node seçenekleri (JSON; jq varsa yalnız gerekli alanlar)
#   baglan HEDEF YEDEK LAN   HEDEF: sunucu adı ya da "auto". YEDEK: öneri yoksa gidilecek sunucu.
#                            LAN: true/false (yerel ağa doğrudan erişim). Tailscale durmuşsa önce açar.
#   kes                      exit node'u kapat (Tailscale açık kalır)
#   dogrula                  trafik gerçekten Mullvad'dan mı çıkıyor? (am.i.mullvad.net/json, tek istek)
#                            çıktı: JSON gövdesi ya da TX|net|açıklama
# Hata satırları "TX|neden|açıklama" biçimindedir, QML tarafı okur.

# v23: dil. QML DOCK_DIL=en|tr verir; yoksa sistemin diline bakar.
# (LC_ALL=C aşağıda tailscale çıktısı için kuruluyor; dil ondan önce okunur.)
case "${DOCK_DIL:-}" in en|tr) ;; *) case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) DOCK_DIL=tr ;; *) DOCK_DIL=en ;; esac ;; esac
t() { if [ "$DOCK_DIL" = en ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }

LC_ALL=C
export LC_ALL

have() { command -v "$1" >/dev/null 2>&1; }
first_line() { printf '%s' "$1" | tr '\r' '\n' | sed -n '/./{p;q}' | cut -c1-160; }

if ! have tailscale; then
    echo "TX|yok|$(t 'tailscale kurulu değil' 'tailscale is not installed')"
    exit 0
fi

status_small() { tailscale status --json --peers=false 2>/dev/null; }
backend_of() { printf '%s' "$1" | sed -n 's/.*"BackendState": *"\([A-Za-z]*\)".*/\1/p' | head -1; }
daemon_error() {
    local e
    e="$(tailscale status 2>&1 >/dev/null)"
    [ -z "$e" ] && e="$(tailscale status 2>&1)"
    echo "TX|daemon|$(first_line "$e")"
}
valid_name() { case "$1" in ''|*[!A-Za-z0-9._:-]*) return 1;; esac; return 0; }

case "${1:-}" in
durum)
    out="$(status_small)"
    if [ -z "$(backend_of "$out")" ]; then daemon_error; exit 0; fi
    printf '%s\n' "$out"
    ;;

liste)
    out=""
    if have jq; then
        out="$(tailscale status --json 2>/dev/null | jq -c '{
            BackendState, MagicDNSSuffix, ExitNodeStatus,
            Peer: ((.Peer // {}) | map_values(select(.ExitNodeOption == true)
                  | {ID, DNSName, HostName, TailscaleIPs, Online, Active, ExitNode, Location}))
        }' 2>/dev/null)"
    fi
    # jq yoksa ya da hata verirse tam çıktı (QML yine ayıklar)
    [ -z "$(backend_of "$out")" ] && out="$(tailscale status --json 2>/dev/null)"
    if [ -z "$(backend_of "$out")" ]; then daemon_error; exit 0; fi
    printf '%s\n' "$out"
    ;;

baglan)
    target="${2:-auto}"; fallback="${3:-}"; lan="${4:-true}"
    case "$lan" in true|false) ;; *) lan=true;; esac

    st="$(backend_of "$(status_small)")"
    if [ "$st" = Stopped ]; then
        # "tailscale down" ile kapatılmış: bayraksız "tailscale up" ayarlara dokunmadan açar
        timeout 30 tailscale up >/dev/null 2>&1
    fi
    for i in 1 2 3 4 5 6 7 8 9 10; do
        st="$(backend_of "$(status_small)")"
        case "$st" in Starting|NoState|Stopped) sleep 1;; *) break;; esac
    done
    case "$st" in
    Running) ;;
    NeedsLogin|NeedsMachineAuth) echo "TX|giris|$(t "Tailscale'e giriş gerekiyor" 'Tailscale needs a login')"; exit 3;;
    '') daemon_error; exit 3;;
    *) echo "TX|durum|$(t 'Tailscale hazır değil' 'Tailscale is not ready') ($st)"; exit 3;;
    esac

    name="$target"
    if [ "$target" = auto ]; then
        name="$(tailscale exit-node suggest 2>/dev/null | sed -n 's/^Suggested exit node: *//p' | head -1)"
        name="${name%.}"
        [ -z "$name" ] && name="$fallback"
    fi
    name="${name%.}"
    if ! valid_name "$name"; then echo "TX|ad|$(t 'Geçersiz sunucu adı' 'Invalid server name')"; exit 2; fi

    # Tailscale yeni açıldıysa sunucu listesi birkaç saniye gecikebilir: birkaç kez dene
    err=""
    for i in 1 2 3 4 5; do
        if err="$(tailscale set --exit-node="$name" --exit-node-allow-lan-access="$lan" 2>&1)"; then
            echo "OK|$name"
            exit 0
        fi
        sleep 1
    done
    echo "TX|set|$(first_line "$err")"
    exit 4
    ;;

dogrula)
    # Yalnızca bağlanınca / sunucu değişince çağrılır, sürekli yoklama yok.
    if have curl; then
        body="$(curl -s -m 6 https://am.i.mullvad.net/json 2>/dev/null)"
    elif have wget; then
        body="$(wget -q -T 6 -O - https://am.i.mullvad.net/json 2>/dev/null)"
    else
        echo "TX|net|$(t 'curl yok' 'curl not found')"; exit 0
    fi
    case "$body" in
        *mullvad_exit_ip*) printf '%s\n' "$body" | tr -d '\r\n'; echo ;;
        *) echo "TX|net|am.i.mullvad.net $(t 'yanıt vermedi' 'did not respond')" ;;
    esac
    exit 0
    ;;

kes)
    if err="$(tailscale set --exit-node= 2>&1)"; then
        echo "OK|"
    else
        echo "TX|set|$(first_line "$err")"
        exit 4
    fi
    ;;

*)
    echo "kullanım: $0 durum|liste|baglan HEDEF YEDEK LAN|kes|dogrula" >&2
    exit 2
    ;;
esac
exit 0
