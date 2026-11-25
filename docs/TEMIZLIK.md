# Yenileme sonrası kod temizliği

Bütün grafik yenilemesi bittiğinde (bkz. **YENILEME.md**) bu liste
uygulanacak. Şu an **uygulanmıyor**: eski çizimler yedek ve geri dönüş
yolu olarak duruyor.

Her adımdan önce `/home/claude/yedekle.sh "açıklama"` ile yedek alınacak;
sonunda bütün bölümlerde test botu çalıştırılacak.

---

## 1. Patron betiklerindeki "yeni / eski" çatalları

26 patron betiğinde şu kalıp var:

```gdscript
var yeni := ResourceLoader.exists("res://assets/v57/patron/X/Idle.png")
serit = Serit.new("res://assets/v57/patron/X" if yeni else "res://assets/vNN/patron/X", ...)
...
var top: PatronParcasi = parca(...yeni kutu...) if yeni \
	else parca(...eski kutu...)
```

Yapılacak:
- `yeni` değişkenini ve `else` dallarını sil, yalnız yeni yolları, kutuları
  ve `govde` değerlerini bırak.
- "v5.x: Stable Diffusion ile çizildi ... yoksa eski hali" yorumlarını
  sadeleştir (kaynağı göstersin, geri dönüşten bahsetmesin).
- `lock_screen_x` gibi `(a if yeni else b)` ifadelerini tek değere indir.

Betikler: ara_avci_gemisi, ara_bataklik_yaratigi, ara_dev_salyangoz,
ara_ele_gecmis_avci, ara_iki_ayakli, ara_kar_mekanigi, ara_kovan_muhafizi,
ara_kristal_dev, ara_kurbaga_kral, ara_savas_gemisi, ara_son_muhafiz,
boss_ana_yengec, boss_asansor_kapisi, boss_biyo_cekirdek, boss_buzul_tanki,
boss_demir_zihin, boss_derin_kraken, boss_hucumbotu, boss_kadim_bekci,
boss_kovan_cekirdegi, boss_kovan_zihni, boss_lokomotif, boss_orman_ruhu,
boss_tohum_kovani, boss_yorunge_lazeri, boss_yuruyen_kovan
(hepsi `oyun/dusman/patron/` altında).

Kontrol: `grep -n "yeni" oyun/dusman/patron/*.gd` boş dönmeli.

## 2. Kullanılmayan eski patron çizimleri

1. adımdan sonra artık hiçbir betik bunlara bakmayacak:

- `assets/v2/patron/` (Demir Zihin, Yörünge Lazeri, Biyo-Çekirdek, mekanik, iki ayaklı, bataklık...)
- `assets/v35/patron/` (Kovan ailesi, salyangoz, yengeç, kurbağa, avcı...)
- `assets/v40/patron/` (Kaf Kapısı, Su Anası, Arçura, Karakoncolos, Tepegöz, Albastı)
- `assets/v53/patron/` (Hücumbotu)

Silmeden önce `grep -rn "v2/patron\|v35/patron\|v40/patron\|v53/patron"`
ile hiçbir `.gd`, `.tscn`, `.tres` başvurusu kalmadığını doğrula.
**Dikkat:** `assets/craftpix/tank` Zehir Tankı'nda kullanılıyor, silinmeyecek.

## 3. Atlas ile `Sprites.ust` katmanı

Şimdilik iki seçenek var, karar temizlik sırasında verilecek:

- **A (önerilen):** `assets/v57/sprite/*.png` karelerini `assets/sprites.png`
  atlasına göm (atlas üreten aracı güncelle), `sprites.json`'daki
  koordinat ve çapaları yenile. Sonra `game/sprites.gd`'deki `ust`
  katmanını, `_ust_yukle()`'yi ve `oyun/dusman/patron/parca.gd`'deki
  `parlat_atlas` içindeki `ust` dalını sil.
- **B:** Katmanı kalıcı bırak ama adını ve yorumunu "geçici" olmaktan çıkar.

Atlastaki artık kullanılmayan eski kareler (eski `mech_*`, `drake_*`,
`akbaba_govde_*`, `solucan_*`, `sahmeran_*`) A seçeneğinde zaten
üzerine yazılmış olur.

## 4. Arka plan yedekleri

- `assets/<tema>/bg/eski/` klasörleri (şu an yalnız `assets/bg/eski`)
  silinecek.
- `araclar/grafik/sd/arkaplan.py` içindeki `bolum2()` (denenip
  kullanılmayan) silinecek ya da "denendi" notuyla bırakılacak.

## 5. Araçlar (araclar/grafik)

- **SD hattı kalıcı:** `araclar/grafik/sd/` (sd_isle, serit_yap,
  atlas_ust, arkaplan, taret_ciz).
- **Tur betikleri** (`tur_v59.py`, `tur_v510.py`, `yuruyenler_v511.py`):
  hangi kaynak görselden hangi şeridin çıktığını gösterdikleri için
  değerli. Tek bir `patronlar.py` altında birleştirilip yeniden üretilebilir
  bir tarif haline getirilecek.
- **Eski kodla çizim betikleri** (`araclar/grafik/` kökündeki boss.py,
  boss2.py, drake.py, akbaba.py, dusmanlar*.py, anadolu_v40.py, cevre_v40.py,
  arkaplan_*.py vb.): yerine SD çizimi gelen her şey için artık
  kullanılmıyor. Hâlâ bir şey üreten var mı tek tek bakılacak (normal
  düşmanlar, küçük objeler, arka planlar); üretmeyenler `araclar/grafik/eski/`
  altına taşınacak ya da silinecek.
- `__pycache__` klasörleri silinecek.

## 6. Kaynak görseller

- `araclar/grafik/sd/kaynak/` (yaklaşık 88 MB, 190'a yakın SD çıktısı):
  yalnız kullanılanlar kalacak (tur betiklerinde adı geçenler). Kullanılmayan
  denemeler silinecek. Paketleme betiği bu klasörü Windows paketine almıyor;
  yine de proje zip'ini şişiriyor.
- `.png.import` dosyaları: kaynak klasöründeki görsellerin Godot'ya
  aktarılmasına gerek yok; klasöre `.gdignore` konulacak.

## 7. Sürüm notları ve belgeler

- `DEGISIKLIKLER.txt` v5.7–v5.14 girdileri tek bir "Grafik yenilemesi"
  başlığında özetlenebilir.
- `KAYNAKLAR.txt`'e SDXL ve Pixel Art XL LoRA lisansları eklenecek
  (ticari kullanıma izin veren model seçildi; Pixel Art Diffusion XL
  kullanılmadı).
- Bu dosya ve YENILEME.md temizlik bitince güncellenecek ya da arşive
  alınacak.

## 8. Son kontrol

1. `godot --headless --path . --import`
2. Bütün bölümler: `--test-botu --bolumler 1,...,21 --hiz 16`
3. Her patronun ekran görüntüsü
4. Sürüm numarası, DEGISIKLIKLER girdisi, paket
