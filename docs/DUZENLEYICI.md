# Bölüm düzenleyici (12.52)

| Dosya | İş |
|---|---|
| oyun/duzen/duzen_liste.gd | palet, temalar, müzik, hava, patronlar (paylaşılan bölümde geçerli değerler yalnız bunlar) |
| oyun/duzen/duzen_veri.gd | harita, geri al, metin ve paylaşım kodu, şablonlar |
| oyun/duzen/duzen_depo.gd | user://bolumler/bNN.txt (en çok 20), dizin.cfg imzalı bitirildi işareti |
| oyun/duzen/duzen_denet.gd | hızlı denetim ve bot haritasıyla yol araması |
| oyun/duzen/duzen_dunya.gd | oyunun karoları ve HD çevresiyle durağan görünüm |
| oyun/duzen/duzen_oturum.gd | düzenleyici ile oyun arasındaki geçiş (Main.duzen, oyun_modu "duzen") |
| oyun/duzen/duzenleyici.gd, duzen_simge.gd | ekran, düğmeler, simgeler |

## Yeni nesne eklemek
DuzenListe.PALET ve AD'a harf, türü bölüm dosyalarında tanımsızsa EK_TUR'a `[tür, sayı]`, en.json'a adı. Simgesi için
testler/duzen_simge.tscn (pencere ister), sonra araclar/grafik/hd_oto/duzen_simge.py. Var olan bir harfin anlamını değiştirme:
eski kodlar bozulur. Biçim değişirse DuzenVeri.SURUM ve KOD_BASI artar, eski okuyucu kalır.

## Paylaşım kodu
`AH1-` + url güvenli base64( sha256'nın ilk 4 baytı, açık boy (2 bayt), deflate ile sıkıştırılmış bölüm metni ). Okuma sırası: uzunluk,
harf kümesi, özet, açık boy sınırı, o boyla sınırlı açma, sonra satır satır izinli anahtar, değer ve harf denetimi. Özet yalnız kopyalama
hatasını yakalar, imza değildir; güvenlik `metinden` içindeki izin listelerindedir.

## Sonraki iş: sunucuya yükleme
Şimdi yükleme yoktur, kod oyuncular arasında elle gider. Eklenirse:
1. firebase/worker'a `bolum.mjs`: POST /bolum (kod, en çok 12 KB; hesap başına günde 10), GET /bolum/ID, sırayla liste.
2. Sunucu kodu aynı izin listesiyle yeniden çözer (kosu_kural.mjs gibi ortak tablo) ve yalnız kendi ürettiği hâli saklar.
3. App Store 1.2 ve Google Play kullanıcı içeriği kuralları: ad süzme (AdSuz), her bölümde BİLDİR, yapanı engelle, 24 saatte inceleme,
   ekle ve kaldır yetkisi olan yönetim yolu, kullanım koşullarında madde.
4. Bölümü bitiren girdi kaydı da gönderilir ve GununKosusu gibi tekrar oynatılarak doğrulanır; "bitirildi" işareti cihazda tutulduğu için kanıt sayılmaz.
5. Bölümler puan, kredi ve başarım vermemeyi sürdürür. docs/MAGAZA_1190.md veri tablosuna yeni satır girer.
