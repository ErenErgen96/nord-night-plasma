.pragma library

// Kicker modelindeki satırları düz bir diziye kopyalar. Uygulamanın kimliği (ör. firefox.desktop)
// hangi rolde duruyor, sürümden sürüme değişebildiği için ilk satırlarda arayıp buluyoruz.
function findIdRole(model) {
    var n = Math.min(model.count !== undefined ? model.count : model.rowCount(), 6);
    for (var role = 2; role < 300; ++role) {
        for (var i = 0; i < n; ++i) {
            var v = model.data(model.index(i, 0), role);
            if (typeof v === "string" && /\.desktop$/.test(v))
                return role;
        }
    }
    return -1;
}

function baseId(s) {
    s = String(s || "");
    s = s.replace(/^applications:/, "");
    var slash = s.lastIndexOf("/");
    if (slash !== -1)
        s = s.slice(slash + 1);
    return s;
}

function collect(model) {
    var out = [];
    var count = model.count !== undefined ? model.count : model.rowCount();
    var idRole = findIdRole(model);
    var seen = {};
    for (var i = 0; i < count; ++i) {
        var idx = model.index(i, 0);
        var name = model.data(idx, 0);           // Qt.DisplayRole
        if (!name)
            continue;
        var key = idRole >= 0 ? baseId(model.data(idx, idRole)) : String(name);
        if (seen[key])
            continue;
        seen[key] = true;
        out.push({ name: String(name), icon: model.data(idx, 1), key: key, row: i });   // 1 = DecorationRole
    }
    return out;
}

// Türkçe dahil küçük harf, aksan duyarsız karşılaştırma
function fold(s) {
    return String(s).toLocaleLowerCase("tr-TR")
        .replace(/ı/g, "i").replace(/ş/g, "s").replace(/ğ/g, "g")
        .replace(/ü/g, "u").replace(/ö/g, "o").replace(/ç/g, "c");
}

function search(apps, text) {
    var q = fold(text).trim();
    if (q === "")
        return apps;
    var starts = [], words = [], inside = [], extra = [];
    for (var i = 0; i < apps.length; ++i) {
        var n = fold(apps[i].name);
        if (n.indexOf(q) === 0) starts.push(apps[i]);
        else if (n.indexOf(" " + q) !== -1) words.push(apps[i]);
        else if (n.indexOf(q) !== -1 || fold(apps[i].key).indexOf(q) !== -1) inside.push(apps[i]);
        else if (apps[i].extra && fold(apps[i].extra).indexOf(q) !== -1) extra.push(apps[i]);
    }
    return starts.concat(words, inside, extra);
}

