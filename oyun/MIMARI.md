# Ateş Hattı v5 motoru (`oyun/`)

Eski kod (`game/`) NES oyununun kare kare mantığını taklit eder: her şey
elle çarpışma kodlarına bakar. v5 motoru aynı oyunu Godot'nun kendi
fizik motoru üzerine yeniden kurar. Bölüm sahneleri (`levels/*.tscn`),
grafikler, sesler ve ayarlar ortaktır; iki motor yan yana çalışır, yeni
motor eşitliğe ulaşınca eski kod silinir.

Deneme: `godot --path . -- --yeni-motor --bolum 1`

## Katmanlar
| klasör | içerik |
|---|---|
| `cekirdek/` | Katman (fizik katmanları), Girdi (tuşlar / bot), Can, Kutular (Area2D), DurumMakinesi |
| `dunya/` | Dunya (bölümü açar, aktörleri doğurur, sırayı tutar), FizikKurucu (karolardan StaticBody2D / Area2D), Kamera |
| `oyuncu/` | Oyuncu (CharacterBody2D, durumlar), OyuncuGorunum (kareler), Tabanca (ateş + ısı) |
| `silah/` | SilahVerisi (bir silahın sayıları), Silahlar (liste), Mermi, DusmanMermisi |
| `dusman/` | Dusman (temel), DusmanKatalogu (bölüm adları -> betikler), düşmanlar |
| `dusman/patron/` | PatronTemel (eski AraPatron), VeriPatronu (veriyle tanımlanan patronlar), PatronParcasi, patron mermileri ve 40 patron |
| `mekanik/` | HareketliZemin (AnimatableBody2D: asansör, kayan platform, bant), Pres, TitrekPlatform, SurprizAlan (gizli can / tuzak / yanlış yol bölgesi; bölüm dosyasında `surpriz:`) |
| `efekt/` | Patlama, UcanYazi |
| `arayuz/` | Gosterge (bölüm içi HUD), EgitimGorevleri, MiniHud (eski geçici gösterge) |
| `bot/` | Bot (test botu), YolHaritasi (A*), Hayalet (oyuncu hareketinin fizik dünyasındaki kopyası), PatronPilotu, Denetci5 (rapor) |

## Fizik katmanları (Katman)
1 ZEMIN, 2 PLATFORM (tek yönlü), 3 SU_ZEMIN, 4 OYUNCU, 5 DUSMAN,
6 OYUNCU_HASAR, 7 DUSMAN_HASAR, 8 OYUNCU_MERMI, 9 DUSMAN_VURUS,
10 SU, 11 MERDIVEN, 12 TOPLANIR.

* Oyuncu mermisi (8) -> düşmanın hedef kutusu (7): `vur(hasar)`
* Oyuncunun hasar kutusu (6) -> düşman gövdesi / mermisi / lav (9): `vur(sebep)`
* Oyuncunun hasar kutusu (6) -> silah kutusu (12): `al(oyuncu)`

## Birimler
Hızlar px/s, ivmeler px/s², süreler saniye (eski oyunun px/kare
değerleri x60). Oyuncunun kökü ayaklarında (görünen zemin çizgisi);
düşmanların kökü eski `pos` ile aynı (ayakta duranların ayağı +15).

## Oynanış iyileştirmeleri
* coyote time 0.1 s, zıplama tamponu 0.12 s
* değişken zıplama: erken bırakılan zıplama alçak kalır (en az 0.1 s sonra)
* eğimler gerçek çokgen: oyuncu ve askerler eğime oturur, kaymaz

## Fazlar
1. çekirdek + oyuncu + silahlar + ilk düşmanlar (bölüm 1 oynanır)
2. kalan sıradan düşmanlar
3. patronlar ve ara patronlar
4. mekanikler (asansör, bant, pres, buz, düşük yerçekimi, tren, titrek platform)
5. HUD, eğitim, ikili oyun, hikâye
6. test botu
7. geçiş, eski kodun silinmesi

## Patronlar
* `PatronTemel`: ekranı kilitler, saldırıları tek tek "!" ile haber verir,
  kare tabanlı (60 Hz) mantık; `pos` = ayak noktası.
* `VeriPatronu`: silahlar (`parca()`), saldırı sırası ve ayarlar veriyle;
  26 patron yalnızca `_kur()` yazar.
* Eski düşman tabanlı patronlar (tank, mech, akbaba, ejder...) `eski_tip`:
  isabeti `vur()` içinde kendi maskeleriyle sınarlar, mermi hedefi bütün
  ekran kadar kaba bir kutudur (mermi her kare yeniden dener).

## Test botu
`--yeni-motor --test-botu [--bolumler 1,2] [--hiz 16]`. Bot bir zıplamayı
önce `Hayalet` üzerinde dener: aynı kapsül, aynı Godot fizik dünyası,
oyuncunun aynı hız kuralları. Oyuncunun hareketi değişirse `Hayalet`
de değişmeli (bot "FİZİK FARKI" sayar). v5 süreyle çalıştığı için
hızlandırma `Engine.time_scale` iledir (bir fizik karesi hep 1/60 s).

