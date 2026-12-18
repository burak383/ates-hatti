# Ateş Hattı 10.00

Kızıl ile Mavi'nin telsizinden iki kısa vuruş duyuluyor. Aynı işaretin izini üç evrende takip edin. Godot 4.8 ile geliştirilen bu koş-ve-vur oyununda 21 bölüm, iki perde, çok evreli patronlar ve iki kişilik eşli oyun var.

![Android önizlemesinde çevrimiçi iki oyuncu](docs/gorsel/v10_AndroidHareket10.png)

**Ayarlar → Görüntü ve Ses → Evren** menüsünde Hikâye seçiliyken 12–15. bölümler Arşiv, 19–21. bölümler Gelecek görünümüne geçer. Dilerseniz üç tarzdan birini bütün bölümlerde kullanın. Arkadaşınız kendi cihazında farklı bir tarz seçebilir.

| 8 bit | 16 bit | 32 bit |
| --- | --- | --- |
| ![Arşiv](docs/gorsel/v10_Evren8.png) | ![Özgün](docs/gorsel/v10_Evren16.png) | ![Gelecek](docs/gorsel/v10_Evren32.png) |

**Ağ Oyunu → Çevrimiçi** ekranında arkadaş kodunu paylaşın. İstek kabul edilince Arkadaşlarım üzerinden davet edin. Davetler oyun içindedir. WebRTC bağlantısı kurulamazsa ücretsiz Cloudflare Worker aktarımı denenir. [Ağ ve Android kurulum rehberi](docs/AG_840.md) · [Evrenler ve testler](docs/EVREN_1000.md)

## Oyun

1. perdede, kontrolden çıkan yapay zekâ **Demir Zihin**'in makine ordusuyla, 2. perdede uzaydan gelen **Kovan**'ın istilasıyla savaşırsın.

| Perde | Bölümler |
|---|---|
| 1. Perde | 1 Sınır Karakolu · 2 Demir Fabrika · 3 Proje Magma · 4 Neon Şehir · 5 Buzul Üssü · 6 Çöl Rafinerisi · 7 Bataklık Ormanı · 8 Nehir Geçidi · 9 Zırhlı Tren · 10 Yörünge İstasyonu · 11 Makine Çekirdeği |
| 2. Perde | 12 Düşüş Bölgesi · 13 Karantina Şehri · 14 Kanallar · 15 Batık Üs · 16 Kovan Mağarası · 17 Yaban Orman · 18 Kadim Kalıntı · 19 Yörünge Asansörü · 20 Ana Gemi · 21 Kızıl Kalp |

**Öne çıkanlar**
- Sekiz yöne nişan, mermiye atılıp geri sektirme, aşırı güç ve kontrollü soğutma, silah seviyeleri
- Farklı özel saldırıları olan kahramanlar ve renk varyantları
- Üç evreli patronlar, ara patronlar, araç ve kargo takip bölümleri
- Hikâye, Arcade ve Meydan Okuma modları, günlük/haftalık hedefler, Yeni Oyun+
- İki kişilik oyunda düşen arkadaşını kurtarma
- Telsiz konuşmalı hikâye, 41 hikâye paneli, 50'den fazla başarım
- Türkçe ve İngilizce

**Kontroller**
- Oyun kolu (Xbox, PlayStation, Switch; tuş simgeleri bağlı kola göre değişir), klavye ve dokunmatik
- Dokunmatikte sabit veya kayan yön kolu, düzenlenebilir tuşlar, solak düzeni, hazır ayarlar
- Görüntü kalitesi DÜŞÜK / ORTA / YÜKSEK, ekran hızı OTOMATİK / 60 / 90 / 120 Hz
- Işık hassasiyeti seçenekleri, FPS göstergesi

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
| `levels/` | 21 bölümün metin haritaları (`bolumN.txt`) ve sahneleri ([biçim](levels/OKU_BENI.txt)) |
| `assets/` | Grafik, ses, müzik, metinler (`assets/dil/`) |
| `addons/` | Bölüm aracı ve Android ödeme eklentisi |
| `testler/` | Otomatik testler |
| `araclar/` | Grafik, ses, metin ve mağaza görüntüsü üretim araçları |
| `docs/` | Planlar, raporlar, devir notları |

Mimari: [oyun/MIMARI.md](oyun/MIMARI.md) · Sürüm geçmişi: [DEGISIKLIKLER.txt](DEGISIKLIKLER.txt) (en yenisi en üstte) · [Güncel devir notu](docs/EVREN_1000.md)

## Yayın

- **Android:** `export_presets.cfg` içinde Play (`com.burak383.ateshatti`) ve satın almanın kapalı olduğu önizleme (`.onizleme`) profilleri.
- **iOS:** Codemagic ile TestFlight hattı ([codemagic.yaml](codemagic.yaml)), ayrıntılar [IOS_YAYIN.md](IOS_YAYIN.md) ve [IOS_KILAVUZ.md](IOS_KILAVUZ.md).
- **Mağaza metni ve kontrol listesi:** [docs/MAGAZA_700.md](docs/MAGAZA_700.md).

Sürüm yükseltirken `project.godot`, `game/main.gd` (`SURUM`), `export_presets.cfg` (sürüm adı ve yapı numarası) ve `DEGISIKLIKLER.txt` başı birlikte güncellenir.

## Katkı

Her sürüm `vX.YY` adlı dal veya etikette tutulur, `master` en son onaylanan sürümdür. Değişiklikten önce test botunu en az normal ve zor modda 21 bölüm çalıştırın.

---

*English:* **Ateş Hattı** ("Line of Fire") is a pixel-art run-and-gun with three visual styles, 21 stages, multi-phase bosses and 1–2 player co-op, built with Godot 4.8 for Windows, Android and iOS. Open the project with Godot 4.8, run `godot --headless --path . --import` once, then `godot --path .`. The game is in Turkish and English.

Bu depo özeldir, tüm hakları saklıdır.
