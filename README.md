# Ateş Hattı · Line of Fire

Makineler sınırı geçti. Ateş Hattı birliğinden geriye iki kişi kaldı: sen ve telsizin öteki ucundaki ses. Koş, sekiz yöne nişan al, tam zamanında atıl ve mermiyi geri gönder.

Godot 4.8 ile geliştirilen koş-ve-vur oyunu. Windows, Android ve iOS; iPhone ve iPad sürümü App Store'da. Son sürüm ve notları: [Releases](https://github.com/vturkman/ates-hatti/releases).

![Ana menü](docs/gorsel/menu.jpg)

| | |
| --- | --- |
| ![Kovan Zihni](docs/gorsel/01.jpg) | ![Zırhlı tren](docs/gorsel/02.jpg) |
| ![Kum Solucanı](docs/gorsel/03.jpg) | ![Ayaz Tepegöz, 3. perde](docs/gorsel/04.jpg) |
| ![Yörünge Lazeri](docs/gorsel/05.jpg) | ![İlk Zihin, son savaş](docs/gorsel/06.jpg) |
| ![Yaban Orman, Kızıl Muhafız](docs/gorsel/07.jpg) | ![Çelik Kaplan tankı ve helikopter](docs/gorsel/08.jpg) |
| ![Rastgele koşu](docs/gorsel/09.jpg) | ![Sınır Karakolu](docs/gorsel/10.jpg) |
| ![Modlar](docs/gorsel/modlar.jpg) | ![Hazırlık](docs/gorsel/hazir.jpg) |

Aynı oyun, dört görünüm. **Ayarlar → Görüntü** içinden HD, 32, 16 ya da 8 bit seçilir; çizim aynı kalır, yalnız ekran pikselleşir.

## Oyun

| Perde | Bölümler |
|---|---|
| 1. Perde · **Demir Zihin** | 1 Sınır Karakolu · 2 Demir Fabrika · 3 Proje Magma · 4 Neon Şehir · 5 Buzul Üssü · 6 Çöl Rafinerisi · 7 Bataklık Ormanı · 8 Nehir Geçidi · 9 Zırhlı Tren · 10 Yörünge İstasyonu · 11 Makine Çekirdeği |
| 2. Perde · **Kovan** | 12 Düşüş Bölgesi · 13 Karantina Şehri · 14 Kanallar · 15 Batık Üs · 16 Kovan Mağarası · 17 Yaban Orman · 18 Kadim Kalıntı · 19 Yörünge Asansörü · 20 Ana Gemi · 21 Kızıl Kalp |
| 3. Perde · **Öteki Dünya** | 22 Kırık Ufuk · 23 Ters Şehir · 24 Fırtına Hattı · 25 Asılı Adalar · 26 Işıksız Kuyu · 27 Sıfır Noktası |

- **Savaş:** mermiye atılıp geri gönderme, ısınan silahı doğru anda soğutma, silah seviyeleri
- **Patronlar:** parça parça dağılan gövdeler, her patronun kendi saldırıları
- **Kahramanlar:** beş komandoya ek olarak Hayalet (görünmezlik), Mühendis (taret) ve Kızıl Muhafız (enerji kılıcı)
- **Rastgele koşu:** 10 oda, 37 güç, tek can. Günün koşusu herkese aynı odaları verir
- **Öteki modlar:** arcade, araç görevleri, meydan okuma, patron maratonu, Son Mevzi, günlük görevler, Yeni Oyun +
- **İki kişi:** aynı ekranda, yerel ağda ya da internetten; arkadaş listesi ve açık lobi. Bağlantı koparsa oyun kaldığı yerden sürer
- **Devam et:** çıktığın kontrol noktasından sürer
- **Patron idmanı:** yendiğin patronla yeniden dövüş, en iyi süreni ve hasarsız zaferini tut
- **Bölüm düzenleyici:** kendi bölümünü yap, bir kez bitir, kodunu arkadaşına gönder
- **Fotoğraf modu,** 62 başarım, telsizli hikâye
- **Diller (11):** Türkçe, İngilizce, Almanca, Fransızca, İspanyolca, İtalyanca, Portekizce, Rusça, Japonca, Korece, Arapça
- **Kontroller:** oyun kolu (Xbox, PlayStation, Switch), klavye (hepsinin tuşları değiştirilebilir), yeri ve boyu ayarlanan dokunmatik düğmeler
- **Erişim:** ışık hassasiyeti, renk görüşü ve mermi halkası seçenekleri; kan yok

Dünya sıralaması, bulut kaydı ve çevrimiçi oyun için sunucu gerekir: [docs/SUNUCU.md](docs/SUNUCU.md).

## Başlarken

