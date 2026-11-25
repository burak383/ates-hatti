# Ateş Hattı denge raporu (v5.37)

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

