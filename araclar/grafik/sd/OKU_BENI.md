# SD çizim hattı

Stable Diffusion çıktısını oyuna hazır piksel çizime çeviren araçlar.
Genel durum: **docs/arsiv/YENILEME.md**. Temizlik planı: **docs/arsiv/TEMIZLIK.md**.

## Üretim (ev bilgisayarı)

- Stability Matrix → ComfyUI, Inference sekmesi
- Model: SDXL base 1.0 + LoRA `<lora:pixel-art-xl-v1.1:1>`
- Boyut: patronlar 1024×1024, arka planlar 1344×768
- İstemlerde `:` kullanılmaz (LoRA sözdizimiyle karışıyor)
- Patron istemi kalıbı: `pixel art, <konu>, side view facing right, full body,
  plain white background, game sprite, metal slug style`
- Çıktılar: `D:\StabilityMatrix-win-x64\Data\Images\Inference`
- Beğenilenler `kaynak/` klasörüne kopyalanır (adı SD tohum numarasıyla)

## Araçlar

| Dosya | Görev |
|---|---|
| `sd_isle.py` | Zemin silme (kenardan taşma ile), kırpma, BOX küçültme, renk azaltma, dış çizgi |
| `serit_yap.py` | Tek resimden Idle/Walk/Attack/Death şeritleri (`serit_yap`); hasarlı hal (`hasar_yap`), karartma, göz parlatma; yürüyenler için kesme kukla (`kukla_serit`); renk değiştirme (`renklendir`); parça kutularını çizme (`kutulari_ciz`) |
| `atlas_ust.py` | `assets/v57/sprite/` atlas üst katmanı kareleri ve `capalar.json` (akbaba, solucan, şahmeran, drake, çelik dev) |
| `arkaplan.py` | Paralaks katmanları: bant kesme, dikişsiz tekrar, saydam katmanda zemin ve kapalı boşluk silme |
| `taret_ciz.py` | Kaf Kapısı taretleri |
| `tur_v59.py`, `tur_v510.py`, `yuruyenler_v511.py` | Hangi kaynak görselden hangi patronun, hangi ölçek ve kutularla üretildiğinin tarifi |
| `ara_v531.py` | Bölüm 1-4 ara patronları (Kaya, Tırpan, Demir Komiser, Ağır Muhafız): kaynak, boy, çerçeve, parça kutuları, hasarlı haller ve `iskelet.json` (kemik + hareket tabloları) üretir |

## Yeni bir patron eklemek

1. SD'de üret, `kaynak/`a koy.
2. İlgili tur betiğine giriş ekle (kaynak, hedef yükseklik, çapa, uçan/sabit).
3. Betiği çalıştır → `assets/v57/patron/<ad>/Idle|Walk|Attack|Death.png`.
4. `kutulari_ciz` ile parça kutularını resim üzerinde kontrol et.
5. Patron betiğinde `yeni` dalına yol, `parca(...)` kutuları ve `govde` yaz.
6. `godot --headless --path . --import`, ardından test botu ve ekran görüntüsü.

## Dersler

- Gri/koyu yaratıklarda `golgeli=False` (yoksa gövde de silinir).
- Yapının içinde kalan beyaz boşluklar: 400 pikselden büyük kapalı zemin
  parçaları ayrıca silinir.
- Kukla animasyonda `orta` bacak arasındaki boşluğa konmalı; kol pikseli
  bacağa karışıyorsa `el_alt` kullan; saldırı açısı 15°'yi geçerse kare dışına taşar.
- Kararlı çizim için düşük açıklı istem; SD tutarlı çok kareli animasyon
  üretemiyor, animasyon kod tarafında yapılır.
