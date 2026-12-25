# Ateş Hattı · Veri beyanı için inceleme

Çevrimiçi profilin silinmesi için Ağ Oyunu → Çevrimiçi → Profil → Hesabı Sil → Kalıcı Olarak Sil yolunu izle. Firebase Authentication hesabı, oyuncu kodu, profil, son oyuncular, hesabın kendi engelleri, listelenen arkadaşlıkların iki yönü, istekler, davetler, katıldığı oda kayıtları ve dünya sıralamasındaki koşuları kaldırılır. Diğer oyuncunun hesabı ile cihazdaki tek kişilik bölüm kaydı korunur. Kesinti olursa aynı cihazdan tekrar dene. Sunucu, girişi eski olan anonim kimliği silmeyi reddederse kayıtlar yine silinmiş olur; geriye hiçbir bilgiye bağlı olmayan boş kimlik kalır ve cihaz onu unutur. Bu boş kimlikleri Firebase konsolundaki anonim hesap temizliği (30 gün, Identity Platform gerekir) kaldırır. Hesap silme dönüşü yeni çevrimiçi oturum yeni kimlik oluşturur.

## Mağaza formu için taslak

| Bilgi | Kullanım ve alıcı |
|---|---|
| Firebase kullanıcı kimliği, arkadaş kodu, seçilen ad, avatar | Çevrimiçi hesap yönetimi ve oyuncu bulma. Firebase ve ilgili oyuncular. |
| Arkadaşlık, engel, istek, davet, son görülme ve oyunda olma | Arkadaş eşleştirme. Firebase ve yetkili katılımcılar. Adres defteri okunmaz. |
| Oda, sinyalleşme ve bağlantı bilgileri | Firebase, doğrudan WebRTC eşleri, gerektiğinde Cloudflare aktarma hizmeti. Doğrudan bağlantıda karşı taraf IP adresini görebilir. |
| Yerel ilerleme ve günlük skorlar | Çevrimiçi hesap yoksa yalnız cihazdadır. Çevrimiçi profil silme bu kayıtları etkilemez. |
| Günün koşusu: kullanıcı kimliği, seçilen ad, avatar, puan, süre ve koşunun tuş kaydı (12.43) | Dünya sıralaması ve hile denetimi. Cloudflare Durable Object, gün başına ayrı; dokuz gün sonra kendiliğinden silinir. Ad ve puan bütün oyunculara, dünün ilk 10 kaydı izlemek isteyenlere görünür. Yalnız sayfayı açan oyuncudan alınır; çevrimiçi profil silme bunları da siler. |
| Bulut yedeği: ilerleme, kredi, başarımlar, yerel skorlar ve kurulum kimliği (12.47) | Telefon değişince kaydı geri getirmek. Cloudflare Durable Object. Çevrimiçi hesabı olan oyuncuda bölüm bitince ya da KAYIT sayfasından gider; profil silme yedeği de siler. |
| Taşıma kodu (12.47) | Şifreli çevrimiçi kimlik en çok 15 dakika geçerlidir; deneme sınırı için IP adresi yaklaşık bir saat tutulur. |
| Satın alma işlem numarası ve kullanıcı kimliği (12.47) | Ödemeyi Apple veya Google'a doğrulatmak, aynı ödemenin başka hesapta kullanılmasını önlemek. Profil silinince kimlik bağı kaldırılır, numara kalır. |
| Günlük ve haftalık görev ödülünde saat denetimi (telefon) | Kendi Cloudflare adresimize içeriksiz bir istek gider, kullanıcı bilgisi gönderilmez. Cloudflare IP adresini görür. |

Mağaza incelemesinden önce gerçek dağıtım yapılandırmasının günlüklerini, saklama sürelerini ve aktarımlarını doğrula. IP üzerinden konum çıkarımı yapılıyorsa ilgili konum kategorisini de değerlendir. Yerel ağ bağlantısı şifrelenmediğinden tüm ağ trafiği için genel şifreleme güvencesi verme.

## Yayın kontrolü

- 12.24 kuralları (hesap başına bir kod ve bir oda) ve worker 23.12.2026'da dağıtıldı. 12.23 ve öncesi oda kuramaz, yeni arkadaş kodu alamaz. Geri dönüş: kurallar `git show f77569e:firebase/database.rules.json`, worker Cloudflare sürümü f321e432.
- Veritabanı kurallarını dağıt ve iki deneme hesabı ile erişim ve silme kontrolü yap. Başkasının sahibi olduğu engeller ve eski, tek taraflı kalmış bağlantılar için ayrıca yönetici temizliği gerekir.
- Uygulama dışından erişilen silme talebi bağlantısı, gizlilik politikası, destek iletişimi ve saklama süreleri yayımlanmadan mağaza beyanını kapatma.
- [Apple hesap silme](https://developer.apple.com/support/offering-account-deletion-in-your-app/) ve [Google Play](https://support.google.com/googleplay/android-developer/answer/13327111) şartlarını yayın öncesi tekrar kontrol et.

## Cihazı olmayan oyuncu

[Silme talebi](https://ates-hatti.ateshatti-58578.workers.dev/delete) formunda kod ve e-posta alınır. E-postayı mağaza beyanında ekle. Talep otomatik silme yapmaz. Yetkili destek görevlisi Cloudflare Durable Objects Data Studio üzerinden Room sınıfındaki erase-requests-v1 nesnesinin requests tablosunu kontrol eder. Kod ve e-posta tek başına sahiplik kanıtı değildir. Sahiplik doğrulanmadan silme yapma. Sonuçlanan kaydı kaldır. Zamanlayıcı başvuruları 30 günde temizler. Ekip düzenli inceleme ve yanıt süreci belirlemelidir.
Destek için [ateshattigame@gmail.com](mailto:ateshattigame@gmail.com) adresine yazılabilir.
