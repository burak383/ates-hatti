# Ateş Hattı — iOS'a (App Store / TestFlight) yükleme

iOS uygulaması yalnızca Mac'te derlenebildiği için derlemeyi **Codemagic**'in bulut Mac'i yapar
(`codemagic.yaml`). Mac'e ihtiyacın yok. Sıra: App Store Connect → GitHub → Codemagic → TestFlight.

Uygulama bilgileri:
- Paket kimliği (Bundle ID): `com.burak383.ateshatti`
- Sürüm: 5.62 (yapı numarasını Codemagic her derlemede kendisi artırır)
- Satın almalar Android'dekiyle aynı (oyun kodu `game/satin_alma.gd`, iOS'ta StoreKit)

---

## 1. App Store Connect (developer.apple.com + appstoreconnect.apple.com)

1. **Kimlik (App ID):** developer.apple.com → Certificates, Identifiers & Profiles → Identifiers → **+** →
   App IDs → App → Description: `Ates Hatti`, Bundle ID (Explicit): `com.burak383.ateshatti`.
   Capabilities listesinde **In-App Purchase** işaretli olsun (varsayılan açıktır) → Register.
2. **Uygulama kaydı:** appstoreconnect.apple.com → Uygulamalar → **+** → Yeni Uygulama:
   iOS, Ad: `Ateş Hattı`, Birincil dil: Türkçe, Paket kimliği: `com.burak383.ateshatti`, SKU: `ateshatti`.
3. **Anlaşmalar:** İşletme (Business) → **Ücretli Uygulamalar Anlaşması** etkin olmalı (banka ve vergi
   bilgileri dahil). Bu olmadan satın almalar test edilemez.
