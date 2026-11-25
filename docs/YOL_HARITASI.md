# Ateş Hattı — sonraki aşamalar (2026-11-18)

Çalışma düzeni: planı Opus çıkarır ve sonucu denetler; her iş paketini ayrı bir
Sonnet ajanı kendi git worktree'sinde yazar ve botla/ekran görüntüsüyle test eder.
Opus dalları birleştirir, bütün bölümleri yeniden koşturur, DEGISIKLIKLER.txt'yi
yazar, sürümü paketler. Aynı anda en fazla iki ajan (makinede 2 CPU var).

## Aşama 0 — Kurtarma (tamam)
- v5.30 kaynağı, Windows paketindeki derlenmiş betiklerden geri çıkarıldı
  (v5.18 git geçmişi + çözülmüş .gdc). Bölüm metinleri sahnelerle birebir
  eşleşiyor; bot 1, 6, 13, 17, 21'i bitirdi.
- Kaybolanlar: v5.19 sonrası değişen satırların yorumları, araclar/ altındaki
  v5.19–v5.27 çizim betikleri (çizimlerin kendisi duruyor).
- Kural: her sürümden sonra artımlı git bundle ev bilgisayarına
  (AtesHatti_Yedek) yazılır; bulut çalışma alanına güvenilmez.

## Aşama 1 — Sağlamlaştırma (sürüyor)
1. Tam regresyon: 21 bölüm 1P + örnek 2P botu, düşman denetimi, bulunan
   hataların düzeltilmesi (denge değerlerine dokunmadan).
2. Kurtarılan koda yorumların geri yazılması (kod-eşitliği betikle doğrulanır).
3. Paketleme altyapısı: dışa aktarma şablonları + paketle.sh.

## Aşama 2 — Denge ölçümü ve ayar
- Bot tabanlı ölçüm aracı: bölüm başına süre, ölüm, alınan hasar, kazanılan
  kredi, kullanılan silah; KOLAY/NORMAL/ZOR için tablo (denge_raporu.html).
- Ölçüme ve oyuncunun geri bildirimine göre: mağaza fiyatları/kredi kazancı,
  meydan okuma madalya süreleri, aşırı yükleme gücü, sektirme penceresi,
  2. perde zorluğu, araç canı, topçu sıklığı.

## Aşama 3 — Bot ve kalan temizlik
- Bilinen bot takılmaları: L4 s.112, L10 s.~121, L16 s.58, L21 s.47.
- TEMIZLIK.md'de kalan maddeler (atlas üst katmanı, araçlar, SD kaynakları).

## Aşama 4 — Grafik (ev bilgisayarı bağlıyken)
- 2. ve 4. bölüm arka planları, 21. bölümün yeni komutla denenmesi
  (SD, ev bilgisayarının ekran kartında; Opus yürütür).
- Kalan eski katmanlar: buzul us_duvar, orman lab_*, tren tepe/direk, uzay dis.

## Aşama 5 — Yayın hazırlığı
- Tuş atama ekranı, ayarların tamamı, kayıt dosyası dayanıklılığı.
- Düşük donanımda performans ölçümü (--olcum).
- Steam: GodotSteam ile başarımlar ve bulut kayıt, mağaza görselleri.

## Aşama 6 — Çevrimiçi (uzun vade)
- Ortak skor tablosu sunucusu (protokol hazır: oyun/skor/PROTOKOL.md).
- Çevrimiçi ortak oyun.

## 2026-11-19 planı: v5.35 → v5.37 (Steam'e hazırlık)
Her sürüm iki paralel Sonnet ajanıyla; Opus birleştirir, regresyon, paket.

### v5.35 — Savaş hissi dalga 2 (SAVAS_HISSI_PLANI.md)
- Ajan 1: 2A hit-stop (orta, yalnız ölüm/vurulma/patron), 2C düşman ölümü
  (mermi yönünde savrulma, metal parçalar), 2D patron finali (donma + flaş
  + zincirleme patlama, saldırı telegrafı).
- Ajan 2: 2B namlu alevi + kovan (9 silah, havuz <= 24), 2E silah kimliği
  (her silahın mermi/iz/isabet karakteri).

### Kullanıcı kararı (2026-11-19): Steam mağaza paketi ve Steam işleri bekler;
önce oyun "mükemmel" hale getirilecek, sonra yüklenecek.

### v5.36 — Cila 1: animasyon ve çarpışma kusurları
- Ajan A: oyuncu ayak kayması (bacak iskeleti ya da yeni bacak kareleri),
  zıplama/nişan pozları arası ara kareler.
- Ajan B: patron vuruş kutuları ve namluları kemiklere bağlı; Komiser
  yürüyüşü; ara patronların ölçek/kutu uyumu (Kaya 88 px).

### v5.37 — Cila 2: görsel denetim ve denge
- Ajan C: 21 bölümü kare kare tarayan görsel denetim (çizim hatası, havada
  duran düşman, üst üste binme, z sırası, metin taşması) + düzeltmeler.
- Ajan D: bot tabanlı denge ölçümü (Aşama 2) + ölçülü ayarlar.
- Kalan eski katmanlar ve 2/4/21. bölüm arka planları (ev bilgisayarı SD).

### Sonra (kullanıcı hazır deyince): güvenlik + Steam
- Kayıt bütünlüğü (HMAC), şifreli PCK, GodotSteam, mağaza paketi.
