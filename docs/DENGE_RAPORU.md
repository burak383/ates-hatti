# Ateş Hattı denge raporu (v5.53 turu en üstte; v5.37 raporu altta)

## v5.53 ölçüm ve ayar turu (P5)

Veri: `araclar/denge/veri/v553_*.jsonl`. Ölçüm: `EKSTRA="--dusme-sim" araclar/denge/olc.sh SONUC.jsonl NORMAL "1 2 ... 21" TOHUM 16`. NORMAL 2 tohum, KOLAY ve ZOR 1 tohum (ayar sonrası). Bölüm başına tohum gürültüsü büyük (aynı kodla yengeç ölümleri 3,5 ile 12,5 arası oynadı, ara patron süreleri 2-3 kat); bölüm bazlı farklar yalnız belirgin olduğunda anlamlı.

### Yeni araçlar
- `--dusme-sim` (yalnız test botu): botun oyununa dokunmadan DusenEsya'nın düşüreceği kredi / sağlık / kaskı sayar (DusenEsya.sim_say), denge satırında `sim_dusen`. İhtimal, zorluk çarpanı, bölüm sınırı (30) aynı; eşya toplanmış sayılır (üst sınır).
- Bot yengeç için eğilip ateş eder (bot.gd `_yakin_yengec`: önünde 100 px içinde yengeç varsa DOWN + ateş; aynı yengece en çok 400 kare). `--yengec-kapali` eski davranış. Eski bot yengeci hiç vuramıyordu (ayakta ateş üstünden geçiyor).

### Önce / sonra (NORMAL, bölüm başına ortalama ölüm / bunun yengeç ölümü)
A = v5.52 kodu + eski bot; B = yeni bot (eğilip yengeç vurur), ayar yok; C = B + bu turun ayarları.

| Böl. | Ad | A: eski bot ölüm / yengeç | B: yeni bot ölüm / yengeç | C: + ayar ölüm / yengeç | C süre sn | C düşen kredi | C bölüm kredisi |
|---|---|---|---|---|---|---|---|
| 1 | SINIR KARAKOLU | 5.5 / 0.0 | 5.5 / 0.0 | 5.5 / 0.0 | 87 | 62 | 116 |
| 2 | DEMİR FABRİKA | 11.0 / 0.0 | 11.5 / 0.0 | 10.0 / 0.0 | 109 | 45 | 128 |
| 3 | PROJE MAGMA | 4.0 / 0.0 | 4.5 / 0.0 | 4.5 / 0.0 | 123 | 55 | 168 |
| 4 | NEON ŞEHİR | 4.0 / 0.0 | 5.5 / 0.0 | 4.5 / 0.0 | 108 | 60 | 150 |
| 5 | BUZUL ÜSSÜ | 4.0 / 0.0 | 4.0 / 0.0 | 3.0 / 0.0 | 83 | 65 | 160 |
| 6 | ÇÖL RAFİNERİSİ | 5.5 / 0.0 | 4.5 / 0.0 | 6.0 / 0.0 | 102 | 48 | 138 |
| 7 | BATAKLIK ORMANI | 7.5 / 0.0 | 6.5 / 0.0 | 3.5 / 0.0 | 95 | 65 | 173 |
| 8 | NEHİR GEÇİDİ | 6.5 / 0.0 | 9.0 / 0.0 | 6.5 / 0.0 | 150 | 15 | 148 |
| 9 | ZIRHLI TREN | 5.0 / 0.0 | 5.0 / 0.0 | 5.0 / 0.0 | 110 | 60 | 189 |
| 10 | YÖRÜNGE İSTASYONU | 4.0 / 0.0 | 4.0 / 0.0 | 4.0 / 0.0 | 109 | 50 | 210 |
| 11 | MAKİNE ÇEKİRDEĞİ | 8.5 / 0.0 | 4.0 / 0.0 | 9.0 / 0.0 | 126 | 40 | 258 |
| 12 | DÜŞÜŞ BÖLGESİ | 12.5 / 5.0 | 5.5 / 1.0 | 6.0 / 2.0 | 100 | 50 | 180 |
| 13 | KARANTİNA ŞEHRİ | 19.0 / 12.5 | 12.0 / 5.0 | 9.5 / 2.5 | 93 | 68 | 165 |
| 14 | KANALLAR | 2.0 / 0.0 | 1.0 / 0.0 | 1.5 / 0.0 | 73 | 60 | 153 |
| 15 | BATIK ÜS | 5.0 / 0.0 | 4.5 / 0.0 | 4.0 / 0.0 | 100 | 40 | 171 |
| 16 | KOVAN MAĞARASI | 5.5 / 5.0 | 3.5 / 3.5 | 9.5 / 8.0 | 127 | 65 | 176 |
| 17 | YABAN ORMAN | 4.5 / 0.0 | 5.0 / 0.0 | 4.5 / 0.0 | 84 | 48 | 164 |
| 18 | KADİM KALINTI | 16.0 / 10.5 | 11.0 / 4.5 | 16.5 / 11.0 | 131 | 68 | 164 |
| 19 | YÖRÜNGE ASANSÖRÜ | 11.0 / 0.0 | 11.5 / 0.0 | 12.0 / 0.0 | 117 | 52 | 175 |
| 20 | ANA GEMİ | 22.5 / 13.0 | 17.5 / 9.0 | 19.0 / 10.0 | 148 | 40 | 180 |
| 21 | KIZIL KALP | 9.5 / 1.0 | 11.0 / 5.0 | 14.5 / 6.0 | 156 | 58 | 260 |


