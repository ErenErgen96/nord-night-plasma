import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Nord Gece ayarları / settings (Masaüstü ve Duvar Kağıdı Ayarları sayfasında görünür)
Kirigami.FormLayout {
    id: page
    twinFormLayouts: parentLayout

    property alias cfg_hiz: hizSlider.value
    property alias cfg_parlaklik: parlakSlider.value
    property alias cfg_muzik: muzikBox.checked
    property alias cfg_hava: havaBox.checked
    property alias cfg_ayGoster: ayBox.checked
    property int cfg_sessizHareket: 1
    property alias cfg_kulubeHayati: hayatBox.checked
    property int cfg_cikisSikligi: 1
    property alias cfg_sozler: sozBox.checked
    property alias cfg_auroraTam: auroraBox.checked
    property alias cfg_tabela: tabelaBox.checked
    property alias cfg_sozKaydirma: kaydirmaSpin.value
    property int cfg_denemeSaat: 0
    // v7.1: deneme kutuları her açılışta "Hiçbiri"de durur; seçtiğin Uygula'da bir kere olur
    property int cfg_denemeAdam: 0
    property int cfg_denemeHayvan: 0
    property int cfg_denemeKus: 0
    property int cfg_denemeSahne: 0
    property string cfg_denemeTetik: ""
    function denemeSecildi() {
        cfg_denemeAdam = adamBox.currentIndex; cfg_denemeHayvan = hayvanBox.currentIndex;
        cfg_denemeKus = kusBox.currentIndex; cfg_denemeSahne = sahneBox.currentIndex;
        cfg_denemeTetik = String(Date.now());
    }
    property alias cfg_onbellek: onbellekBox.checked
    property alias cfg_ayBalon: ayBalonBox.checked
    // v8
    property int cfg_mevsim: 0
    property alias cfg_dil: dilBox.currentIndex
    property alias cfg_enlem: enlemAlan.text
    property alias cfg_boylam: boylamAlan.text
    property alias cfg_konum: konumAlan.text

    // v8: dil. Sistemin dili Türkçeyse Türkçe, değilse İngilizce (ya da elle).
    readonly property bool ing: dilBox.currentIndex === 2
                                || (dilBox.currentIndex === 0 && String(Qt.locale().name).indexOf("tr") !== 0)
    function cv(tr, en) { return ing ? en : tr; }
    function cl(liste) { return liste.map(function (x) { return ing ? x[1] : x[0]; }); }
    // Dile göre modeli değişen kutular: seçim cfg_ değerinde durur, model değişince yeniden seçilir
    function yenidenSec(kutu, i) { kutu.currentIndex = i; }
    onCfg_mevsimChanged: mevsimBox.currentIndex = cfg_mevsim
    onCfg_sessizHareketChanged: sessizBox.currentIndex = cfg_sessizHareket
    onCfg_cikisSikligiChanged: siklikBox.currentIndex = cfg_cikisSikligi
    onCfg_denemeSaatChanged: saatBox.currentIndex = cfg_denemeSaat

    // ---------- konum arama (Open-Meteo adres araması) ----------
    property string aramaDurum: ""
    function konumBul() {
        var ad = konumAlan.text.trim();
        if (ad === "") { enlemAlan.text = ""; boylamAlan.text = ""; aramaDurum = cv("Konum boş: saat diliminin şehri kullanılır.", "No location: the city of your time zone is used."); return; }
        aramaDurum = cv("Aranıyor...", "Searching...");
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&language=" + (ing ? "en" : "tr")
                 + "&name=" + encodeURIComponent(ad));
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status !== 200) { aramaDurum = cv("Bağlanılamadı. Enlem ve boylamı elle de yazabilirsin.", "Couldn't connect. You can type latitude and longitude yourself."); return; }
            try {
                var r = JSON.parse(xhr.responseText).results;
                if (!r || !r.length) { aramaDurum = cv("Bulunamadı. Başka bir yazımla dene.", "Not found. Try another spelling."); return; }
                var y = r[0];
                enlemAlan.text = Number(y.latitude).toFixed(4);
                boylamAlan.text = Number(y.longitude).toFixed(4);
                aramaDurum = y.name + (y.admin1 ? ", " + y.admin1 : "") + (y.country ? ", " + y.country : "");
            } catch (e) { aramaDurum = cv("Bulunamadı.", "Not found."); }
        };
        xhr.send();
    }

    QQC2.ComboBox {
        id: dilBox
        Kirigami.FormData.label: "Dil / Language:"
        model: ["Sistemin dili / System language", "Türkçe", "English"]
    }
    QQC2.ComboBox {
        id: mevsimBox
        Kirigami.FormData.label: page.cv("Mevsim:", "Season:")
        model: page.cl([["Otomatik (tarihe göre)", "Automatic (by date)"], ["Kış", "Winter"], ["İlkbahar", "Spring"],
                       ["Yaz", "Summer"], ["Sonbahar", "Autumn"]])
        onModelChanged: page.yenidenSec(mevsimBox, page.cfg_mevsim)
        onActivated: page.cfg_mevsim = currentIndex
        Component.onCompleted: currentIndex = page.cfg_mevsim
    }
    QQC2.Label {
        Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        wrapMode: Text.WordWrap
        opacity: 0.7
        text: page.cv("Otomatik mevsimler kuzey iklimine göre: kış aralıktan marta, bahar nisan ve mayıs, yaz hazirandan ağustosa, sonbahar eylülden kasıma. Geçişler haftalar sürer (kar yavaş yavaş erir, yapraklar yavaş yavaş sararır).",
                     "Automatic seasons follow a northern climate: winter from December to March, spring in April and May, summer from June to August, autumn from September to November. Changes take weeks (snow melts slowly, leaves turn slowly).")
    }
    RowLayout {
        Kirigami.FormData.label: page.cv("Konum:", "Location:")
        QQC2.TextField {
            id: konumAlan
            placeholderText: page.cv("Şehir, örn. Oslo", "City, e.g. Oslo")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            onAccepted: page.konumBul()
        }
        QQC2.Button { text: page.cv("Bul", "Find"); onClicked: page.konumBul() }
    }
    RowLayout {
        Kirigami.FormData.label: page.cv("Enlem, boylam:", "Latitude, longitude:")
        QQC2.TextField { id: enlemAlan; placeholderText: "59.9139"; Layout.preferredWidth: Kirigami.Units.gridUnit * 6 }
        QQC2.TextField { id: boylamAlan; placeholderText: "10.7522"; Layout.preferredWidth: Kirigami.Units.gridUnit * 6 }
    }
    QQC2.Label {
        Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        wrapMode: Text.WordWrap
        opacity: 0.7
        text: page.aramaDurum !== "" ? page.aramaDurum
              : page.cv("Hava, gün doğumu ve gün batımı bu konuma göre. Boş bırakırsan sistemin saat dilimindeki şehir kullanılır (bulunamazsa Oslo).",
                       "Weather, sunrise and sunset follow this location. Leave it empty to use the city of your system time zone (Oslo if that fails).")
    }

    RowLayout {
        Kirigami.FormData.label: page.cv("Hareket hızı:", "Motion speed:")
        QQC2.Slider { id: hizSlider; from: 0.2; to: 2.0; stepSize: 0.1; Layout.preferredWidth: Kirigami.Units.gridUnit * 12 }
        QQC2.Label { text: "×" + hizSlider.value.toFixed(1) }
    }
    QQC2.ComboBox {
        id: sessizBox
        Kirigami.FormData.label: page.cv("Müzik yokken:", "Without music:")
        model: page.cl([["Durgun (hiç kıpırdamaz)", "Still (no motion)"], ["Sakin (8 kare/sn, önerilen)", "Calm (8 fps, recommended)"],
                       ["Akıcı (15 kare/sn)", "Smooth (15 fps)"]])
        onModelChanged: page.yenidenSec(sessizBox, page.cfg_sessizHareket)
        onActivated: page.cfg_sessizHareket = currentIndex
        Component.onCompleted: currentIndex = page.cfg_sessizHareket
    }
    RowLayout {
        Kirigami.FormData.label: page.cv("Parlaklık:", "Brightness:")
        QQC2.Slider { id: parlakSlider; from: 0.4; to: 1.3; stepSize: 0.05; Layout.preferredWidth: Kirigami.Units.gridUnit * 12 }
        QQC2.Label { text: (page.ing ? "" : "%") + Math.round(parlakSlider.value * 100) + (page.ing ? "%" : "") }
    }
    QQC2.CheckBox {
        id: muzikBox
        Kirigami.FormData.label: page.cv("Tepkiler:", "Reactions:")
        text: page.cv("Müziğe tepki ver (kuzey ışıkları, göl, şömine)", "React to music (auroras, lake, fireplace)")
    }
    QQC2.CheckBox { id: havaBox; text: page.cv("Konumun havasına göre değişsin (bulut, yağmur, kar)", "Follow the weather at your location (clouds, rain, snow)") }
    QQC2.CheckBox { id: ayBox; text: page.cv("Ayı göster", "Show the moon") }
    QQC2.CheckBox { id: auroraBox; text: page.cv("Kuzey ışığı hep tam parlaklıkta (bulut ve yağış kısmasın)", "Auroras always at full strength (not dimmed by clouds or snow)") }
    QQC2.CheckBox {
        id: hayatBox
        Kirigami.FormData.label: page.cv("Kulübe:", "Cabin:")
        text: page.cv("İçinde biri yaşasın (lamba, gölge, dışarı çıkıp iş yapan adam)", "Someone lives there (lamp, shadow, a man who comes out to do chores)")
    }
    QQC2.ComboBox {
        id: siklikBox
        Kirigami.FormData.label: page.cv("Dışarı çıkma sıklığı:", "How often he comes out:")
        enabled: hayatBox.checked
        model: page.cl([["Sık (1-3 dakikada bir)", "Often (every 1-3 minutes)"], ["Normal (3-7 dakikada bir)", "Normal (every 3-7 minutes)"],
                       ["Seyrek (8-15 dakikada bir)", "Rarely (every 8-15 minutes)"]])
        onModelChanged: page.yenidenSec(siklikBox, page.cfg_cikisSikligi)
        onActivated: page.cfg_cikisSikligi = currentIndex
        Component.onCompleted: currentIndex = page.cfg_cikisSikligi
    }
    QQC2.CheckBox {
        id: sozBox
        Kirigami.FormData.label: page.cv("Şarkı:", "Song:")
        text: page.cv("Sözler gölün yüzeyinde, şarkının adı sağ öndeki çitte görünsün (müzik yokken çitte saat)",
                     "Lyrics on the lake, song title on the fence at the front right (a clock when no music plays)")
    }
    QQC2.CheckBox {
        id: ayBalonBox
        enabled: sozBox.checked
        text: page.cv("Ay ara sıra şarkıya eşlik etsin (yanında bir balonda tek bir söz)", "The moon sometimes sings along (one line in a speech bubble)")
    }
    RowLayout {
        Kirigami.FormData.label: page.cv("Söz zamanlaması:", "Lyrics timing:")
        enabled: sozBox.checked
        QQC2.SpinBox { id: kaydirmaSpin; from: -5000; to: 5000; stepSize: 100 }
        QQC2.Label { text: page.cv("ms (sözler geç kalıyorsa artır)", "ms (raise it if lyrics run late)"); opacity: 0.7 }
    }
    QQC2.CheckBox {
        id: tabelaBox
        Kirigami.FormData.label: page.cv("Tabela:", "Sign board:")
        text: page.cv("Ön plandaki tahta tabela (işlemci, ekran kartı, bellek, ağ ve VPN feneri)", "Wooden sign in front (CPU, GPU, memory, network and a VPN lantern)")
    }

    QQC2.CheckBox {
        id: onbellekBox
        Kirigami.FormData.label: page.cv("Performans:", "Performance:")
        text: page.cv("Gökyüzünü ve gölü önbelleğe al (hayvanlar kıpırdarken ekran kartı az çalışsın)", "Cache the sky and lake (less GPU work while animals move)")
    }

    Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: page.cv("Deneme", "Try it") }
    QQC2.ComboBox {
        id: saatBox
        Kirigami.FormData.label: page.cv("Saati sabitle:", "Fix the time:")
        model: page.cl([["Gerçek saat", "Real time"], ["Gündüz (12:00)", "Day (12:00)"], ["Alacakaranlık (17:40)", "Dusk (17:40)"],
                       ["Gece (23:00)", "Night (23:00)"], ["Gece yarısından sonra (03:00)", "After midnight (03:00)"]])
        onModelChanged: page.yenidenSec(saatBox, page.cfg_denemeSaat)
        onActivated: page.cfg_denemeSaat = currentIndex
        Component.onCompleted: currentIndex = page.cfg_denemeSaat
    }
    // Sıralar main.qml'deki denAdamListe, denHayvanListe, denKusListe, denSahneListe ile aynı olmalı
    QQC2.ComboBox {
        id: adamBox
        Kirigami.FormData.label: page.cv("Adam ne yapsın:", "The man:")
        onActivated: page.denemeSecildi()
        model: page.cl([["Hiçbiri", "Nothing"], ["Odun yarsın", "Splits wood"], ["Göl kıyısında gökyüzüne baksın", "Watches the sky by the lake"],
                       ["Kapı önünü küreklesin", "Shovels snow by the door"], ["Çatının karını silksin", "Clears snow off the roof"],
                       ["Fenerle devriye gezsin", "Patrols with a lantern"], ["Buzda balık tutsun", "Ice fishing"], ["Kardan adam yapsın", "Builds a snowman"],
                       ["Ateş yakıp başında ısınsın", "Lights a fire and warms up"], ["Verandada çay içsin", "Drinks tea on the porch"],
                       ["Teleskopla gökyüzüne baksın", "Looks through a telescope"], ["Gitar çalsın", "Plays the guitar"],
                       ["Tepeden kızakla kaysın", "Sleds down the hill"], ["Kediyle oynasın", "Plays with the cat"],
                       ["Kar motosikletiyle gidip yükle dönsün (denemede 15 sn)", "Rides off on the snowmobile, returns with a load (15 s in this test)"],
                       ["Bir arkadaşı gelsin, mangal yapsınlar", "A friend visits, they barbecue"], ["Kuşlara yem serpsin", "Feeds the birds"],
                       ["Paketleri içeri taşısın", "Carries the parcels inside"],
                       ["Kayıkla balığa çıksın (yaz)", "Goes fishing by boat (summer)"], ["İskelede ayaklarını suya sarkıtsın (yaz)", "Dips his feet off the dock (summer)"],
                       ["Yaprakları tırmıklasın (sonbahar)", "Rakes leaves (autumn)"], ["Kışlık odun istiflesin (sonbahar)", "Stacks firewood for winter (autumn)"]])
    }
    QQC2.ComboBox {
        id: hayvanBox
        Kirigami.FormData.label: page.cv("Hangi hayvan gelsin:", "Which animal:")
        onActivated: page.denemeSecildi()
        model: page.cl([["Hiçbiri", "None"], ["Sincap (çamdan, çitten, dock'tan geçer)", "Squirrel (pine, fence, dock)"],
                       ["Ayı (kulübe, sonra ön plan ve tabela)", "Bear (cabin, then front and sign)"],
                       ["Ayı gelsin, sincap sırtına binsin", "Bear, with the squirrel riding on its back"],
                       ["Kar tavşanı", "Snowshoe hare"], ["Su samuru", "Otter"], ["Kurtlar (uzak sırtta ulur)", "Wolves (howl on the far ridge)"],
                       ["Vaşak (gözleri parlar)", "Lynx (glowing eyes)"], ["Kayıp penguen", "Lost penguin"],
                       ["Tilki", "Fox"], ["Ren geyiği", "Reindeer"], ["Gece treni", "Night train"], ["Kayan yıldız", "Shooting star"],
                       ["Tilki ve yavruları (bahar)", "Fox and her cubs (spring)"], ["Ağaçkakan (bahar)", "Woodpecker (spring)"],
                       ["Sincap fındık gömsün (sonbahar)", "Squirrel buries nuts (autumn)"], ["Kunduz barajını yapsın (yaz)", "Beaver builds its dam (summer)"],
                       ["Dalgıç kuşu dalsın (yaz)", "Loon dives (summer)"], ["Kazlar gölde yüzsün (yaz)", "Geese swim on the lake (summer)"],
                       ["Kirpi verandaya gelsin (yaz gecesi)", "Hedgehog on the porch (summer night)"], ["Mus su içsin (sonbahar)", "Moose drinks at the lake (autumn)"]])
    }
    QQC2.ComboBox {
        id: kusBox
        Kirigami.FormData.label: page.cv("Kuşlar:", "Birds:")
        onActivated: page.denemeSecildi()
        model: page.cl([["Hiçbiri", "None"], ["Yaban kazları geçsin", "Wild geese fly over"], ["Kartal dağların üstünde dönsün", "Eagle circles the mountains"],
                       ["Karga bacaya konsun", "Crow lands on the chimney"], ["Şakrak kuşları çite konsun", "Bullfinches on the fence"],
                       ["Kuşlar dock'a konsun", "Birds land on the dock"],
                       ["Turnalar güneye göçsün (sonbahar)", "Cranes migrate south (autumn)"], ["Kar baykuşu konsun (kış)", "Snowy owl lands (winter)"]])
    }
    QQC2.ComboBox {
        id: sahneBox
        Kirigami.FormData.label: page.cv("Sahne:", "Scene:")
        onActivated: page.denemeSecildi()
        model: page.cl([["Hiçbiri", "None"], ["Tren paket bıraksın", "Train drops parcels"],
                       ["10 dakika dokunulmamış gibi (kedi tabelada, sincap dock'ta uyur)", "As if idle for 10 minutes (cat sleeps on the sign, squirrel on the dock)"],
                       ["1 saat dokunulmamış gibi (ninni modu)", "As if idle for 1 hour (lullaby mode)"],
                       ["Ay şarkıya eşlik etsin (balonda bir söz)", "Moon sings along (one line in a bubble)"],
                       ["Vitrin modu (2 dakikalık gösteri, video çekmek için)", "Showcase mode (2-minute show, for recording)"],
                       ["Bahar sağanağı, ardından gökkuşağı", "Spring shower, then a rainbow"], ["Sonbahar rüzgârı, yapraklar uçuşsun", "Autumn wind, flying leaves"],
                       ["İlk kar taneleri (sonbahar gecesi)", "First snowflakes (autumn night)"], ["Ateşböcekleri (yaz gecesi)", "Fireflies (summer night)"]])
    }
    QQC2.Label {
        Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        wrapMode: Text.WordWrap
        opacity: 0.7
        text: page.cv("Seçtiklerin Uygula'ya basınca bir kere olur, sonra sahne kendi haline döner. Birden fazla seçersen sırayla gelirler. Parantezde mevsimi yazanlar başka mevsimdeysen birkaç dakikalığına o mevsime geçer, bitince geri döner. \"10 dakika\" ile sincabı birlikte seçebilirsin (tek başına da sincabı getirir). Aynısını yeniden görmek için yeniden seçip Uygula'ya bas. Vitrin modu tek başına çalışır: 2 dakika gece olur, hayvanlar ve kuşlar sırayla girer (o mevsimin konukları da), sonra gerçek saate döner. Saati sabitle kalıcıdır.",
                     "Your picks happen once when you press Apply, then the scene goes back to normal. Pick several and they come one after another. Items marked with a season switch to that season for a few minutes if needed, then switch back. You can pick \"10 minutes\" together with the squirrel (on its own it brings the squirrel too). To see one again, pick it again and press Apply. Showcase mode runs on its own: night for 2 minutes, animals and birds enter one by one (including that season's guests), then back to real time. Fix the time stays until you change it.")
    }
    QQC2.Label {
        Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        wrapMode: Text.WordWrap
        opacity: 0.7
        text: page.cv("Önde duran pencere büyütülmüş ya da tam ekransa duvar kağıdı tamamen durur; arkada kalan pencereler durdurmaz. İsteğe bağlı parçalar: müzik verisi hud-audio servisinden, sözler LRCLIB'den, tabela hud-stats'tan gelir; sincabın ve kuşların dock'a konması Synthwave Dock ister. Bunlar yoksa o kısımlar sessizce kapanır.",
                     "The wallpaper stops completely while the front window is maximized or fullscreen; windows behind it don't stop it. Optional parts: music data from the hud-audio service, lyrics from LRCLIB, the sign from hud-stats, and the squirrel and birds landing on the dock need Synthwave Dock. Without them those parts simply stay off.")
    }
}
