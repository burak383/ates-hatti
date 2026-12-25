# Sunucu uçları (Cloudflare worker)

Kod firebase/worker içinde. Dağıtım (`npx wrangler deploy`, firebase/worker klasöründe) ve gizli değişkenler elle yapılır; depoya anahtar konmaz.

| Gizli değişken (`npx wrangler secret put AD`) | Ne için | Yoksa |
|---|---|---|
| KOSU_ANAHTARI | Koşu biletinin imzası ve günün tohumu. Uzun rastgele metin; değişirse o günün bölümü ve listesi bozulur. | /kosu uçları 503, oyunda "Sıralama henüz açılmadı." |
| YONETICI_ANAHTARI | araclar/kosu_denetle.py | Yönetim ucu 404 |
| APPLE_ANAHTAR (p8 metni), APPLE_ANAHTAR_NO, APPLE_YAYINCI | iOS işlem numarasını App Store Server API'ye sormak | "yapilandirilmadi", oyun mağazanın cihazdaki cevabına uyar |
| GOOGLE_HESAP (servis hesabı JSON'u) | Google Play belirtecini sormak | aynı |

## Günün koşusu (12.43)

Gövde ve cevap JSON, hepsi POST, `Authorization: Bearer <Firebase kimlik belirteci>`. Belirteci Firebase doğrular (worker onunla oyuncunun profilini okur).

- `/kosu/bilet` → gun, tohum, bilet, hak. Günde 5 bilet. Bilet: gün, oyuncu, rastgele no, saat, HMAC.
- `/kosu/sonuc` {bilet, puan, kare, kayit} → sira, puan, hak. Denetim (kosu_kural.mjs): imza, tek kullanım, 45 dakika, gerçek geçen süre >= koşu süresi, adım sayısı = kayıt boyu, başlıktaki gün ve tohum, denetim noktaları (5 saniyede bir puan), puan/saniye ve tavan, aynı tuşların başka hesapta kullanılması.
- `/kosu/liste` {gun?, kimler} → dunya (50), arkadas, cevre, ben, toplam, hak.
- `/kosu/kayit` {gun, kim}: ilk 10'un kaydı, yalnız gün kapandıktan sonra. Bugünkü birincinin tuşları kopyalanamasın diye.
- `/kosu/itiraz` {gun, kim}: tekrar başka cihazda tutmadı. Üç ayrı oyuncu itiraz edince satırda İNCELENİYOR yazar; kendiliğinden silinmez.
- `/kosu/sil`: hesap silme.
- `/kosu/yonetim` (`X-Yonetici`): denetim aracı.

Worker oyunu çalıştıramaz: akla sığan ama uydurma bir puanı ancak yeniden oynatma yakalar. `YONETICI_ANAHTARI=... python3 araclar/kosu_denetle.py` ilk 10'u oynatır, tutanı ONAYLI yapar, tutmayanı bildirir (`--sil` ile kaldırır). Günde bir kez çalıştırılmalı; oyunun aynı sürümü gerekir. Oynatma aynı işlemci ailesinde bire bir tutar (test: testler/gun_kosu.tscn). Telefon (ARM) kaydının bilgisayarda (x86) tuttuğu henüz gerçek cihazla denenmedi: denenene kadar `--sil` kullanma.

## Kayıt ve satın alma (12.47)

- `/yedek/yaz|oku|sil`: hesap başına tek yedek. Yalnız son yazan cihaz sormadan günceller; başkası 409 "cakisma" alır, oyuncu seçince `zorla`.
- `/tasima/kur` (saatte 5), `/tasima/al` (kimliksiz, adres başına saatte 10): 12 karakter, tek kullanım, 15 dakika. Sunucuya kodun özeti ve kodla şifrelenmiş kimlik gider.
- `/satin/dogrula`: Apple JWS'i Apple Root CA - G3'e kadar anahtarsız doğrulanır. Bugünkü InAppStore eklentisi JWS vermez, işlem numarası için APPLE_* gerekir. Android'de yalnız kredi paketleri sorulur; kalıcı ürünlerin belirtecini eklentimiz henüz bildirmiyor. Kredi işlemi tek hesapta, kalıcı ürün en çok 5 hesapta geçer.

## Test

```sh
node --test firebase/worker/test/kosu.test.mjs                                  # saf kurallar, bağımlılık yok
npm i --prefix /tmp/mf miniflare@4
export MINIFLARE=/tmp/mf/node_modules/miniflare/dist/src/index.js
node --test firebase/worker/test/*.test.mjs                                     # gerçek Durable Object ile
node firebase/worker/test/sunucu.mjs                                            # oyunu yerel worker ile denemek için
```
