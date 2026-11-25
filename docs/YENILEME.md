# Grafik yenileme (v5.7 – v5.18)

Bu dosya, Stable Diffusion (SD) ile yapılan grafik yenilemesinin durumunu
tutar: ne yenilendi, ne kaldı, neden bazıları bilerek eski bırakıldı.
Bütün yenileme bitince **TEMIZLIK.md**'deki adımlarla kod temize çekilecek.

Araçların nasıl kullanılacağı: `araclar/grafik/sd/OKU_BENI.md`.

---

## Durum özeti

| Alan | Durum |
|---|---|
| Patronlar ve ara patronlar | 30 patronun 29'u yeni (Zehir Tankı bilerek eski) |
| Yürüyen patron animasyonu | Kesme kukla (kollar, bacaklar, gövde eklemden döner) |
| Normal düşmanlar | Bilerek eski (aşağıya bakın) |
| Arka planlar | 21 bölümün 19'u yeni; eski kalanlar 2 ve 4 (aşağıya bakın) |
| Küçük objeler (varil, kütük, mayın...) | Bilerek eski |

---

## Patronlar

Her patron betiğinde `var yeni := ResourceLoader.exists(...)` ile yeni
çizim aranır, yoksa eski çizime dönülür. Yeni şeritler `assets/v57/patron/`
altında; atlas karelerinin yerine geçenler `assets/v57/sprite/` altında.

### Şerit (Serit) kullanan patronlar

| Bölüm | Patron | Betik | Sürüm | Not |
|---|---|---|---|---|
| 5 | Buzul Tankı | boss_buzul_tanki.gd | v5.7 | |
| 7 | Biyo-Çekirdek | boss_biyo_cekirdek.gd | v5.8 | |
| 7, 14 | Bataklık Yaratığı / Albastı | ara_bataklik_yaratigi.gd | v5.10–11 | Albastı aynı çizimin soluk renklisi |
| 5 | Kar Mekaniği | ara_kar_mekanigi.gd | v5.10–11 | Kukla; tek robotun buz beyazı hali |
| 6, 18 | İki Ayaklı | ara_iki_ayakli.gd | v5.10–11 | Kukla |
| 8 | Zırhlı Hücumbotu | boss_hucumbotu.gd | v5.7 | |
| 9 | Lokomotif | boss_lokomotif.gd | v5.7 | |
| 9, 10, 12 | Savaş Gemisi, Avcı Gemisi | ara_savas_gemisi.gd, ara_avci_gemisi.gd | v5.7 | |
| 10 | Yörünge Lazeri | boss_yorunge_lazeri.gd | v5.8 | |
| 11 | Demir Zihin | boss_demir_zihin.gd | v5.9 | Hasarlı hali de yeni |
| 11, 21 | Son Muhafız | ara_son_muhafiz.gd | v5.10–11 | Kukla; kara-kızıl |
| 12 | Tohum Kovanı | boss_tohum_kovani.gd | v5.10 | |
| 13, 16 | Karakoncolos | ara_kristal_dev.gd | v5.10–11 | Kukla |
| 13 | Yürüyen Kovan | boss_yuruyen_kovan.gd | v5.10–11 | Kukla |
| 15 | Su Anası | boss_derin_kraken.gd | v5.9 | |
| 15 | Kurbağa Kral | ara_kurbaga_kral.gd | v5.10–11 | Kukla; zıpkın elle çizildi |
| 16 | Ana Yengeç | boss_ana_yengec.gd | v5.10 | |
| 17 | Arçura | boss_orman_ruhu.gd | v5.10 | |
| 17 | Dev Salyangoz | ara_dev_salyangoz.gd | v5.10 | |
| 18 | Tepegöz | boss_kadim_bekci.gd | v5.10–11 | Kukla |
| 19 | Kaf Kapısı | boss_asansor_kapisi.gd | v5.10 | Taretler `taret_ciz.py` ile eklendi |
| 19 | Ele Geçmiş Avcı | ara_ele_gecmis_avci.gd | v5.8 | |
| 20 | Kovan Çekirdeği | boss_kovan_cekirdegi.gd | v5.10 | |
| 20 | Kovan Muhafızı | ara_kovan_muhafizi.gd | v5.10–11 | Kukla; kara-mor |
| 21 | Kovan Zihni | boss_kovan_zihni.gd | v5.9 | Hasarlı hali de yeni |

### Atlas karesi (Sprites) kullanan patronlar

`game/sprites.gd` içindeki `Sprites.ust` katmanı, `assets/v57/sprite/<anahtar>.png`
varsa atlas karesi yerine onu gösterir (çapalar `capalar.json`'da).

| Bölüm | Patron | Anahtarlar | Sürüm |
|---|---|---|---|
| 2 | Çelik Dev | `mech_*` (yürüme, ezme, çömelme, zıplama, enkaz; `_t/_r/_tr` kırık halleri) | v5.13 |
| 3 | Giga-Drake | `drake_duvar*`, `drake_bas_*`, `drake_govde_*`, `drake_kuyruk_*` | v5.13 |
| 4 | Kara Akbaba | `akbaba_govde_*`; `akbaba_pervane_*` ve `akbaba_kuyruk_*` yalnız kaydırıldı | v5.12 |
| 6 | Kum Solucanı | `solucan_*` | v5.12 |
| 14 | Şahmeran | `sahmeran_*` | v5.12 |

Çelik Dev'in kol topu ve roket kutusu eski çizimden alındı (vuruş kutuları
o noktalara bağlı). Giga-Drake duvarında çekirdek yuvası, roket bataryası
ve piston eski duvardan korundu.

