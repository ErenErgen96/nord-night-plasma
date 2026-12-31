# Nord Gece (Nord Night) for KDE Plasma

KDE Plasma 6 için canlı bir duvar kağıdı, ona uyan neon bir dock ve bir kilit ekranı.

![Kış gecesi](screenshots/wallpaper-winter-night.jpg)

- **Nord Gece** (`wallpaper/`): kuzey ışıklarının altında karlı dağlar, göl ve bir bekçi kulübesi.
  Mevsimlere, saate, bulunduğun yerin havasına ve çaldığın müziğe göre değişir; ara sıra bir sürü hayvan uğrar.
- **Synthwave Dock** (`dock/`): yüzen neon adacıklı panel widget'ı: uygulamalar, müziğe zıplayan
  ekolayzerli şu an çalan, tek tıkla VPN düğmesi (Tailscale exit node), retro saat, kontrol paneli ve
  müziğe dans eden timsah Kroko. Dört tema: Synthwave, Cam, Mono, Pastel.
- **Kilit ekranı** (`lockscreen/`): kulübenin içi. Kamera pencereden içeri uçar, adam ateşi yakar, akşam sürer
  gider. Yazıları yalnızca İngilizce. Aşağıdaki [nota](#kilit-ekranı) bak.

Duvar kağıdı ve dock Türkçe ve İngilizce; varsayılan olarak sistemin dilini izler, ayarlardaki **Dil** ile değişir.

Hepsi ayrı ayrı da çalışır; duvar kağıdı ve dock birlikte kurulunca sincap dock'un üstünde de koşar.

## Kurulum

**KDE Plasma 6** gerekir (`kpackagetool6`). sudo gerekmez, her şey ev klasörüne kurulur.

```sh
git clone https://github.com/ErenErgen96/nord-night-plasma && cd nord-night-plasma && ./install.sh --set
```

`--set` duvar kağıdını hemen Nord Gece yapar. Diğer seçenekler:

| Komut | Ne yapar |
|---|---|
| `./install.sh` | duvar kağıdı ve dock'u kurar |
| `./install.sh --extras` | isteğe bağlı `hud-stats` ve `hud-audio` yardımcılarını da kurar |
| `./install.sh --lockscreen` | kilit ekranını da kurar ve seçer ([önce şunu oku](#kilit-ekranı)) |
| `./install.sh --wallpaper` / `--dock` | yalnızca birini kurar |
| `./uninstall.sh` | hepsini kaldırır (önceki duvar kağıdına ve kilit ekranına döner) |

Dock'u eklemek için: panele sağ tık > **Widget ekle** > **Synthwave Dock**.
`dock/setup-panel.sh` o paneli yüzen, ortalı ve içeriğe sığan hale getirir.

Güncellemek için: `git pull && ./install.sh`.

Duvar kağıdı ayarlarında **Konum**'a şehrini yazıp **Bul**'a bas. Boş bırakırsan sistem saat diliminin şehri kullanılır.

## Kilit ekranı

![Adam ve kedisi ateşin başında televizyon izliyor](screenshots/lockscreen-night.jpg)

Duvar kağıdıyla başlar, gölün üstünden uçup pencereden içeri girer. Adam ateşi yakar, sonra okur, uyuklar,
gitar çalar, çorbasını karıştırır, televizyon izler; arada kedi bardağı iter, ayı camdan bakar.

**Gerçek bir Plasma masaüstünde henüz denenmedi**, o yüzden varsayılan kurulumda yok. `lockscreen/install.sh`
ile kur, ekranı kilitlemeden önce pencerede dene: `/usr/lib/kscreenlocker_greet --testing` (Arch'taki yolu).

Takılırsa: Ctrl+Alt+F3, giriş yap, `~/.local/share/nord-night-lockscreen/uninstall.sh`, sonra
`loginctl unlock-sessions`, Ctrl+Alt+F1 ya da F2 ile geri dön. Ayrıntısı: [lockscreen/README.md](lockscreen/README.md).

## İsteğe bağlı parçalar

Bunlar yoksa ilgili özellikler sessizce kapalı kalır.

- `extras/hud-stats`: tabeladaki CPU, GPU, VRAM, RAM ve ağ sayıları.
- `extras/hud-audio`: müziğe tepki, ekolayzer ve Kroko'nun drop hareketleri (`parec` gerekir, bantlar için `python-numpy`). Yalnızca `127.0.0.1:8899`'u dinler, dışarı hiçbir şey göndermez.
- `swayidle`: sen yokken kedi ve sincap uyur, bir saat sonra ninni modu.
- Tailscale: dock'un VPN düğmesi (bir kez: `sudo tailscale set --operator=$USER`).
- `spectacle`, `sqlite3`, `wl-clipboard`, `pacman-contrib`: ekran görüntüsü, pano geçmişi, güncelleme sayısı.

Mullvad kullanıyorsan trafiğin gerçekten Mullvad'dan çıktığını dock (ayarlar > "Mullvad exit node'larında
trafiği doğrula") ve tabelanın feneri (`echo MULLVAD_CHECK=1 >> ~/.config/hud-stats.conf`) kontrol edebilir.
İkisi de varsayılan olarak kapalı, çünkü am.i.mullvad.net'e istek atarlar.

## Ağ kullanımı

Duvar kağıdı hava durumu ve gün doğumu için Open-Meteo'ya (şehir ararken onun konum arama servisine),
şarkı sözleri için LRCLIB'e sorar. Dock, kontrol paneli açıkken 1.1.1.1'e ping atar, oynatıcının verdiği
albüm kapağını gösterir ve güncelleme sayacı `checkupdates` (varsa `paru`/`yay`) çalıştırır.

## Lisans

[MIT](LICENSE). Dock'taki Audiowide yazı tipi SIL Open Font License ile gelir.
