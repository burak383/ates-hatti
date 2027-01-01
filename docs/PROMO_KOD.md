# Promosyon kodları (12.82)

Oyuncu ana menüdeki PROMO KOD sayfasına kodu yazar, mağazanın kod sayfası açılır, onaydan sonra hediye oyuna gelir. Kodu oyun değil mağaza denetler; oyunda kod listesi yoktur. Düğme yalnız Android ve iPhone'da görünür. Hediye olabilecek ürünler: `tam_surum`, `tum_karakterler`, `kredi_500`, `kredi_1500`, `kredi_4000`.

## Google Play

1. Play Console > uygulama > Para kazanma > Promosyon kodları > oluştur. Tür: tek seferlik ürün; ürünü ve kod sayısını seç.
2. Kodları indir ve dağıt. Üç ayda en çok 500 kod; kullanılmayan hak devretmez. "YAZ2027" gibi özel adlı kodlar yalnız aboneliklerde var.

## App Store

Apple 26 Mart 2026'dan beri uygulama içi ürünler için promosyon kodu üretmiyor; yerine teklif kodu (Offer Code) var.

1. App Store Connect > uygulama > In-App Purchases > ürün > Offer Codes > Create Offer. Fiyat: Free.
2. Teklifi aç: Create One-Time Use Codes (en az 500) ya da Create Custom Codes ("YAZ2027" gibi tek ad, kullanım sınırı sen belirlersin).
3. Uygulama yayında ve ürün onaylı olmalı. Kod en geç bir saatte etkinleşir. Oyuncuda iOS 16.3 ya da üstü gerekir.

## Sunucu

Google'dan kodla alınan üründe sipariş numarası gelmeyebilir. `satin_kural.mjs` 12.82'de bunu kabul eder. Google doğrulaması açıksa (`GOOGLE_HESAP`) kod dağıtmadan önce `firebase/worker` klasöründe `npx wrangler deploy` çalıştır; eski sunucu kodla gelen krediyi geri çevirir.

## Deneme

- Oyun içi: `godot --path . -- --satin-sahte` (her düzgün kod 500 kredi verir, kayda yazılmaz). Sınama: testler/promo.tscn.
- iPhone: App Store Connect'te Sandbox kodu üret, Ayarlar > Geliştirici > Sandbox hesabında dene.
- Android: kapalı test sürümünde gerçek bir promosyon kodu kullan.
