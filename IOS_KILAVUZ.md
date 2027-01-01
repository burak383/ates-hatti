# iPhone'a Mac ile elle kurma

Normal yol Codemagic ile TestFlight'tır: [IOS_YAYIN.md](IOS_YAYIN.md). Bu sayfa yalnız elinde Mac olan ve oyunu kendi telefonunda denemek isteyen içindir.

1. Mac'e Godot 4.8 stable, aynı sürümün dışa aktarma şablonlarını ve App Store'dan Xcode'u kur.
2. Projeyi Godot'ta aç; ilk açılışta kaynaklar içe aktarılır.
3. `Proje > Dışa Aktar > iOS`: App Store Team ID alanına kendi takım kimliğini yaz ve bir klasöre aktar.
4. Çıkan `.xcodeproj` dosyasını Xcode'da aç, **Signing & Capabilities** bölümünde takımını seç. Paket kimliği `com.burak383.ateshatti` yayımlanan uygulamanındır; ücretsiz Apple hesabıyla denerken başka bir kimlik yaz.
5. iPhone'u bağla, telefonda Geliştirici Modu'nu aç, **Run**.
6. İlk açılışta `Ayarlar > Genel > VPN ve Aygıt Yönetimi` içinden profiline güven. Ücretsiz hesapla kurulan uygulama 7 gün çalışır.

Satın alma, bu yolla kurulan ve kimliği değişen uygulamada çalışmaz.
