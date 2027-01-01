# Devralma notu • 6.00 / yapı 41

Son tamamlanan iş sekiz sürümün ayrı dallarda test edilip GitHub’a yüklenmesidir. Yeni sürüm numarası henüz belirlenmedi.

| Sürüm | Tamamlanan iş |
|---|---|
| [5.66](https://github.com/vturkman/ates-hatti/commit/9e675bd8b650ea513ac07009257cf2636bd2f3eb) |  Seri koşu, serbest nişan, destekli ateş ve dokunmatik geri bildirim |
| [5.67](https://github.com/vturkman/ates-hatti/commit/fcbf7ca4d374b31cc8f35f069f9b0113926ef32d) |  Aşırı güç, kontrollü soğutma, silah seviyeleri ve patlama etkileri |
| [5.68](https://github.com/vturkman/ates-hatti/commit/a75088a60f81eac1e9fa8cebfa7cb74dacc2e2a2) |  Koşuda ağırlık aktarımı, omuz tepkisi, iniş, dönüş ve düşman atış pozları |
| [5.69](https://github.com/vturkman/ates-hatti/commit/5a726305869fae8c8926e295461be5baa91e40ff) |  Siper kilitleri, açılır köprüler, çevre detayları, patlama ışığı ve temas gölgeleri |
| [5.70](https://github.com/vturkman/ates-hatti/commit/ff83ed50cac2da052dc4f8b89418e93ad622967d) |  Dönüşümlü salvo, yakın mesafede bomba engeli ve taktik geri çekilme |
| [5.71](https://github.com/vturkman/ates-hatti/commit/766ecc93dd7679e499200d99ad9c6c7ac88ec382) |  Savaşta kapanan istihbarat kartı, hedef işareti, evre efektleri ve Giga Drake dengesi |
| [5.72](https://github.com/vturkman/ates-hatti/commit/dae86eb15934d5f627935fd6eefdcaa4b6b14504) |  Sektirme ve soğutmayla açılan beş karakter yeteneği ve bekleme göstergesi |
| [6.00](https://github.com/vturkman/ates-hatti/commit/5ddea419f6184a91a2e961f08e13a26d117e8503) |  Dokunmatik nişan izi, yön kararlılığı, iki dilde ipuçları ve bölüm sonu dengesi |

## Bir değişikliğe nereden başlanır?

- Dokunmatik sürükleme, merkez eşiği ve tuşlar için `oyun/arayuz/dokunmatik.gd`. Serbest ve destekli nişanı `oyun/oyuncu/tabanca.gd` ile birlikte kontrol et. Eşik dışarı doğru %33, merkeze dönüşte %20. Koşu hızı 88, klasik 60.
- Hareket, sektirme ve beş saniye beklemeli beceriler için `oyun/oyuncu/oyuncu.gd` içinde taktik(). Mavi ısıyı ve havada atılmayı yeniler, Kamuflaj korunur, Mor takıma kalkan verir, Öncü ek atılır, Kızıl aşırı güç kazanır. Seçim açıklamaları game/baslik.gd içinde.
- Pozlar için oyun/oyuncu/oyuncu_gorunum.gd ve oyun/dusman/asker.gd. Düşmanların birbirine, sandığa ve bombacıya yakınlığını testler/yerlesim.gd ile denetle. Yakın salvo ve bomba aralığı oyun/dunya/dunya.gd içindeki ates_sirasi() ile yönetilir.
- Siper kilidi ve kısa köprü için oyun/mekanik/kirilir_siper.gd ve oyun/dunya/ust_gecit.gd. Üç isabette kilit kırılır. Geçit yalnızca uygun zeminde açılır.
- Haritalar levels/ altında. 3. bölüm şaftı, Giga Drake'in kolay mod hasar penceresi, 15. bölüm lazeri ve 19. bölümün iki kişilik taret dengesi hassas. Patron kodları oyun/dusman/patron/ altında. İstihbarat kartı oyun/arayuz/gosterge.gd içinde savaş başlayınca kapanır.
- Genel mimari oyun/MIMARI.md içinde. Eski planlar ve sürüm notları tarihsel bağlamdır. Çelişkide güncel kaynak ve testleri incele.

## Son test ve açık doğrulamalar

6.00 son turunda her modda 21/21 bölüm tamamlandı. Kolay, normal, zor ve iki oyunculu toplam 84 koşuda hata, zorluk uyarısı ve ışınlama sıfırdı. 33 ortak test, 498 mobil kontrol geçti. Kayıt engeli testi iki beklenen -103 uyarısı üretir. Testler 84 tohumu ve ölümsüz pilot kullanır. Pilotun ölmesi kaydedilir, bölüm devam eder.

Tam test komutu CLAUDE.md içinde. Sonuç klasörü terminalde yazılır. sonuc.json dizileri sırasıyla tamamlanan bölüm, hata, uyarı, ölüm ve ışınlama sayısıdır. Hedefli koşu için komut sonuna örneğin `zor 3,15,19` ekle. Uyarıları ozet.txt içinden incele.

Windows açılışı ve Android emülatöründe ilk bölüm doğrulandı. Gerçek iPhone 16 Pro Max ve Android cihazlarda başparmak konforu, uzun oynanış ve kare süreleri henüz ölçülmedi. iOS yalnızca Xcode projesi olarak çıktı. İmzalı dağıtım ve mağaza yayını yapılmadı.