## Bölüm geçişi sinematiği (v5.33)
`game/sahne/gecis_sinematik.gd` (GecisSinematik) eski ZaferEkrani + HaritaEkrani yerine
çalışır (`Main.ESKI_GECIS = true` ya da `--eski-gecis` eski yolu açar). Araç, biten
bölüme göre `ARAC_TABLO`dan seçilir: kamyon (kara), tekne (su), havada asılı helikopter +
ip, mekik (yörünge: hedef 10/20/21 ve son bölüm). Karne paneli uçuş sırasında sayarak
dolar; 2 oyuncuda sütunlar `Dunya.oyuncu_ist` sayaçlarından gelir. Müzik: `gecis1` /
`gecis2` (araclar/ses/muzik.py). Araç çizimleri: araclar/grafik/gecis_arac.py
(assets/gecis/), tekne assets/v53/tekne.png. Test: `--gecis N` (N=0: son bölüm), `--iki-oyuncu`.

## Kısa donma (hit-stop, v5.35)
`Dunya.donma(kare, neden, siradan)`: dünya birkaç fizik karesi durur. `Engine.time_scale`
KULLANILMAZ (bot hızlandırması ve sektirmenin yavaş çekimi onu kullanıyor); `aktorler` /
`efektler` `process_mode` ile kapatılır, kare sayacı (`frame`) ve kamera ilerlemez, Parcacik /
HDIsik durur. Donma süresi birikmez (en büyüğü kalır). Uygulanmaz: test botunda (`denetci`),
`time_scale != 1` iken, duraklatmada, AYARLAR > GÖRÜNTÜ VE SES > KISA DONMA kapalıyken.
Donma sırasında basılan tuşlar `Girdi.yakala()` ile tamponlanır, donma bitince ilk karede
"yeni basıldı" görünür. Süreler: sıradan düşman ölümü 2 (art arda ölümler `SIRADAN_ARA` = 10
kare ile seyreltilir), büyük düşman / taret 3, oyuncu vurulması 4, patron parça yıkımı 4,
patron ölümü 9. `--donma-log DOSYA`: her donma için `fizik_karesi,kare,neden`.
Patron ölümü: `PatronTemel._olum_hissi()` (donma + flaş) ve `_zincir_ara()` ile ~1,75 sn
sıklaşan patlama zinciri, sonunda `_son_patlama()` (trauma 1,0 + flaş). Saldırı telegrafı:
`PatronTemel._telegraf_adim()` (son 10 karede ısınma + yalnız görsel titreme + "tık" sesi).

## Koşu / zıplama / nişan animasyonu (v5.36)
Hepsi yalnız çizimdir (`OyuncuGorunum`); fizik, hız, vuruş kutuları değişmez.
* **Ayak kilidi:** koşu 40 kare (bacaklar da RIFE ile gerçek ara karelerle). Oyuncu 60 px/s
  (kare başına 1 px) ilerlediğinden `KosFaz` (oyun/oyuncu/kos_faz.gd, `araclar/grafik/v536/
  kos_faz_uret.py` üretir) her fizik karesi için döngüdeki kareyi seçer: yere basan ayağın kare
  içindeki x'i her fizik karesinde 1 px geri gider, yani dünyaya göre sabit (ölçülen sapma <= 1 px).
  İki temas arası kısa uçuş (4 kare). Döngü 52 fizik karesi. `KosFaz.dx` temas karelerinde
  1 px'lik yatay çizim düzeltmesi verir. Buzda / rüzgârda / teknede hız değişirse kilit bozulur.
* **Zıplama:** 5 bacak aşaması (`_zip_asama`, dikey hıza göre): kalkış, dizler toplanıyor, toplu,
  açılıyor, iniş hazırlığı. Anahtar `pg_zipla[a]_<y|u|f|d|a>_<aşama>_0`.
* **Nişan geçişi:** `_gecis_adim`: koşuda d-n/f-u, ayakta düz-yukarı, havada y-u-f-d-a zincirinde
  değişim 2 fizik karelik ara kareyle yumuşar (yarım kare ya da zincirin ortası); nişan / ateş yönü
  beklemez. Ara kareler: `pg_kos_nu|nd_<i>_0`, `pg_kosa_fu|fd_<i>_0`, `pg_dur_nu[a]_0`,
  `pg_zipla[a]_uf|fd_<aşama>_0`.
* **v5.37:** havada y-u ve d-a ara kareleri de eklendi (`pg_zipla|ziplaa_yu|da_<aşama>_0`): silah
  katmanı döndürülerek (`araclar/grafik/v537/nisan_ara.py`, RIFE yok), `_anahtar` artık dört ara kareyi de kullanır.
  İç mekân arka duvarı (bölüm 11/13/15/18) kenarları `game/arka_kenar.gd` ile kırık kenara çevrilir (yalnız görsel).
* **Üretim** (`araclar/grafik/v536/`): `bacak_uret.py` -> `kosu_uret.py` -> `gecis_uret.py` ->
  `kos_faz_uret.py`; denetim `kare_denetim.py`, ölçüm `ayak_olc.py` / `ayak_iz.py`
  (`ATES_OYUNCU_IZ=DOSYA` ortam değişkeni oyun içi kayıt yazar), görsel `kontak_sayfasi.py`.