// ---------- kategoriler ----------
// CachyOS / Kickoff'taki gibi, .desktop Categories alanına göre. İlk eşleşen kazanır.
var CATS = [
    { id: "all",      label: "Tümü",       labelEn: "All",          glyph: "M4 4 L10 4 L10 10 L4 10 Z M14 4 L20 4 L20 10 L14 10 Z M4 14 L10 14 L10 20 L4 20 Z M14 14 L20 14 L20 20 L14 20 Z" },
    { id: "internet", label: "İnternet",   labelEn: "Internet",     glyph: "M12 3 A9 9 0 1 0 12 21 A9 9 0 1 0 12 3 Z M3 12 L21 12 M12 3 C8 7 8 17 12 21 M12 3 C16 7 16 17 12 21",
      keys: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging", "IRCClient", "P2P", "FileTransfer", "RemoteAccess", "News"] },
    { id: "games",    label: "Oyunlar",    labelEn: "Games",        glyph: "M7 8 L17 8 C20 8 22 11 21.5 15 C21 18 18 18.5 16 16 L8 16 C6 18.5 3 18 2.5 15 C2 11 4 8 7 8 Z M7 10.5 L7 13.5 M5.5 12 L8.5 12 M16 11 L16.01 11 M18 13 L18.01 13",
      keys: ["Game"] },
    { id: "media",    label: "Multimedya", labelEn: "Multimedia",   glyph: "M6.5 18 A2.5 2.5 0 1 0 11.5 18 A2.5 2.5 0 1 0 6.5 18 Z M11.5 18 L11.5 5 L20 3 L20 15.5 M15 15.5 A2.5 2.5 0 1 0 20 15.5 A2.5 2.5 0 1 0 15 15.5 Z",
      keys: ["AudioVideo", "Audio", "Video", "Music", "Player", "Recorder", "Midi", "Mixer", "Sequencer", "Tuner", "TV"] },
    { id: "graphics", label: "Grafik",     labelEn: "Graphics",     glyph: "M12 3 A9 9 0 1 0 12 21 C14 21 14 18.5 13 17.5 C12 16.5 13 15 14.5 15 L17 15 C19.5 15 21 13 21 11 C21 6.5 17 3 12 3 Z M7.5 11 L7.51 11 M10 7 L10.01 7 M15 7.5 L15.01 7.5",
      keys: ["Graphics", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics", "Photography", "Scanning"] },
    { id: "dev",      label: "Geliştirme", labelEn: "Development",  glyph: "M8 7 L3 12 L8 17 M16 7 L21 12 L16 17 M14 4 L10 20",
      keys: ["Development", "IDE", "Debugger", "RevisionControl", "WebDevelopment", "Building", "GUIDesigner", "Profiling"] },
    { id: "office",   label: "Ofis",       labelEn: "Office",       glyph: "M6 3 L14 3 L19 8 L19 21 L6 21 Z M14 3 L14 8 L19 8 M9 13 L16 13 M9 17 L16 17",
      keys: ["Office", "WordProcessor", "Spreadsheet", "Presentation", "Calendar", "ContactManagement", "Finance", "Viewer"] },
    { id: "edu",      label: "Eğitim",     labelEn: "Education",    glyph: "M2 9 L12 4 L22 9 L12 14 Z M6 11 L6 16 C9 19 15 19 18 16 L18 11",
      keys: ["Education", "Science", "Math", "Astronomy", "Languages", "Geography"] },
    { id: "system",   label: "Sistem",     labelEn: "System",       glyph: "M12 8.5 A3.5 3.5 0 1 0 12 15.5 A3.5 3.5 0 1 0 12 8.5 Z M12 2 L12 5 M12 19 L12 22 M2 12 L5 12 M19 12 L22 12 M4.9 4.9 L7 7 M17 17 L19.1 19.1 M4.9 19.1 L7 17 M17 7 L19.1 4.9",
      keys: ["System", "Settings", "TerminalEmulator", "Monitor", "PackageManager", "Security", "FileManager", "HardwareSettings", "DesktopSettings"] },
    { id: "utils",    label: "Araçlar",    labelEn: "Utilities",    glyph: "M3 9 L21 9 L21 20 L3 20 Z M8 9 L8 6 L16 6 L16 9 M3 14 L21 14",
      keys: ["Utility", "Accessories", "TextEditor", "Archiving", "Compression", "Calculator", "Clock", "FileTools"] },
    { id: "other",    label: "Diğer",      labelEn: "Other",        glyph: "M5 12 L5.01 12 M12 12 L12.01 12 M19 12 L19.01 12" }
];

function categoryOf(cats) {
    var list = String(cats || "").split(";");
    for (var c = 1; c < CATS.length - 1; ++c) {
        var keys = CATS[c].keys;
        for (var i = 0; i < keys.length; ++i)
            if (list.indexOf(keys[i]) !== -1)
                return CATS[c].id;
    }
    return "other";
}

// apps.sh çıktısını (sekmeyle ayrılmış satırlar) uygulama dizisine çevirir, ada göre sıralar.
function parseDesktopList(text) {
    var out = [];
    var lines = String(text).split("\n");
    for (var i = 0; i < lines.length; ++i) {
        var f = lines[i].split("\t");
        if (f.length < 7 || !f[1])
            continue;
        var icon = f[2] || "application-x-executable";
        if (icon.charAt(0) === "/")
            icon = "file://" + icon;
        out.push({ key: f[0], name: f[1], icon: icon, cat: categoryOf(f[3]),
                   extra: [f[4], f[5]].join(" "), path: f[6] });
    }
    out.sort(function (a, b) { return a.name.localeCompare(b.name, "tr"); });
    return out;
}

// Listede bulunan kategoriler, sayılarıyla: [{ id, label, glyph, count }]
// v23: ing doğruysa label İngilizce (labelEn).
function categoriesIn(apps, ing) {
    var counts = {};
    for (var i = 0; i < apps.length; ++i)
        counts[apps[i].cat] = (counts[apps[i].cat] || 0) + 1;
    var out = [];
    for (var c = 0; c < CATS.length; ++c) {
        var n = CATS[c].id === "all" ? apps.length : (counts[CATS[c].id] || 0);
        if (n > 0)
            out.push({ id: CATS[c].id, label: ing ? CATS[c].labelEn : CATS[c].label, glyph: CATS[c].glyph, count: n });
    }
    return out;
}

function inCategory(apps, cat) {
    if (!cat || cat === "all")
        return apps;
    return apps.filter(function (a) { return a.cat === cat; });
}
