# Yayın hazırlığı (12.50)

## Koddan bakınca hazır olanlar

- Test botu 27 bölümü kolay, normal, zor ve iki kişilik modda bitirir; sonuçlar DEGISIKLIKLER.txt içinde.
- Depoda anahtar, imza dosyası ya da şifre yok. Kayıt imzalı, satın alma sunucuda doğrulanır, ad süzme ve engelleme var.
- Mağaza metni ve görüntüler: MAGAZA_SAYFASI.md. Veri beyanı: MAGAZA_1190.md. Kapalı test: KAPALI_TEST.md.

## Yayıncının yapacakları, sırayla

1. **Sunucu:** SUNUCU.md'deki adımlar. Yapılmadan sıralama, bulut kaydı ve satın alma doğrulaması çalışmaz.
2. **Ürünler:** App Store Connect ve Play Console'da kredi paketleri; deneme hesabıyla bir satın alma ve bir geri yükleme.
3. **Yapı:** Codemagic ile TestFlight, imzalı AAB ile Play kapalı testi. Yapı numarası önceki yüklemeden büyük olmalı.
4. **Gerçek telefon:** aşağıdaki tablo, en az bir iPhone ve iki Android (biri eski).
5. **Beyanlar:** gizlilik formu, yaş derecesi, destek ve silme adresleri.
6. **Kapalı test:** 14 gün, sonra Play üretim başvurusu. App Store incelemesini aynı hafta gönder.

## Gerçek telefon denemesi

| Dene | Geçer sayılır |
|---|---|
| 20 dakika aralıksız oyna, sonra HAKKINDA > TEŞHİS | Ortalama 16,7 ms ve altı, ısı uyarısı yok |
| Oyunun ortasında arama al, geri dön | Mola açık, ses geri geldi |
| Wi-Fi'yi 10 saniye kapat (ağ oyunu) | Oyun kaldığı yerden sürdü |
| Uçak modunda aç | Hikâye ve rastgele koşu oynanıyor, menü donmuyor |
| Çentikli telefonu iki yöne çevir | Düğmeler çentiğin altında kalmıyor |
| Fotoğraf modu | Android: galeride. iPhone: 6 saniye temiz ekran |
| Uygulamayı sil, yeniden kur, taşıma kodunu gir | Kayıt geri geldi |

## Yayın günü

Kademeli dağıtım kullan (Play %10, App Store aşamalı yayın). İlk gün TEŞHİS raporlarına ve mağaza çökme sayfasına iki kez bak. Çökme oranı %1'i geçerse dağıtımı duraklat, önceki sürüm etiketinden düzeltme çıkar.
