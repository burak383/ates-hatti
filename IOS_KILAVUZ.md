# Ateş Hattı - iOS Kılavuzu (v5.52)

Oyun iPhone / iPad'de çalışmaya hazır: dokunmatik düğmeler, güvenli alan, yatay kilit ve "iOS" dışa aktarım ayarı projede var.
iOS paketini yalnızca **Mac + Xcode** ile üretebilirsin (Windows'ta yapılamaz).

## 1. Hazırlık (Mac)
1. **Godot 4.7.2** (standart, .NET olmayan) indir: https://godotengine.org/download
2. Godot'ta `Editor > Manage Export Templates > Download and Install` ile **4.7.2 export templates** kur.
3. **Xcode**'u App Store'dan kur (Godot 4.7 için güncel bir sürüm; Mac'in desteklediği en yeni Xcode önerilir, iOS 14+ hedefleniyor). Bir kez aç, lisansı kabul et, `Settings > Components`'ten iOS platformunu indir.
4. Proje klasörünü Mac'e kopyala, Godot'ta `project.godot` ile aç. İlk açılışta kaynaklar içe aktarılır (birkaç dakika).

## 2. Xcode projesi üret
1. `Project > Export > iOS` ön ayarını seç (hazır).
2. **Bundle Identifier**: `com.volkanturkman.ateshatti` (istersen değiştir; Apple hesabında benzersiz olmalı).
3. **App Store Team ID**: boş bıraktık; Apple geliştirici hesabındaki 10 haneli Team ID'ni yaz (ücretsiz Apple ID ile de çalışır, aşağıya bak).
4. Sürüm alanları 5.52 (`SURUM`); yeni sürümde `short_version` ve `version` alanlarını elle güncelle.
5. `Export Project...` ile bir klasöre (ör. `build/ios/`) dışa aktar; `AtesHatti.xcodeproj` oluşur.

## 3. iPhone'a kurma (ücretsiz Apple ID)
1. `AtesHatti.xcodeproj`'u Xcode'da aç.
2. Sol üstte proje > **Signing & Capabilities** > "Automatically manage signing" > **Team**: kendi Apple ID'ni ekle/seç.
3. iPhone'u kabloyla bağla, telefonda "Bu bilgisayara güven" de, `Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu`'nu aç.
4. Xcode'da cihazını seç, **Run (Cmd+R)**.
5. İlk açılışta telefonda `Ayarlar > Genel > VPN ve Aygıt Yönetimi`'nden kendi profiline "Güven" de.
6. Ücretsiz Apple ID ile kurulan uygulama **7 gün** sonra süresi dolar; yeniden Run ile tazelenir.

## 4. TestFlight / App Store
- Bunlar için **Apple Developer Program** (yıllık **99 USD**) hesabı gerekir.
- Xcode'da `Product > Archive` > `Distribute App` > `App Store Connect` ile yükle.
- https://appstoreconnect.apple.com'da uygulamayı oluştur (bundle id aynı olmalı), build'i seç.
- **TestFlight**: iç test (hesabındaki kişiler) hemen, dış test kısa bir Apple incelemesinden sonra.
- **App Store**: ekran görüntüleri, açıklama, yaş derecelendirmesi, gizlilik politikası doldurulur, incelemeye gönderilir.
- Oyunda kan yok, ağ / reklam yok (puan tablosu bağlantısı hariç, `oyun/skor/skor_sunucusu.gd`); gizlilik formunda buna göre cevapla.

## 5. Dokunmatik ayarlar nerede?
- **AYARLAR > GÖRÜNTÜ VE SES** sayfasının en üstünde (yalnız dokunmatik cihazda):
  - **DOKUNMATİK BOYUT** (%60-160): düğme büyüklüğü.
  - **DOKUNMATİK ŞEFFAFLIK** (%15-80): düğme saydamlığı.
  - **MOBİL DÜŞÜK KALİTE**: ışık ve parlama efektlerini kapatır, iç çözünürlük 1x (mobilde varsayılan AÇIK; telefon güçlüyse kapat).
- Oyun içinde: solda joystick, sağda ATEŞ / ZIPLA / ATIL, sağ üstte SİLAH (basılı tut = aşırı yük) ve DURAKLAT.
- Menüler: satıra dokun = seç, seçiliye tekrar dokun = onayla, `< >` kısımlarına dokun = değeri değiştir, sol üstte GERİ.
- Bluetooth / MFi kol bağlanınca düğmeler gizlenir, ekrana dokununca geri gelir. (Kol düğme eşlemesi `kontroller.cfg` ile aynı.)

## 6. Mobil için yapılan değişiklikler
- Yatay kilit (sensor landscape). Oyun resmi 16:9 kalır, çentik / ana ekran çubuğu olan telefonlarda **güvenli alana** sığdırılır, kalan yer siyah bant.
- iOS'ta ÇIKIŞ, TAM EKRAN ve TEST BOTU satırları yok; `--test-botu` gibi test bayrakları mobilde kapalı.
- Kayıtlar `user://` altında (Windows yolu yok). Dil ilk açılışta cihaz diline göre.

## 7. Bilinen sınırlar
- Bu ortamda iOS cihaz / Xcode yok: dokunmatik katman ve güvenli alan Linux'ta simüle edilerek test edildi; gerçek cihazda **ilk deneme sırasında düğme boyutunu ve konumunu ayarlamak** gerekebilir.
- Render yöntemi `gl_compatibility` (OpenGL ES 3). HD-2D bloom gölgelendiricisi (24 örnekleme) eski iPhone'larda ağır olabilir: MOBİL DÜŞÜK KALİTE'yi açık tut.
- Bazı ekranlar (ör. ad girişi) kolsuz zor olabilir: düğmeler yön / ZIPLA / ATEŞ verir, kullanılabilir ama klavyeye göre yavaştır.
- 2 oyunculu mod mobilde yalnız 1. oyuncuyu dokunmatikle sürer, 2. oyuncu için kol gerekir.
- Hikâye brifingi / telsiz metinleri metin ağırlıklı; küçük telefon ekranında yazılar küçük kalır (oyun 426x240 piksel sanatı).
- Ses / müzik dosyaları büyükse paket boyutu yüksek olabilir; App Store için ilk build boyutunu Xcode'dan kontrol et.