Toplam ölüm (21 bölüm, NORMAL ortalama): A 173, B 146,5, C 158,5. Yengeç ölümü: A 47, B 28, C 39,5. B ile C arasındaki fark gürültü düzeyinde (aynı kodda L16 yengeç ölümü 3,5 ile 12,5 arası oynadı).

### KOLAY / NORMAL / ZOR, bölüm bazında (ayar sonrası; yeni bot)
KOLAY ve ZOR 1 tohum. Toplam ölüm: KOLAY 39, NORMAL 158,5 (ort.), ZOR 452 (v5.36: 29 / 173 / 597; bot farklı). Süre toplamı: KOLAY 33 dk, NORMAL 39 dk, ZOR 49 dk. Tüm bölümler her zorlukta bitti; ışınlanma yalnız L21 (NORMAL, ZOR, her tohumda 1) ve ZOR L2 (2).

| Böl. | KOLAY sn / ölüm | NORMAL sn / ölüm | ZOR sn / ölüm | ölüm yoğunlaşması (NORMAL, 2 tohum): sebep; en kalabalık 200 px |
|---|---|---|---|---|
| 1 | 79 / 1 | 87 / 5.5 | 92 / 12 | turret 5, zehir_tanki 3; x 2600-2800 (3) |
| 2 | 81 / 1 | 109 / 10.0 | 143 / 30 | soldier 4, sandbag_sniper 4; x 1400-1600 (10) |
| 3 | 103 / 0 | 123 / 4.5 | 153 / 16 | sniper 2, giga_drake 2; x 3800-4000 (4) |
| 4 | 96 / 1 | 108 / 4.5 | 130 / 14 | drone 4, sandbag_sniper 2; x 800-1000 (2) |
| 5 | 79 / 0 | 83 / 3.0 | 97 / 8 | soldier 4, sniper 2; x 800-1000 (2) |
| 6 | 90 / 1 | 102 / 6.0 | 123 / 16 | ara_iki_ayakli 4, boss_kum_solucani 4; x 2200-2400 (4) |
| 7 | 86 / 0 | 95 / 3.5 | 135 / 19 | gaz 5, ara_bataklik_yaratigi 1; x 3000-3200 (3) |
| 8 | 127 / 1 | 150 / 6.5 | 182 / 41 | dusman_botu 5, nehir 3; x 1200-1400 (2) |
| 9 | 91 / 1 | 110 / 5.0 | 130 / 17 | kiris 4, turret 2; x 600-800 (2) |
| 10 | 84 / 0 | 109 / 4.0 | 133 / 14 | top_mermisi 3, ara_savas_gemisi 1; x 2400-2600 (4) |
| 11 | 93 / 0 | 126 / 9.0 | 159 / 23 | dusen 4, boss_demir_zihin 4; x 3800-4000 (9) |
| 12 | 87 / 1 | 100 / 6.0 | 112 / 12 | yengec 4, ara_avci_gemisi 2; x 2000-2200 (4) |
| 13 | 130 / 10 | 93 / 9.5 | 113 / 24 | yengec 5, gaz 4; x 400-600 (3) |
| 14 | 80 / 1 | 73 / 1.5 | 107 / 14 | boss_kum_solucani 2, balik 1; x 3200-3400 (2) |
| 15 | 81 / 0 | 100 / 4.0 | 178 / 34 | ara_kurbaga_kral 3, top_mermisi 2; x 3000-3200 (3) |
| 16 | 107 / 5 | 127 / 9.5 | 167 / 29 | yengec 16, ara_kristal_dev 1; x 3200-3400 (3) |
| 17 | 84 / 2 | 84 / 4.5 | 105 / 15 | gaz 4, ara_dev_salyangoz 3; x 1600-1800 (3) |
| 18 | 98 / 3 | 131 / 16.5 | 145 / 20 | yengec 22, ara_iki_ayakli 4; x 1200-1400 (6) |
| 19 | 117 / 4 | 117 / 12.0 | 176 / 35 | spor 9, ara_ele_gecmis_avci 4; x 1600-1800 (6) |
| 20 | 89 / 2 | 148 / 19.0 | 184 / 40 | yengec 20, ara_kovan_muhafizi 4; x 3000-3200 (11) |
| 21 | 120 / 5 | 156 / 14.5 | 162 / 19 | yengec 12, gaz 6; x 1400-1600 (8) |