### Bilerek eski bırakılan

- **Zehir Tankı (1. bölüm):** CraftPix'in 20'den fazla elle çizilmiş
  animasyon şeridi var (namlu açıları, gaz, pilot, kırık halleri). SD
  denemesi daha iyi bir sonuç vermedi; değiştirmek kötüleştirir.

---

## Normal düşmanlar: bilerek eski

Askerler, uçan askerler, yaratıklar hazır paketlerden gelen, 8–11 karelik
animasyonlu kaliteli piksel çizimler. SD tutarlı animasyon kareleri
üretemiyor; 30 piksellik karakterde kukla yöntemi de kaba kalıyor.

Gerçek eksik: 8 asker setinin çoğu aynı askerin renk değişikliği.
İleride denenebilir: SD tasarımını mevcut animasyon karelerine giydirerek
bazı bölümlere kendine özgü düşman (önce tek setle deneme).

---

## Arka planlar

Araç: `araclar/grafik/sd/arkaplan.py` (bant kesme, küçültme, renk azaltma,
dikişsiz yatay tekrar, saydam katmanlarda zemin silme). Dosyalar yerinde
değiştirilir, aynı boyutta tutulur; eskiler `<tema>/bg/eski/` klasörüne
alınır.

| Bölüm | Tema | Durum |
|---|---|---|
| 1 Sınır Karakolu | `assets/bg` | ✅ Yeni (v5.14): gün batımı göğü, karlı dağlar, çam ormanı |
| 2 Demir Fabrika | `assets/demir` | ❌ Denendi, geri alındı: kapalı alan, arka plan yalnız ince şeritte görünüyor |
| 5 Buzul Üssü | `assets/buzul` | ✅ Yeni (v5.16): kuzey ışıkları, karlı dağ, çamlar, pist üssü |
| 6 Çöl Rafinerisi | `assets/col` | ✅ Yeni (v5.16): gün batımı, mesalar, rafineri (depo iç mekânı eski) |
| 7 Bataklık Ormanı, 8 Nehir Geçidi | `assets/orman` | ✅ Yeni (v5.16): sisli orman, bataklık, harabeler (laboratuvar eski) |
| 9 Zırhlı Tren | `assets/tren` | ✅ Yeni gök (v5.16); tepe, direk, ray eski |
| 12 Düşüş Bölgesi | `assets/dusus` | ✅ Yeni (v5.16) |
| 13 Karantina Şehri | `assets/karantina` | ✅ Yeni (v5.16) |
| 17 Yaban Orman | `assets/yaban` | ✅ Yeni (v5.16) |
| 18 Kadim Kalıntı | `assets/kalinti` | ✅ Yeni (v5.16) |
| 3 Proje Magma | `assets/magma` | ✅ Reaktör duvarı yeni (v5.17); kanyon ve şaft eski (iyi) |
| 10 Yörünge İstasyonu | `assets/uzay` | ✅ İç koridor yeni (v5.17); dış uzay ve çekirdek eski (iyi) |
| 11 Makine Çekirdeği | `assets/cekirdek` | ✅ Koridor yeni (v5.17); iniş ve çekirdek eski |
| 14 Kanallar | `assets/kanal` | ✅ Yeni duvar (v5.17) |
| 15 Batık Üs | `assets/batik` | ✅ Yeni (v5.17) |
| 16 Kovan Mağarası | `assets/magara` | ✅ Yeni (v5.17) |
| 19 Yörünge Asansörü | `assets/asansor` | ✅ Yeni gök (v5.17) |
| 20 Ana Gemi | `assets/anagemi` | ✅ Yeni duvar (v5.17) |
| 4 Neon Şehir | `assets/neon` | Bilerek eski: hazır paket, iyi görünüyor |
| 21 Kızıl Kalp | `assets/kalp` | ✅ Yeni duvar (v5.18): et mağarası. İstemde "heart" kullanma (kart kalbi çiziyor) |

Ders: arka plan yenilemesi yalnız göğün büyük kısmının göründüğü açık hava
bölümlerinde işe yarıyor. Her bölüm için önce oyun içi ekran görüntüsü
alınıp arka planın ne kadar göründüğüne bakılmalı.

---

## Sürümler

| Sürüm | İçerik |
|---|---|
| v5.7 | Hücumbotu, Buzul Tankı, Lokomotif, Savaş/Avcı Gemisi, düşman botları |
| v5.8 | Biyo-Çekirdek, Yörünge Lazeri, Ele Geçmiş Avcı |
| v5.9 | Demir Zihin, Kovan Zihni, Su Anası; ölüm şeritleri |
| v5.10 | Kalan bütün Serit patronları, yürüyenler (tek resim) |
| v5.11 | Yürüyenlere kukla animasyonu |
| v5.12 | Kara Akbaba, Kum Solucanı, Şahmeran; `Sprites.ust` katmanı |
| v5.13 | Çelik Dev, Giga-Drake |
| v5.14 | 1. bölüm arka planı |
| v5.15 | Sürpriz alanları (grafik değil) |
| v5.16 | 5, 6, 7, 8, 9, 12, 13, 17, 18. bölüm arka planları (`arkaplan_v516.py`) |
| v5.17 | 3, 10, 11, 14, 15, 16, 19, 20. bölüm iç mekân arka planları |
| v5.18 | 21. bölüm arka planı |