Gerekenler: [Godot 4.8 stable](https://godotengine.org/download).

```sh
git clone https://github.com/vturkman/ates-hatti.git
cd ates-hatti
godot --headless --path . --import      # ilk açılışta bir kez
godot --path .                          # oyunu başlat
```

Sık kullanılan test bayrakları (`--` sonrasına yazılır):

```sh
godot --path . -- --bolum 4 --dil tr            # doğrudan bölüm 4
godot --path . -- --bolum 1 --dokunmatik-test   # dokunmatik kontrollerle
godot --path . -- --kalite orta --fps-goster    # mobil kalite + FPS
```

Tüm bayraklar ve kod haritası için: [CLAUDE.md](CLAUDE.md).

## Test

Oyunda tüm bölümleri kendi kendine oynayan bir test botu var:

```sh
godot --headless --fixed-fps 60 --path . -- --test-botu --bolumler 1,2,3 --hiz 16 --zorluk normal --acma --rapor /tmp/rapor
```

Sonuç `rapor/*/ozet.txt` dosyasına yazılır (biten bölüm, hata, uyarı, ölüm). Windows'ta tüm modları (kolay, normal, zor, iki oyuncu) birlikte çalıştırmak için:

```powershell
python docs/tam_test.py "C:/Godot/Godot_v4.8-stable_win64_console.exe"
```

`testler/` klasöründe kayıt, mobil kontroller, düşman kareleri ve yerleşim için ayrı testler bulunur.

## Proje yapısı

| Klasör | İçerik |
|---|---|
| `game/` | Giriş, menüler, ayarlar, kayıt, ekran/ölçekleme, dil, ses, hikâye sahneleri, satın alma |
| `oyun/` | Oyun motoru: oyuncu, silahlar, düşmanlar ve patronlar, dünya/kamera, efektler, HUD, dokunmatik, test botu |
| `levels/` | 27 bölümün metin haritaları (`bolumN.txt`) ve sahneleri ([biçim](levels/OKU_BENI.txt)) |
| `assets/` | Grafik, ses, müzik, metinler (`assets/dil/`) |
| `addons/` | Bölüm aracı, Android ödeme eklentisi, WebRTC |
| `testler/` | Otomatik testler |
| `araclar/` | Grafik, ses, metin ve mağaza görüntüsü üretim araçları |
| `docs/` | Yayın, sunucu, ağ ve düzenleyici belgeleri; eski notlar `docs/arsiv/` |

Mimari: [oyun/MIMARI.md](oyun/MIMARI.md) · Sürüm geçmişi: [DEGISIKLIKLER.txt](DEGISIKLIKLER.txt) (en yenisi en üstte)

## Yayın

- **Android:** `export_presets.cfg` içinde Play (`com.burak383.ateshatti`) ve satın almanın kapalı olduğu önizleme (`.onizleme`) profilleri.
- **iOS:** Codemagic ile TestFlight hattı ([codemagic.yaml](codemagic.yaml)), ayrıntılar [IOS_YAYIN.md](IOS_YAYIN.md) ve [IOS_KILAVUZ.md](IOS_KILAVUZ.md).
- **Mağaza görüntüleri:** `bash araclar/magaza/magaza_goruntu.sh KLASOR` on anı telefon, iPhone ve iPad ölçülerinde çizer (`DIL_=en` İngilizce). Anlar: [araclar/magaza/anlar.txt](araclar/magaza/anlar.txt).
- **Mağaza metni ve kontrol listesi:** [docs/MAGAZA_SAYFASI.md](docs/MAGAZA_SAYFASI.md), yayın sırası [docs/YAYIN_HAZIRLIK.md](docs/YAYIN_HAZIRLIK.md), veri beyanı [docs/MAGAZA_1190.md](docs/MAGAZA_1190.md), kapalı test [docs/KAPALI_TEST.md](docs/KAPALI_TEST.md).

Sürüm yükseltirken `project.godot`, `game/main.gd` (`SURUM`), `export_presets.cfg` (sürüm adı ve yapı numarası) ve `DEGISIKLIKLER.txt` başı birlikte güncellenir.

## Katkı

Her sürüm `vX.YY` adlı dal veya etikette tutulur, `master` en son onaylanan sürümdür. Değişiklikten önce test botunu en az normal ve zor modda 27 bölüm çalıştırın.

---

*English:* **Line of Fire** is a 2D run-and-gun with giant breakable bosses, 27 levels, a random-run mode, eight heroes and local or online co-op, built with Godot 4.8 for Windows, Android and iOS. Open the project with Godot 4.8, run `godot --headless --path . --import` once, then `godot --path .`.

Yapım: Volkan Türkman ve Burak Tüfekçi. Bu depo özeldir, tüm hakları saklıdır.