Ölümlerin toplandığı yerler ve sebepler:
- **2. perde yengeç zinciri (L12, 13, 16, 18, 20, 21):** NORMAL ölümlerinin büyük payı yengeç; ölümler birbirinden 3-4 sn arayla ve ~150 px arayla (ör. L18 x=970-1540, L20 x=850-1290 ve 1760-2850) dizilir. Yeni botun eğilip ateşi yengeç ölümünü 47'den 28'e indirdi (L13 12,5 -> 5, L12 5 -> 1); yani zincirin büyük kısmı botun yengeci vuramamasıydı, oyun dengesi değil. Yengeç sabitleri değiştirilmedi.
- **L2 (10 ölüm, komşular 4-5):** x 1400-1600'de 10 ölüm (keskin nişancı N x=1552, sandık nişancı, asker R/D çifti x=1696-1728; drone ve sandık nişancı aynı noktada 4-5 kez: bot burada dönüp duruyor). ZOR 30. Taret x=830-870'teki 4 ölüm taretin yerinden değiştirilmesiyle 1'e indi.
- **L11 (9, x 3800-4000):** Demir Zihin patron arenası ve `dusen` (düşüş) ölümleri. **L19 (12):** spor mermisi (9 ölüm). **L20 (19):** yengeç 20/38, geri kalanı Kovan Muhafızı ve kale çekirdeği. **L21 (14,5):** yengeç 12 ve gaz 6.
- **L20 kale çekirdeği (son patron):** NORMAL'de patron süresince ölüm: eski bot 6,5 (2 koşu), yeni bot 4,0 (5 koşu), ayar sonrası 5,6 (9 koşu); süre ortancası 47 / 39 / 32 sn. Ölümler bota göre dönüşümlü: kol darbesi (yagmur), yelpaze, akbaba füzesi, lazer. Düğüm kutusu büyütme + yelpaze tekrarı 3 -> 2 denendi, ölçümde fark görülmedi (gürültü içinde) ve **geri alındı**; patrona dokunulmadı. İnsan denemesi gerek.

### Düşen kredi ekonomisi (--dusme-sim)
Mağaza toplamı: yetenekler 2450 (7 yetenek) + Kamuflaj 600 + Öncü-07 900 = **3950 kredi**. Bota göre (her eşya toplanmış, bot düşmanların büyük kısmını öldürür, yani insana göre üst sınır):

