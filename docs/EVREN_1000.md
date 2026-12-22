# Ateş Hattı 10.00

## Oyuncu için

Ayarlar → Görüntü ve Ses → Evren satırına dokunun. Bir kez daha dokunmak sıradaki seçeneğe geçer. Seçim cihazda saklanır. İki oyuncu aynı maçta farklı tarzlar seçebilir. Eşleşme için iki tarafın da 10.00 kullanması önerilir.

| Seçenek | Görünüm |
| --- | --- |
| Hikâye | 1–11 ve 16–18 özgün, 12–15 Arşiv, 19–21 Gelecek |
| 8 bit | Tüm bölümlerde sınırlı palet ve belirgin gölge basamakları |
| 16 bit | Tüm bölümlerde özgün çizimler |
| 32 bit | Tüm bölümlerde yönlü zırh ışığı, soğuk gölgeler ve sıcak aydınlık alanlar |

Bunlar piksel sanatı tarzlarıdır. Orijinal animasyon kareleri, ayak sabiti, isabet alanları ve silah noktaları korunur. Sabit görünüm seçimi senaryoyu değiştirmez. Görsel tarzı değiştiren kapı efekti yalnızca Hikâye seçiminde görünür. Işık hassasiyetinde arka planı sakinleştirme seçeneği bu efekti devre dışı bırakır.

## Geliştirme geçmişi

- **8.40** Firebase arkadaşlık, davet ve oda hazırlığı. WebRTC kesilince ücretsiz Cloudflare Worker üzerinden WSS kurtarma. Bağlantı sınırları ve Android şablon kurulumu için [ağ rehberini](AG_840.md) okuyun.
- **8.50** Kızıl ile Mavi'nin iki vuruşluk işareti, Makine Çekirdeği'nden Kızıl Kalp'e uzanan öykü ve Türkçe/İngilizce telsiz metinleri. Telsiz kaynağı ve üreticisi `araclar/metin` altında tutulur.
- **9.00** `game/evren.gdshader` ile dünya renkleri ve `oyun/oyuncu/silah_boya.gdshader` ile kahramanların yüzeyleri. Arayüz ayrı işlenir.
- **9.50** Kalıcı tercih `Ayar.evren_modu`, geçerli bölümdeki sonuç `Ayar.evren`. 12.21 sürümünden beri çevrimiçi oyunda odayı kuranın seçimi iki tarafta da geçerlidir (Yerel.KURALLAR).
- **10.00** Ara sahneler ve portrelerde evren paletleri, geçiş işareti, efekt zamanlaması, ufuk katmanları, zemin ve eğim örneklemesi. Mobil otomatik ekran hızı üç saniyede bir ve uygulamaya dönüşte yeniden kontrol edilir. Fizik saniyede 60 adımda kalır.

## Tekrarlanabilir testler

- Godot 4.8 stable ile projeyi içe aktarın. `godot --headless --path . --script res://testler/evren.gd` dört seçimdeki 21 bölümün eşleşmesini denetler.
- `python testler/hiz.py GODOT_KONSOL_YOLU RAPOR_KLASORU` aynı koşu, zıplama, ateş ve atılma komutlarını 30, 60, 90, 120 ve 144 sabit FPS'de çalıştırır. Grafik ekranı gerekir. Konum, durum, yer teması ve kamera için 190 satır karşılaştırılır. Ara kareler yüzünden PNG dosyalarının birebir aynı olması beklenmez.
- Aynı bölümü sabit stillerle karşılaştırmak için editör yürütücüsüne `-- --bolum 1 --evren 8` verin. 16 ve 32 de desteklenir. Bu test seçeneği kayıtlı tercihi değiştirmez.
- 10.00 Windows testlerinde dört oynanış modunda toplam 84 bölüm koşusu, 89 ortak kontrol, beş mobil yerleşimde 569 kontrol, dokuz mod ve beş kayıt senaryosu geçti. İki Windows istemcisinde canlı arkadaşlık, davet, WebRTC bağlantısını kesme, WSS ile aynı oyuna dönüş ve tekrar oynama denendi.
- Windows paketinin 1 → 12 → 19 denemesinde Kaf Kapısı önünde aynı noktada üç ölüm görüldü. Kolay ve normal modların tek oyuncu taret salvosu kısaltıldı. Aynı sıra, ardından bütün bölüm matrisi tekrarlandı. Son sayımda hata, uyarı ve zorunlu ışınlanma sıfırdı. Bot ölümü kaydedip devam ettiği için bu sonuç oyuncunun hiç ölmeyeceği anlamına gelmez.
- Android emülatöründe üç stil arasında geçiş, 32 bit seçiminin kaydı, davet bağlantısıyla soğuk açılış ve Windows istemcisiyle aynı oyunda hareket doğrulandı. iOS Xcode projesi Windows üzerinde dışa aktarıldı. Bu, imzalı uygulama testi değildir.
- Bu sonuçlar telefonun kaç FPS üreteceğini ölçmez. Fiziksel iPhone ve Android'de ısınma, ekran hızının değişmesi, arka plana geçiş ve farklı operatörler ayrıca sınanmalıdır. iOS derleme ve imzalama için macOS ve Xcode gerekir.