4. **Uygulama içi satın almalar:** Uygulama → Para Kazanma → Uygulama İçi Satın Almalar → **+**.
   Ürün kimlikleri oyundakiyle **birebir aynı** olmalı:

   | Tür | Referans adı | Ürün kimliği | Fiyat |
   |---|---|---|---|
   | Tüketilmeyen (Non-Consumable) | Tam Sürüm | `tam_surum` | 99,99 TL |
   | Tüketilebilir (Consumable) | 500 Kredi | `kredi_500` | 29,99 TL |
   | Tüketilebilir (Consumable) | 1500 Kredi | `kredi_1500` | 69,99 TL |
   | Tüketilebilir (Consumable) | 4000 Kredi | `kredi_4000` | 149,99 TL |
   | Tüketilmeyen (Non-Consumable) | Tüm Karakterler | `tum_karakterler` | 79,99 TL |

   Her birine Türkçe görünen ad ve açıklama gir (Play Console'dakilerle aynı olabilir).
   İnceleme ekran görüntüsünü (mağaza ekranının görüntüsü) yayına göndermeden önce eklemen yeterli.
5. **API anahtarı (Codemagic için):** App Store Connect → Kullanıcılar ve Erişim → Entegrasyonlar →
   App Store Connect API → Takım Anahtarları → **+**. Ad: `Codemagic`, Erişim: **App Manager**.
   `.p8` dosyasını indir (yalnızca bir kez indirilebilir), **Key ID** ve **Issuer ID**'yi not al.

## 2. Projeyi GitHub'a koy

Codemagic kodu bir Git deposundan alır.

1. github.com'da yeni bir **özel (private)** depo oluştur, örneğin `ates-hatti`.
2. `ates-hatti-master.zip`'i bir klasöre çıkar, üzerine `AtesHatti_v5.60_guncelleme.zip`'i çıkar
   (dosyaların üzerine yazsın).
3. O klasörde PowerShell'de:

```powershell
git init
git add .
git commit -m "Ateş Hattı v5.60"
git branch -M main
git remote add origin https://github.com/burak383/ates-hatti.git
git push -u origin main
```

## 3. Codemagic

1. codemagic.io → GitHub ile giriş → **Add application** → GitHub → `ates-hatti` deposu →
   proje türü sorulursa **Other** (yaml ile).
2. **Teams → (takımın) → Integrations → Developer Portal → Connect / Manage keys → Add key**:
   - Name: `AtesHatti ASC` (yaml'daki adla aynı olmalı)
   - Issuer ID, Key ID ve indirdiğin `.p8` dosyası
3. **İmza anahtarı** (bir kez): Komut İstemi'nde
   `ssh-keygen -t rsa -b 2048 -m PEM -f %USERPROFILE%\ios_imza_anahtari -q -N ""`
   çalıştır, oluşan `ios_imza_anahtari` dosyasını Not Defteri ile aç, içeriğin tamamını kopyala.
   Codemagic → uygulama → **Environment variables** → Add: Name `CERTIFICATE_PRIVATE_KEY`,
   Value: kopyaladığın metin, Group: `ios_imza`, **Secret** işaretli → Add.
   Bu anahtarla Codemagic, Apple dağıtım sertifikasını ve App Store profilini kendisi oluşturur.
   API anahtarının erişimi **Admin** ya da sertifika yetkili **App Manager** olmalı.
4. (İsteğe bağlı) Aynı yerde `APPLE_TEAM_ID` = 10 haneli takım kimliğin (developer.apple.com →
   Membership details). Yazmazsan imzalama sırasında otomatik doldurulur.
5. **Start new build** → iş akışı: **Ateş Hattı iOS -> TestFlight** → Start.

İlk derleme uzun sürer (60-90 dk): StoreKit eklentisi için Godot motoru bir kez derlenir ve önbelleğe
alınır. Sonraki derlemeler yaklaşık 15 dk.

## 4. TestFlight

Derleme bitince yapı App Store Connect → TestFlight'a düşer (Apple'ın işlemesi 10-30 dk).
iPhone'a **TestFlight** uygulamasını kur, kendini dahili test kullanıcısı olarak ekle ve yükle.
Satın almaları **Sandbox** hesabıyla dene (Ayarlar → App Store → Sandbox Hesabı); para çekilmez.

## Sorun çıkarsa

Codemagic derleme sayfasındaki kırmızı adımın günlüğünü (log) kopyalayıp Claude'a gönder.
- "InAppStore eklentisi" adımı hata verirse: godot-ios-plugins sürümü Godot 4.7 ile uyumsuz olabilir;
  `IOS_PLUGINS_COMMIT` değişkeni sabitlenir.
- "İmza ve IPA" adımı hata verirse: Bundle ID / API anahtarı / anlaşmalar kontrol edilir.

## Mağaza ekran görüntüleri (v5.61)

Oyun, her mağaza biçiminin GERÇEK çözünürlüğünde çizilir (Xvfb :99 + opengl3; büyütülmüş görüntü değil),
YÜKSEK kalitede, eğitim / telsiz / ipucu kutusu olmadan. 8 an: `araclar/magaza/anlar.txt` (bölüm, `--x` ya da
`--patron-basi`, girdi, kare). Tek komut (yaklaşık 2 saat, yazılım GL; 2 çekirdekte yavaştır):

    bash araclar/magaza/magaza_goruntu.sh                      # -> /mnt/user-data/outputs/magaza_goruntuleri/<biçim>/NN.png + ../magaza_ozet.jpg
    bash araclar/magaza/magaza_goruntu.sh ÇIKIŞ_KLASÖRÜ 06,07 ipad_2732x2048  # yalnız seçili an / biçim (kısmi: çıkış korunur)

Biçimler: google_telefon_1920x1080, google_telefon_2400x1080 (20:9), iphone_6.7_2796x1290, ipad_2732x2048 (4:3),
steam_1920x1080. 16:9 olmayanlarda oyun resmi ortada keskin kalır; bantlar aynı karenin koyu, bulanık kopyasıyla
dolar (`magaza_birlestir.py --bant siyah` ile düz siyah). Tek kare elle:
`godot --path . --resolution 2400x1080 -- --windowed --god --sessiz --bolum 12 --patron-basi --input girdi.txt --magaza-goruntu KLASÖR --magaza-ad 01 --magaza-kare 420 --frames 450`
(`--x N` = kameranın sol kenarı, `--patron-basi` / `--ara-basi` = ilk (ara) patronun bir ekran önü, `--kalite dusuk|orta|yuksek`).