| Zorluk | Bölüm kredisi (21 b.) | Düşen kredi (21 b.) | Toplam | Mağazanın %'si: 4. bölümde / 10. / 14. / 21. |
|---|---|---|---|---|
| KOLAY | 2373 | 1230 | 3603 | %16 / %42 / %60 / %91 |
| NORMAL | 3624 | 1110 | 4734 | %19 / %52 / %78 / %120 |
| ZOR | 4944 | 1020 | 5964 | %26 / %66 / %97 / %151 |

Bölüm başına NORMAL: ~170 bölüm + ~53 düşen kredi (düşen kredi toplamın ~%23'ü; bölümde ara sıra bir sağlık, nadiren kask da düşer). 3-4 bölümde mağazanın %14-19'u dolar, tamamı oyunun sonlarında (insanda daha geç, çünkü bot puanı insanınkinden yüksek) açılır. Hedefe uyduğu için **kredi sabitleri (KREDI_SANS 0,10, KREDI_DEGER 5, BOLUM_SINIRI 30, 500 puana 1 kredi) değiştirilmedi.** KOLAY'da toplam mağazanın %91'i, yani kolay oyunda bile son bölümde dolmaz.

### Yapılan ayarlar
- **L2 taret** (levels/bolum2.txt, tscn yeniden üretildi): zemindeki taret x=960 -> x=1024 (4 kare sağa). Önce: x=830-870 ve 1081'de 4-5 taret ölümü (her koşuda aynı, bot kararlı). Sonra: x=1015'te 1 ölüm; L2 toplam ölüm 11,5 -> 10 (gürültü içinde ama taret ölümleri 8 -> 2).
- **Bataklık Yaratığı** zayıf nokta kutuları: AĞIZ 28x20 -> 36x26, SIRT 22x16 -> 30x22 (merkezler aynı, can aynı). Önce NORMAL ara patron 57 / 29 sn, L7 ölüm 7,5; sonra 16 / 9 sn, L7 ölüm 3,5.
- **Meydan okuma altın süreleri** (game/meydan.gd): patron görevlerinde botun aynı patronu bitirme süresi (NORMAL ortancası 7-23 sn; altın sınırları 3-5 kat gevşekti). Altın / gümüş: Tanka Dokunma 45/75 -> 32/60, Üç Namlu 40/65 -> 30/55, Işık Kılıcı 30/50 -> 22/42, Tüy Bile Değmedi 50/80 -> 36/65, Son Nefes 60/95 -> 45/80 (altında ~%30, gümüşte ~%15 sıkılaştırma; bronz aynı). Fişi Çek (bot 45 sn) ve Yılanın Gözü (ölçüm tutarsız) dokunulmadı. Sabit silahlı görev ölçülmediği için insan denemesi şart.
- **Yapılmayanlar:** yengeç hızı / telgrafı / çıkış ihtimali (bot yengeç vurunca zincir çoğunlukla kayboldu, insan oyuncu eğilip ateş eder; insan testinde hâlâ zincir görülürse ilk telgraf 16 -> 22 kare); L20 kale çekirdeği (ölçülebilir fark yok); kredi sabitleri (hedefte).
- Bot sorunu: ilk yengeç eğilme sürümü (süre sınırsız) L20'de x=1955'te yengece saplanıp 1200 sn tıkandı; aynı yengece 400 kareyle sınırlandı.


---

# Önceki rapor (v5.37)

Ayrıntı, grafikler ve ölüm ısı haritaları: `denge_raporu.html`. Ham veri: `araclar/denge/veri/*.jsonl`.

## Yöntem ve botun sınırları
- `araclar/denge/olc.sh SONUC.jsonl "NORMAL KOLAY ZOR" "1 2 ... 21" TOHUM 16`: her bölüm x zorluk için test botunu (`--test-botu --hiz 16 --zorluk Z --denge-rapor DOSYA`) çalıştırır; bölüm başına bir JSON satırı yazılır (süre, ölüm, vuruş, atış/isabet, kredi, silah kullanımı, patron süreleri ve can eğrisi, ölüm x/y/sebep). Rapor: `araclar/denge/rapor.py`.
- Bot ölünce yeniden doğup devam eder (varsayılan mod; ölümler sayılır, can bitmez). Mağaza yetenekleri ve zırhlı araç kapalı.
- Önceki ölçüm: NORMAL 5 tohum, KOLAY ve ZOR 3 tohum, 21 bölüm; tabloda ortanca. Tohumlar arası gürültü büyük (patron süreleri 2-3 kat oynayabilir).
- Bot insan değildir: sürekli ateş eder, atılma / sektirme / aşırı yükleme kullanmaz, yengeci vuramıyor olabilir, tekne bölümünde nehre düşer, yol bulamayınca 25 sn sonra ışınlanır. Mutlak değerler insana taşınmaz; bölümler arası eğri ve zorluklar arası göreli fark okunmalıdır.
- Tüm 63 hücrede bölüm bitti (3 hücrede 1-2 kez ışınlama).

## Özet tablo (süre sn / ölüm / son patron sn; v5.36, ayar öncesi)
| Böl. | Ad | KOLAY sn/ölüm/son p. | NORMAL sn/ölüm/son p. | ZOR sn/ölüm/son p. |
|---|---|---|---|---|
| 1 | SINIR KARAKOLU | 79 / 1.0 / 10.3 | 81 / 4.0 / 6.5 | 99 / 14.0 / 15.2 |
| 2 | DEMİR FABRİKA | 98 / 2.0 / 8.0 | 117 / 13.0 / 12.8 | 166 / 40.0 / 13.6 |
| 3 | PROJE MAGMA | 151 / 2.0 / 54.9 | 114 / 4.0 / 17.4 | 133 / 13.0 / 34.3 |
| 4 | NEON ŞEHİR | 92 / 0.0 / 6.3 | 106 / 4.0 / 9.3 | 128 / 16.0 / 12.8 |
| 5 | BUZUL ÜSSÜ | 91 / 0.0 / 15.9 | 93 / 4.0 / 9.5 | 102 / 10.0 / 5.7 |
| 6 | ÇÖL RAFİNERİSİ | 87 / 1.0 / 11.7 | 100 / 6.0 / 16.1 | 116 / 14.0 / 16.2 |
| 7 | BATAKLIK ORMANI | 88 / 0.0 / 6.5 | 147 / 8.0 / 18.6 | 197 / 31.0 / 23.8 |
| 8 | NEHİR GEÇİDİ | 151 / 1.0 / 49.9 | 145 / 7.0 / 43.6 | 184 / 39.0 / 83.1 |
| 9 | ZIRHLI TREN | 90 / 2.0 / 10.2 | 99 / 4.0 / 16.5 | 119 / 11.0 / 29.9 |
| 10 | YÖRÜNGE İSTASYONU | 85 / 0.0 / 9.6 | 96 / 4.0 / 10.7 | 119 / 12.0 / 18.5 |
| 11 | MAKİNE ÇEKİRDEĞİ | 87 / 0.0 / 12.7 | 102 / 4.0 / 26.7 | 145 / 18.0 / 45.5 |
| 12 | DÜŞÜŞ BÖLGESİ | 88 / 2.0 / 9.6 | 100 / 6.0 / 15.4 | 141 / 22.0 / 26.5 |
| 13 | KARANTİNA ŞEHRİ | 80 / 3.0 / 7.8 | 96 / 14.0 / 12.5 | 129 / 34.0 / 16.5 |
| 14 | KANALLAR | 72 / 1.0 / 10.0 | 80 / 2.0 / 10.7 | 259 / 55.0 / 28.1 |
| 15 | BATIK ÜS | 81 / 0.0 / 15.5 | 101 / 6.0 / 28.9 | 195 / 40.0 / 102.5 |
| 16 | KOVAN MAĞARASI | 85 / 2.0 / 9.2 | 129 / 16.0 / 20.7 | 153 / 31.0 / 21.0 |
| 17 | YABAN ORMAN | 78 / 2.0 / 7.0 | 95 / 7.0 / 9.7 | 106 / 19.0 / 16.3 |
| 18 | KADİM KALINTI | 98 / 4.0 / 10.0 | 138 / 18.0 / 19.1 | 183 / 44.0 / 36.2 |
| 19 | YÖRÜNGE ASANSÖRÜ | 79 / 2.0 / 14.1 | 118 / 11.0 / 30.3 | 164 / 35.0 / 57.0 |
| 20 | ANA GEMİ | 63 / 1.0 / 4.3 | 123 / 18.0 / 19.9 | 214 / 59.0 / 78.2 |
| 21 | KIZIL KALP | 90 / 3.0 / 16.7 | 118 / 13.0 / 18.9 | 197 / 40.0 / 35.5 |

## Bulgular, ayarlar, öneriler

### Özet bulgular


- **Zorluk basamakları.** Botun toplam ölümü: KOLAY 29, NORMAL 173, ZOR 597 (21 bölüm). KOLAY'dan NORMAL'e bölüm başına ortalama 6,7 kat, NORMAL'den ZOR'a 4,5 kat ölüm. Süre farkı küçük: toplam 32 / 38 / 54 dk. KOLAY ile NORMAL arasında fark var (kolay, bota neredeyse ölüm yaşatmıyor); aykırılık değil.
- **2. perde.** NORMAL'de 12-21. bölümlerin ortalama ölümü 1-11'in 2,0 katı (11,1 ve 5,6), vurulma 1,6 kat; KOLAY 2,4 kat (2,0 ve 0,8), ZOR 1,9 kat. Süre aynı kalıyor. Artışın büyük kısmı **yengeç**: 13, 16, 18, 20. bölümlerde NORMAL ölümlerinin %68-%88 (50/74, 70/80, 60/87, 60/84), 12-21 arası toplamda yarıdan fazlası. Bot yengeçlerden art arda, 3-4 sn arayla (ör. 13. bölüm x=418'den x=1221'e 8 ölüm) ölüyor.
  
Ele geçirilmiş makine yengeç çıkarmasını tamamen kapatınca 13. bölüm 14 -> 8, 18. bölüm 18 -> 11 ölüme düştü; 16 ve 20. bölümler değişmedi (oradaki yengeçler yumurta tareti / bölümün kendi yengeçleri). Yengeç çıkarma ihtimalini yarıya indirmek (0,35 / 0,5 / 0,5) ölümü azaltmadı (16 ve 16): **bu yüzden ayar yapılmadı**, öneri olarak bırakıldı. Bot yengeci vuramıyor olabilir (kısa boylu, bot yatay ateş ediyor); insan oyuncuyla doğrulanmalı.
- **Bölüm 2 tepesi (1. perde).** NORMAL'de 13 ölüm (komşular 4), ZOR'da 40 (komşular 13-16), KOLAY'da 2. Ölümler x=800-1050 (taret mermisi) ve x=1400-1600 (asker, nişancı). Eski sürümde (v5.35) de aynı (11 ölüm); yani yeni değil. Düzen değişikliği gerektirdiği için öneri.
- **Patron süreleri.** NORMAL'de ara patron ortancası 11 sn (en kısa 5,6, en uzun 65), son patron 16,5 sn (6,5 - 44). v5.36 kutu büyümesi (v5.35 ile 3'er tohumluk karşılaştırma) botun patron sürelerini sistemli biçimde değiştirmedi; fark gürültü düzeyinde. En kısa ara patronlar Kristal Dev (13. ve 16. bölüm: NORMAL 5 sn, KOLAY 2-6 sn) ve Dev Salyangoz (17. bölüm: NORMAL 6 sn, KOLAY 2 sn) idi: benzer toplam canlı kardeşlerinin 10-22 sn'sine göre çok kısa. **Ayarlandı.**
- **Bataklık Yaratığı (7. bölüm ara patron)** NORMAL'de 65 sn (öteki ara patronların en uzunu), ZOR'da 93 sn; aynı betik 14. bölümde (Albastı) 12 sn. Aynı can, farklı alan: botun sığdığı yer sorunu olabilir. Zayıf nokta kutuları küçük (28x20, 22x16), görünür gövde kutusu yok. Öneri.
- **KOLAY ve ZOR patron süreleri** canla orantılı değil: KOLAY'da bot silahı koruduğu için (silah_kalir) bazı patronlar çok kısa (16-17-20. bölüm ara patron 2-3 sn), 3. bölüm son patronu KOLAY'da 54 sn / NORMAL'de 17 sn (bot lazerle ağır oynuyor, lazer isabeti %2). ZOR'da bot sürekli ölüp patron süresini uzatıyor (11, 15, 20. bölüm son patron 45-102 sn).
- **Kredi ekonomisi.** Bölüm başına toplanan puan ~38.000-91.000 (ortanca 55.000); kredi puanın %1'i (NORMAL x1,5, ZOR x2) idi: NORMAL'de bölüm başına ~850 kredi, oyun boyu ~17.900 (KOLAY 11.800, ZOR 24.800). Mağazanın tamamı 2450 kredi: NORMAL'de ilk 3 bölümde bitiyordu. Meydan okuma madalya kredisi (40/80/150) bunun yanında önemsizdi. **Ayarlandı** (500 puana 1 kredi).
- **Meydan okuma madalya süreleri.** Patron görevlerinde altın sınırı 30-60 sn; botun aynı patronları bitirme süresi (NORMAL ortancası) 6-26 sn: 1. bölüm son patron 6 sn (altın 45), 2. bölüm 12 sn (altın 40), 4. bölüm 9 sn (altın 50), 21. bölüm 18 sn (altın 60). Bot ortalama bir insandan hızlı olmayabilir ama altın sınırları bota göre 3-7 kat gevşek görünüyor. Görevin sabit silahıyla ölçülmedi, bu yüzden **değiştirilmedi**; insan denemesi gerek. Koşu görevlerinde (kosu1, tipi, sessiz) süre ölçülemedi (bot görevi oynamıyor).
- **8. bölüm (tekne)** tüm zorluklarda 28-48 vuruş (öteki bölümler 3-15): bot nehre tekrar tekrar düşüyor (nehir düşüşü ölümcül değil, kalp alır). Botun tekne mantığının sınırı; denge için kullanılmadı.
- Işınlanma (botun takılıp 25 sn sonra ileri taşınması) yalnız 2. bölüm (KOLAY/ZOR) ve 21. bölüm (ZOR) için 1-2 kez oldu; bölüm süreleri bundan en çok 25-50 sn etkilenir. Tüm 63 hücrede bölüm bitti.


