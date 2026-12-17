# Ateş Hattı 7.00 • Test adayı

## Oynanış
- Kayan yön kolu ve sürükleyerek nişan. Dokunmatik ayarlarında hedefte ateş seçeneği bulunur. Android otomatik kalite ayarı uzun süre düşük FPS ölçülürse yükü azaltır.
- Hızlı silah değişiminden sonra 1,3 saniye içinde ateş et. Enerji silahlarıyla Çift Sarmal, diğer eşleşmelerle Kırıcı hazırlanır. Yeniden hazırlama aralığı üç saniyedir.
- SELECT veya silah değiştirme tuşunu tutup hemen atılmaya bas. Yeniden kullanım 12 saniye. Mavi lazer, kamuflaj güdümlü atış, mor dairesel şimşek, Öncü roket ve kızıl alev kullanır. İkinci oyuncu 90 kare içinde etkinleştirirse ortak salvo çıkar.
- Kargo takibinde üç ayrı isabet 650 puan ve kısa güç verir. Kısa köprü ve ikmal odası için uygun yerde siper kilidini kır. Patron zırhından düşen pil geçici koruma verir.

## Uygulama
- Hareket ve birleşimler oyun/oyuncu altında. Teknik çizimler, parça hareketleri, silah efektleri ve çevre katmanları GDScript ile üretilir. Özgün PNG dosyaları korunur.
- oyun/dunya/takip.gd, ufuk.gd ve ust_gecit.gd takip, arka plan ve ikmal odasını yönetir. Planlama düşmanların x aralığına bakar. 21 bölüm üç takip şablonunu paylaşır.
- oyun/dusman/patron/patron_temel.gd ve veri_patronu.gd arena, zırh ve enerji pilini yönetir. Denge değişikliğinde özellikle 3, 4, 15 ve 19. bölümleri incele.
- Başlangıç komutları CLAUDE.md içinde. Kayıt doğrulaması için içe aktarma sonrasında godot --headless --path . --script res://testler/kayit_700.gd kullanılır. Test özel geçici klasör kullanır ve bozuk yedek dönüşünü dener.
- Deneme paketi mağaza sürümü değildir. Android dağıtım anahtarı, Apple takım ayarları, gerçek cihaz ve mağaza ortamı testleri ayrıca doğrulanmalıdır.
