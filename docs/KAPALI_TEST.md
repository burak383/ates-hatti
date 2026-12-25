# Kapalı test (12.49)

**Kural (Google Play):** 13 Kasım 2023'ten sonra açılmış kişisel geliştirici hesabında üretime geçmeden önce en az 12 kişi, kesintisiz 14 gün kapalı teste kayıtlı kalmalı ([Google](https://support.google.com/googleplay/android-developer/answer/14151465)). Biri ayrılırsa onun günü baştan başlar; bu yüzden 20 kişi hedefle. App Store'da böyle bir şart yok, TestFlight yeter.

## Sıra

1. Play Console > Test et ve yayınla > Kapalı test: imzalı AAB'yi yükle, test kullanıcılarının Gmail adreslerini ekle.
2. Katılım bağlantısını aşağıdaki iletiyle gönder. Listeye eklemek yetmez, herkes bağlantıyı açıp katılmalı.
3. 1., 4. ve 10. gün hatırlat. 14. günden sonra Console'da üretim erişimi iste.
4. Gelen raporları her hafta topla: önce çökme, sonra akıcılık, sonra zorluk.

## Davet iletisi

> Selam! Ateş Hattı adlı oyunumuzu mağazaya çıkarmadan önce denemeni isterim. Bağlantıyı aç, "Test kullanıcısı ol"a bas ve oyunu indir. Senden tek ricam 14 gün boyunca testten ayrılmaman ve birkaç gün oynaman. Bir şey ters giderse oyunda HAKKINDA > TEŞHİS > RAPORU GÖNDER'e bas, gerisini ben hallederim.

## Denenecekler

| Gün | Ne | Bakılacak |
|---|---|---|
| 1 | Eğitim ve 1. bölüm | Kimseye sormadan anladı mı, düğme kaçırdı mı |
| 2-4 | 2-7. bölümler, normal | Bölüm başına ölüm (hedef 2-5), telefon ısındı mı |
| 5 | Rastgele koşu, 3 kez | Üçü farklı hissettirdi mi, kaçıncı odada bitti |
| 6-8 | Arkadaşla ağ oyunu | Wi-Fi'yi 10 saniye kapat, oyun sürdü mü |
| 9 | Fotoğraf modu, mağazada DENE | Resim galeriye düştü mü |
| 10-14 | Serbest | Neyi tekrar açıp oynadı, neyi bıraktı |

Rapordaki satırlar: bölüm, ortalama ve en kötü kare süresi, ısı, pil, uyarı, dokunuş/yakalanan/boşa. Hedef: 27 bölümde 60 kare, çökme 0, boşa dokunuş %1'in altında.

## Sorular (5 dakikalık anket)

1. Telefonunun modeli ne?
2. Oyun hiç kapandı mı, takıldı mı? Hangi bölümde?
3. En çok nerede öldün, haksız geldi mi?
4. Hangi düğme zor geldi?
5. En sevdiğin ve en sıkıldığın an neydi?
6. Yarın yine açar mısın? Neden?