### Yapılan ayarlar (önce / sonra)




- Kristal Dev (13. ve 16. bölüm ara patron) canı: BAŞ 26 -> 42, GÖĞÜS 34 -> 54
  - önce: NORMAL 5 / 5 sn, KOLAY 6 / 2 sn, ZOR 10 / 11 sn
  - sonra: NORMAL 10 / 10 sn, KOLAY 11 / 2 sn, ZOR 15 / 21 sn (5 / 3 tohum ortancası)
- Dev Salyangoz (17. bölüm ara patron) canı: GÖZLER 30 -> 42, AĞIZ 36 -> 50
  - önce: NORMAL 6 sn, KOLAY 2 sn, ZOR 10 sn
  - sonra: NORMAL 8 sn, KOLAY 5 sn, ZOR 15 sn
- Bölüm kredisi: puanın %1'i -> %0,2'si (500 puana 1 kredi; çarpanlar aynı)
  - önce: NORMAL bölüm başına ~850, oyun boyu ~17.900 (mağaza 2450)
  - sonra: NORMAL bölüm başına ~170, oyun boyu ~3.600; KOLAY ~2.400, ZOR ~4.900 (hesap: ölçülen puanlar / 5)


### Önerilen ama yapılmayanlar


- 2. perde yengeç ölüm zincirleri (üstte): insan oyunculuğunda doğrulanınca yengeç hızı (48/87 px/sn) ya da çıkış ihtimali, ya da doğuş korumasının uzaması.
- 2. bölüm 800-1050 ve 1400-1600 x bölgeleri (taret ve nişancı yerleşimi).
- Bataklık Yaratığı zayıf nokta kutuları / 7. bölüm alanı.
- Meydan okuma altın sınırlarının insan denemesiyle sıkılaştırılması.
- Bot iyileştirmeleri: yengeçleri vurmak için eğilip ateş, tekne bölümünde nehir düşüşü, atılma / sektirme kullanımı; ZOR ölçümleri ancak bundan sonra insana yaklaşır.

