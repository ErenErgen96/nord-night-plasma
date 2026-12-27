#!/bin/sh
# Kroko menüsü için uygulama listesi: XDG .desktop dosyalarını okur.
# Çıktı: her satırda sekmeyle ayrılmış: kimlik, ad, simge, kategoriler, açıklama, anahtar kelimeler, yol
# Yalnızca okur, hiçbir şeyi değiştirmez.
LOC="${LC_ALL:-${LC_MESSAGES:-${LANG:-C}}}"
LOC="${LOC%%.*}"; LOC="${LOC%%@*}"
SHORT="${LOC%%_*}"
# v23: dock'ta dil seçildiyse (DOCK_DIL=en|tr) adları o dilde ver. Sistemin dili zaten
# uyuyorsa (ya da başka bir dilse ve en seçildiyse) dokunma; Almanca sistem Almanca kalır.
case "${DOCK_DIL:-}" in
    tr) [ "$SHORT" = tr ] || { LOC=tr_TR; SHORT=tr; } ;;
    en) [ "$SHORT" = tr ] && { LOC=en_US; SHORT=en; } ;;
esac

dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
dirs="$dirs:$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share"

list=""
IFS=:
for d in $dirs; do
    [ -n "$d" ] && [ -d "$d/applications" ] || continue
    base="$d/applications/"
    find -L "$base" -name '*.desktop' -type f 2>/dev/null | while IFS= read -r f; do
        rel="${f#"$base"}"
        printf '%s\t%s\n' "$(printf '%s' "$rel" | tr '/' '-')" "$f"
    done
done | awk -F '\t' '!seen[$1]++ { print $2 "\t" $1 }' | while IFS= read -r line; do
    printf '%s\n' "$line"
done > "${TMPDIR:-/tmp}/kroko-apps.$$"
unset IFS

# İkinci geçiş: dosya listesinden her birinin [Desktop Entry] bölümünü oku.
cut -f1 "${TMPDIR:-/tmp}/kroko-apps.$$" | tr '\n' '\0' | xargs -0 -r awk -v loc="$LOC" -v short="$SHORT" -v idfile="${TMPDIR:-/tmp}/kroko-apps.$$" '
BEGIN {
    FS = "\n"
    while ((getline l < idfile) > 0) { split(l, p, "\t"); idof[p[1]] = p[2] }
}
function clean(s) { gsub(/\t/, " ", s); sub(/\r$/, "", s); return s }
function flush() {
    if (file == "") return
    ok = (type == "Application" && nodisplay != "true" && hidden != "true" && name != "")
    if (ok && onlyshow != "" && onlyshow !~ /(^|;)KDE(;|$)/) ok = 0
    if (ok && notshow ~ /(^|;)KDE(;|$)/) ok = 0
    if (ok) {
        n = nameL != "" ? nameL : (nameS != "" ? nameS : name)
        g = genL != "" ? genL : (genS != "" ? genS : gen)
        k = keyL != "" ? keyL : (keyS != "" ? keyS : key)
        print idof[file] "\t" clean(n) "\t" clean(icon) "\t" clean(cats) "\t" clean(g) "\t" clean(k) "\t" file
    }
}
FNR == 1 {
    flush()
    file = FILENAME; insec = 0
    type = name = nameL = nameS = gen = genL = genS = key = keyL = keyS = icon = cats = nodisplay = hidden = onlyshow = notshow = ""
}
/^\[/ { insec = ($0 ~ /^\[Desktop Entry\]/); next }
!insec { next }
{
    line = $0; sub(/\r$/, "", line)
    eq = index(line, "="); if (eq == 0) next
    k0 = substr(line, 1, eq - 1); v = substr(line, eq + 1)
    gsub(/[ \t]+$/, "", k0); sub(/^[ \t]+/, "", v)
    if (k0 == "Type") type = v
    else if (k0 == "Name") name = v
    else if (k0 == "Name[" loc "]") nameL = v
    else if (k0 == "Name[" short "]") nameS = v
    else if (k0 == "GenericName") gen = v
    else if (k0 == "GenericName[" loc "]") genL = v
    else if (k0 == "GenericName[" short "]") genS = v
    else if (k0 == "Keywords") key = v
    else if (k0 == "Keywords[" loc "]") keyL = v
    else if (k0 == "Keywords[" short "]") keyS = v
    else if (k0 == "Icon") icon = v
    else if (k0 == "Categories") cats = v
    else if (k0 == "NoDisplay") nodisplay = v
    else if (k0 == "Hidden") hidden = v
    else if (k0 == "OnlyShowIn") onlyshow = v
    else if (k0 == "NotShowIn") notshow = v
}
END { flush() }'
rm -f "${TMPDIR:-/tmp}/kroko-apps.$$"
