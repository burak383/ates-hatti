# Ateş Hattı 5.63 • Deneme sürümü

Godot 4.8 stable ile proje kökündeki `project.godot` dosyasını aç. İlk açılışta görsel ve seslerin içe aktarımı zaman alabilir. F5 ile başlat. 5.62 inceleme paketindeki kod, bölüm ve metinler ile 5.61 yedeğindeki varlıklar birlikte kullanıldı. Önceki belgelerdeki komutlar, Linux yolları ve mağaza bilgileri tarihsel olabilir.

## Telefonda oyna

- Ayarlar → Koşu hızı menüsünde Seri yerde 75 px/sn, Klasik 60 px/sn. Zıplarken yatay hız iki ayarda da 60 px/sn.
- Ayarlar → Dokunmatik menüsünde Kayan kol başlangıç noktasını takip eder. Sabit kol merkezde kalır. Hassasiyet ayarıyla ölü bölgeyi değiştir. Orta ayar %17.
- Sağdaki şimşek ateş, sarı ok zıplama, mavi çift ok atılma işlevini görür. Ateşi koru açıksa şimşekten diğerine kaydır. Otomatik ateş açıkken basılı tutabilirsin. Isı kilidi varsa ateşi bırakıp zamanında yeniden bas.
- Ayarlar → Görüntü ve Ses bölümünden görüntü kalitesini ve ekran hızını değiştirebilirsin. Mobilde Orta ile başla. Yüksek tazeleme seçeneği ekranda o hızın sağlanacağını garanti etmez.

## Bölüm değişiklikleri

3. bölümde kaya çıkıntısının altındaki iniş ve 15 ile 21. bölümlerde üst platformlar bir karo genişletildi. 20. bölümün Kovan Çekirdeği yalnızca Kolay modda kısaltıldı.

## Çalıştırma ve test

`Windows Desktop`, `Android Test` ve `iOS Test` ön ayarları bu proje kopyasında `onizleme` özelliğini kullanır. Gerçek satın alma çağrıları kapalıdır. Varsayılan oyuncu dosyalarından ayrılmak için editör ve önizlemede `AtesHatti_563_Test` dizini kullanılır. Android ve iOS denemelerinde paket kimliği `.onizleme` ile biter. Deneme paketlerini mağazaya yükleme. iOS projesinde AAAAAAAAAA geçici takım değeridir. Mac üzerinde Xcode, gerçek Team ve imzalama ayarları gerekir.

Windows PowerShell 7 örneğinde Godot'un konsol sürümünün PATH üzerinde olduğu varsayılır. Gerekirse $motor değişkenine konsol EXE dosyasının yolunu ata.

```powershell
$motor = "Godot_v4.8-stable_win64_console.exe"
& $motor --headless --path . --import
& ./testler/mobil.ps1 -Motor $motor
& $motor --headless --path . --fixed-fps 60 -- --test-botu --bolumler (1..21 -join ',') --hiz 16 --tohum 42 --sessiz --zorluk kolay --acma --rapor ../bot-rapor --denge-rapor ../denge.jsonl --dusman-denet ../animasyon.csv
& $motor --path . --windowed --resolution 896x480 res://testler/kareler.tscn -- --sessiz --pencere-resmi "$PWD/kareler.png"
```

`mobil.ps1` beş pencere ve görünüm bileşimini dener. İlkinde disk yazımı kapalı olması kasıtlıdır. İki adet -103 uyarısı beklenir. Bu kontrol yerel işlem tekrarı ve geri alma mantığını sınar. Canlı mağaza veya Sandbox sınaması yapılmadı. Bot kolay ve ölümsüz modda çalışır. Ölüm, ışınlanma ve uyarı sayıları raporda ayrı tutulur. Tohum bütün oyun rastgeleliğini sabitlemez. JSONL çıktısı ekleme yaptığı için her koşuda yeni dosya adı kullan.

## Yayın öncesi

Özgün Android ve iOS mağaza ön ayarları ayrı tutuldu. İmza dosyaları, Android ödeme eklentisinin kaynak kodu, Apple hesabı, StoreKit derlemesi ve canlı ürünler doğrulanmadı. Codemagic yapılandırması yayın işlemleri içerir. Burada çalıştırılmadı. Mağaza derlemesinde önizleme özelliğini kullanma. Tam sürüm, kredi, iade, çevrimdışı kayıt ve eski kullanıcıdan yükseltme işlemlerini mağaza test hesaplarıyla ayrıca dene.
