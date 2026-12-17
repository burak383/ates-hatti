# Ateş Hattı 5.64 • Godot 4.8

Proje kökündeki `project.godot` dosyasını Godot 4.8 stable ile aç. İlk içe aktarma tamamlanınca F5 ile başlat. Koşu hızı, kayan kol, hassasiyet ve ateşi koruma seçenekleri için [5.63 notlarına](NOTLAR_5_63.md) bak.

## Oyunda dene

- Oyunu duraklat, **Tuşları düzenle** seçeneğini aç. Ateş, zıpla ve atıl düğmelerini sürükle. Solak modunda kol sağa geçer. Dene ile birlikte basmayı kontrol et, Kaydet ile yerleşimi sakla.
- Isı sistemi açıkken silah kilitlenince ateşi bırak ve doğru anda yeniden bas. Her üç başarılı soğutmada 300 puan ve en az iki saniye koruma kazanırsın. İki kişi aynı sayacı doldurur. İlk üçlüde uygun alanlarda turkuaz üst geçitler açılır. Geçidin sonuna ulaşmak 500 puan ve en az 1,5 saniye koruma verir. Aşağı ve zıplama ile inebilirsin.
- İki kişilik oyunda yerde düşen arkadaşına dört saniye içinde yaklaş. Yerde, en fazla 42 piksel uzakta aşağı yönünü 0,6 saniye tut. Her oyuncu bölümde bir kez yedek can harcamadan kurtarılabilir. Kuyu ve su buna dahil değil. Düşen oyuncu zıplamaya basıp beklemeyi atlayabilir.
- Kızıl Muhafız için beş atılma ve dört tırmanma pozu eklendi. Koşan asker havada kendi kostümündeki beş pozdan birini dikey hızına göre seçer. Düşman çizim dosyaları değişmedi.

## Denge ve yerleşim

İkmal sandığının iniş noktası ve ahşap kasalar bölüm başında ayrılır. Yakın katlarda bombacı ile kutu arasında yatayda en az 112 piksel, diğer kara birimleriyle kutu arasında 80 piksel bırakılır. Kara birimi çiftlerinin sınırı türe göre 48, 64 veya 80 pikseldir. Uygun zemin bulamayan fazla birimler o turda oluşturulmaz. Bölüm dosyasındaki işaret korunur. Askerler uygun zeminde engeli atlar, yer yoksa geri döner. Bu kurallar tüm uçuş ve saldırı anlarında sabit mesafe garantisi vermez.

Yengeç saldırıdan önce yönünü belli eder ve atılırken yön değiştirmez. Bölüm 13, 18, 19 ve 20'de önceki altı uyarının görüldüğü karşılaşmalar yeniden sınandı. Test botu alçak düşmana ateş etmek için çömelir ve platform kenarında hücre merkezi yerine gerçek ayak konumundan da sıçrama dener.

## Tekrar test et

PowerShell'de proje kökünden çalıştır. Godot konsol çalıştırıcısının yolunu gerekirse değiştir.

```powershell
$motor = 'godot'
& $motor --headless --import
& ./testler/mobil.ps1 $motor
& $motor --headless --script res://testler/yerlesim.gd -- "$env:TEMP/yerlesim564.csv"
& $motor --headless res://testler/dusman_kareleri.tscn -- --sessiz
& $motor --windowed --resolution 1280x592 --fixed-fps 60 res://testler/ortak.tscn -- --bolum 1 --iki-oyuncu --dusmansiz --sessiz --dokunmatik-test --guvenli-alan 48,0,1184,564 --tohum 42 --karakter kizil
& $motor --headless --fixed-fps 60 -- --test-botu --bolumler (1..21 -join ',') --hiz 16 --tohum 84 --sessiz --zorluk normal --acma --rapor "$env:TEMP/ates564"
```

Zorluk için kolay, normal veya zor kullan. İkili test için --iki-oyuncu ekle. Bot ölümsüzdür. Uyarı sayıları ve ölümler koşudan koşuya değişebilir. Mobil testte iki kasıtlı -103 kayıt hatası beklenir. Bunlar gerçek satın alma işlemi içermez.

Android Test ve iOS Test önizleme paketleri ayrı uygulama kimlikleri kullanır. APK geliştirme imzalıdır. iOS 15 ve üstü Xcode projesi için Mac'te Apple takımını ve imzayı seçmek gerekir. Mağaza ödeme ve dağıtım adımları ayrıca doğrulanmalıdır.
