# 13.9 · Geniş telefonda tam ekran

Ekran.en: bölümde çizilen genişlik (16:9'da 426, 20:9'a kadar 534). Kurallar, doğuşlar, patron alanı ve çevrimiçi oyun Dunya.VIEW (426) ile yürür; Ekran.en ve Kamera.kay (resmin sol kenarı ile dunya.cam arası) yalnız çizimde kullanılır, oyun mantığında okuma. Aynı tohumla bot sonucu geniş ve 16:9 ekranda bayt bayt aynı olmalı.

Ekrana bağlı çizim: köşe Kamera.kose(d.cam), genişlik Ekran.en; bütün ekranı örten ColorRect full rect ya da Ekran.TAM. vp içindeki 8 ve üstü CanvasLayer 426 birime göre dizilir, Ekran._ortala ortalar. Gösterge kendi alanındadır: pencere yeri için ekran.arayuz ve oyun_noktasi, dünya noktası için pencere_noktasi; ekran.resim yalnız geniş resimdir. Bölümün solunda görünen 4 karo ilk sütunun kopyasıdır (cevre64 KENAR). Menüler 16:9'dur, kenarlarını kenar.gdshader doldurur. Kacan: alan kenarında biten merminin resmin kenarına kadar süren görüntüsü.

Test: testler/genis.tscn; telefon görünümü: `--pencere 1042x481 --guvenli-alan 53,0,936,458 --dokunmatik-test`.

# 13.8 · Oyun içinde donma yok

oyun/cekirdek/isit.gd: ekran kartı her gölgelendiriciyi çizim türü başına (resim, çizgi, şerit, çokgen, örgü, kemikli gövde; ışıklı ve ışıksız) ayrı derler ve bunu ilk çizildiği karede yapar. Isit hepsini menüde ve bölüm perdesinin arkasında derletir. Yeni gölgelendirici ya da yeni çizim türü (Polygon2D, MeshInstance2D, toplamalı malzeme) gelince TABLO'ya ekle. Malzemeler `_malzemeler` içinde tutulur: bırakılırsa derlenenler silinir. Kodun içinde `Shader.code` ile bölüm gölgelendiricisi yazma, dosya yap.

Denetim (iPhone'un çizicisi): `DISPLAY=:99 godot --path . --rendering-method mobile -- --windowed --test-botu --bolumler 7 --acma --sessiz --kalite orta --kare-csv F`; F içindeki `derleme` sütunu oyun başladıktan sonra artmamalı.

Bölümün şarkıları (patron, öfke, ara patron, bölüm sonu) Ses.bolum_sarkilari ile arka planda yüklenir.

# 13.7.2 · Hata taraması

testler/menu_tur.gd bütün dron gövdelerinin, bir kaplamanın ve bir paketin ürün sayfasını da gezer, sağdaki satırların birbirine değmediğine bakar: ürün metni değişince on bir dilde çalıştır. Aynı ZaferPozu düğümü başka kahramana geçebilir; ona bağlı parçayı (kılıç, taret) `uygula` içinde gizle.

# 13.7.1 · Türkçe metin kuralı

Ekrandaki emir cümlelerinde nesne belirtme ekini alır: "Düşmanı yen", "Patronu yen", "Bölümü bitir". Sayı ya da "bir" gelirse ek almaz: "100 düşman yok et". Metin değişince anahtar on dil dosyasında da değişir.

# 13.7 · Özel günlerde menü

Etkinlik sürerken ana menüde kıvılcım yerine kar ya da konfeti yağar (Sezon.SUS, BaslikEkrani.Kivilcim) ve başladığı bir kez duyurulur (Sezon.duyur, `alinan` 16. bit). Yeni etkinliğe SUS satırı da ekle.

# 13.6 · Sezon yolu ve özel gün görevleri

game/sezon.gd (Sezon) ikisini de tutar, game/sezon_sayfasi.gd çizer (ana menüde SEZON). Olaylar Skor.olay'dan gelir; hak edilen ödülü `Main._sezon` menüde ve bölüm sonunda verir. Sezon UTC takvim ayıdır; adımın puanı `esik`, kredisi KREDI, son adımın ürünü URUN sırasındadır. Yeni etkinlik: ETKINLIK'e satır (tarihler çakışmasın, hediyesi bir raftaki `yol` alanlı ürün), adı on dile. `yol` alanı olan ürün satılmaz; sahip olunmadıkça ve o an kazanılamıyorsa mağazada görünmez. Sayaçlar Ayar.sezon ve Ayar.etkinlik, süzgeçleri suz_sezon ve suz_etkinlik; imzası bozuk kayıtta sıfırlanır. Tarihe bağlı sınamada `Magaza.sabit_gun` ver. Test: testler/sezon.tscn.

# 13.5 · Zafer pozları

oyun/oyuncu/zafer_pozu.gd (ZaferPozu): her kahramanın bölüm sonu pozu, var olan karelerle ve ışıklarla kurulur. `_poz()` kareyi, kaymayı, saydamlığı ve dönüklüğü verir; `_draw` ışıkları çizer; ATIS karelerinde ses çıkar. 136 kare sürer (main bölüm sonunda o kadar bekler), poz ayakta ve yerinde bitmelidir (testler/hd13.gd). OyuncuGorunum `dunya.zafer_kadraji` iken, Tanitim `zaferli` iken oynatır. Yalnız HD görünümde vardır, Erisim.sakin() açıkken yalnız silah kalkar. Yeni kahraman eklenince iki `match` bloğuna satır ekle.

# 13.4 · Seviye atlayan dronlar

`Ayar.dron_tecrube` gövde başına, dron yanındayken yenilen düşmanı sayar (düşman 1, ara patron ve patron 10); yalnız 1. oyuncuda, ağda ve DENE koşusunda değil. Eşikler ve büyüklük DronGovde.TECRUBE ve BUYUME; ışıklar DronGovde.Isik. Seviye yalnız görünüştür: mermi yeri, hızı ve hasarı değişmez. Kayıttan ve yedekten gelen değer Gorunum.tecrube_suz ile süzülür. Ağda seviye 79 numaralı paketin son baytıdır (Gorunum.ag_paketi).

# 13.3 · Silah kaplamaları

Raf `s_` (Gorunum.SILAHLAR, Ayar.silah_renk): tüfek yeni çizim olmadan boyanır. game/silah.gdshaderinc, assets/hd/silah/<atlas>.png maskesinin gösterdiği yeri `ton` (ve `ton2`, `desen`) ile kaplar. Maskeleri araclar/grafik/hd_oto/silah_maske.py üretir; kahraman ya da menü askeri çizimi değişirse yeniden çalıştır, `--bak KLASOR` ile bak. Bir resmin malzemesine `Gorunum.silah_giydir(malzeme, resim yolu, kimlik)`, oyuncunun taktığı `Gorunum.taktigi("s", no)`. Mağaza sekmesi birden çok raf taşıyabilir: `MAGAZA` içinde "sb" tüfek ve mermi, "vd" dron gövdesi ve rengi.

# 13.2 · Ağda görünen kozmetikler, mağaza puanı

Ağ oyununda her cihaz rafların (Gorunum.RAF) seçili sırasını 79 numaralı paketle öteki cihaza yollar: `Gorunum.ag_paketi`, `ag_al`, `Gorunum.ag`. Oyunun hesabı kozmetiğe bakmamalı (testler/kopma.tscn fark=0). RAF'a yeni raf hep SONA eklenir, ürün listelerinde sıra değişmez: numaralar iki sürümün ortak dilidir. Çizim için kahramanı `Gorunum.gorunen(no)` verir ("komando:gece"); oyun kuralı için `Gorunum.secili(no)`.

Puanlama: `Satin.puan_iste` Android'de Google'ın kendi penceresini ister (Satin.PUAN_BOLUM, her biri bir kez; eklentide ReviewManager). iPhone'da kendi penceremizle puan istemek App Store kurallarına aykırı; yalnız HAKKINDA > PUAN VER düğmesi var. Eklenti derlemesi: araclar/odeme_eklentisi/OKU_BENI.txt. Bellek yetmezse gradle'a -Xmx2600m ver.

# 13.1 · Çizilmiş dronlar

Yardımcı dronun gövdesi oyun/oyuncu/dron_govde.gd (DronGovde.TUR: mermi hücresi, mermi boyu, renk, namlu, kare hızı). Çizimler kullanıcının: araclar/grafik/hd_oto/nano131 (dron.jpg uçuş, saldiri.jpg saldırı, mermi.jpg siyah zeminli mermiler; 3x2, aynı sıra). `dron.py [ad...]` atlasları assets/hd/dron'a yazar; kanat çokgenleri KANAT tablosunda, kanat çırpma, pervane ve ışık orada pişirilir. Yeni atlasın .import dosyası: compress/mode=1, lossy_quality=0.92, mipmaps/generate=true.

Mağaza rafı v_ (Gorunum.GOVDELER, Ayar.dron_govde), DRONLAR sekmesinde renklerle birlikte durur (12 kart, dolu). Standart gövde (gv_gozcu) yalnız HD görünümde çizilir, 8/16/32 bit eski dronu kullanır; satın alınan gövde her görünümde çizilir. Mermi `Mermi.giydir` ile yalnız resim ve renk değiştirir: yer, hız ve hasar her gövdede aynı kalmalı. Sesler dron_* (araclar/ses/efektler.py). Bütün satılık raflar `Magaza.TUMU`.

# 13.0 · Mağaza denetimi

Mağazanın kayıttan ve bulut yedeğinden dönüşü: `XDG_DATA_HOME=/tmp/veri_mk godot --headless --path . res://testler/magaza_kayit.tscn -- --sessiz --kayit-dene`. Bütün mağaza 17750 kredi, 40 ürün; normal zorlukta bir hikâye turu yaklaşık 4600 kredi verir. Mağaza sayfasının 13.0 yenilikleri (11 dil) docs/MAGAZA_SAYFASI.md içinde.

# 12.85.4 · Koleksiyon ödülleri

`Magaza.ODUL`: [ürün sayısı, kredi ya da satılmayan ürün]. Verilen ödül sayısı `Ayar.koleksiyon_odul` (kayıtta ve bulut yedeğinde). Mağaza açılınca ve satın alınca `odul_ver` çalışır. Satılmayan ürünün `fiyat` alanı yoktur (efsane, iz_gok). Yeni satılık ürün eklenince ODUL'un son sayısını bütün ürünlerin sayısına eşitle, testler/magaza.gd denetler. Gökkuşağı mermi yalnız yeşil ile mor arasında döner: kızıl ve turuncu düşman mermisidir.

# 12.85.3 · Üçüncü yetenek yuvası, mıknatıs, şans tılsımı

Takılabilen yetenek sayısı `Magaza.sinir()` (2, YETENEK YUVASI alınınca 3). `yuva` satın alınır ama takılmaz. Üründe `"dene"` listesi varsa DENE koşusunda onlar açılır. Mıknatıs ve tılsım oyun/mekanik/dusen_esya.gd içindedir; DENE koşusunda görünsünler diye yalnız o ikisinde eşya düşer (kredi düşmez). Sınamada günün fırsatı `Magaza.sabit_gun` ile sabitlenir. Yetenek listesi 15 karttır (5x3), 16. kart sığmaz.

# 12.85.2 · Fırsatlar, paketler, telsiz sesi

Mağazanın tek kapısı `Magaza`dır ve ürünün tam kimliğini alır (y_ yetenek, p_ paket, g_ kahraman, r_ b_ z_ d_ raf): `bilgi`, `sahip`, `takili`, `fiyat` (indirimli), `indirim`, `al`, `tak`. Fiyatı başka yerden okuma. `gunun()` UTC gününe göre üç fırsat verir; her ürüne sıra gelmesi için liste boyu 7'nin katı olmamalı (testler/magaza.gd denetler). Paket fiyatı sahip olunmayan ürünlerin toplamından hesaplanır. DENE paketin bütün ürünlerini açar (`Magaza.denenen`).

Telsiz sesi motorun metin okumasıdır (project.godot audio/general/text_to_speech). Android'de okuma motoru ancak manifestteki TTS_SERVICE sorgusuyla görünür; onu addons/AtesHattiOdeme dışa aktarmada ekler. Gerçek ses sınaması: testler/telsiz_ses.tscn (ekran ve ses motoru ister, --headless olmaz).

# 12.85.1 · Mağaza rafları: izler ve dronlar

Yalnız görünüşü değiştiren ürünler `Gorunum.RAF` tablosundadır: ön ek -> [Ayar alanı, ürünler] (r_ kıyafet, b_ mermi, z_ atılma izi, d_ dron). Takılı olan `Gorunum.takili("b")`, rengi `Gorunum.ton("b", oyuncu_no, asil)` (2. oyuncuda ve ağda asil), boyaması `Gorunum.ton_malzeme(ton, oz)`. Yeni raf: listeyi yaz (ilki fiyatı 0 olan standart), RAF'a, Ayar alanına (okuma ve yazma), BaslikEkrani.MAGAZA ve RAF_ACIKLAMA'ya ekle, MenuKart ve Tanitim'e resmini koy. DENE koşusunda ürünün tam kimliği `Magaza.deneme` içindedir (y_ dahil). Kahraman çizen kart önce ağaca eklenir, sonra `kur` çağrılır. Ürün sayfasının fotoğrafı: `--baslik-sayfa urun --baslik-urun z_atl_gok`. Plan docs/PLAN_13.md.

# 12.85 · Kısa dokunuşla geçilen çukurlar

Telefonda kısa dokunuş yaklaşık iki kare zıplatır, tam basış üç buçuk kare. Ölümcül çukurun üstündeki köprü zeminden üç kare yukarıdaysa önüne iki kare yükseklikte basamak koy ve köprüyü çukurdan en az üç kare önce başlat. Bot hep tam basar, bunu yakalamaz: testler/kisa_zipla.tscn (yeni yer YER tablosuna, gerçek bayrak sütunundan başlayarak). Bölüm metni değişince `--bolum-yap` bütün sahneleri yeniden yazar; yalnız değişen bölümün .tscn dosyasını bırak. Harita değişikliği Yerel.SURUM artırır.

# 12.84 · Zengin mağaza

Ürün kimliği önekleri: `y_` yetenek (Magaza.LISTE), `g_` kahraman, `r_` kıyafet rengi (Gorunum.RENKLER), `b_` mermi rengi (Gorunum.MERMILER, kimlikler `iz_` ile başlar). Kimlikler bütün Gorunum tablolarında tek olmalı, hepsi `Ayar.gorunum_acik` içinde durur. Mermi rengi `Gorunum.mermi_tonu(oyuncu, özgün)`: yalnız 1. oyuncu, ağda kapalı; kızıl ve turuncu ekleme, düşman mermisiyle karışır. Yeni yetenek: LISTE satırı, `Magaza.var_mi("id")` kancası, kart.py içinde `y_<id>` işlevi, adı ve açıklaması on dile. Mağaza toplamı KREDI_TAVAN'ı (Yedek) geçmesin.

# 12.83 · Dokunmatik sonuç ekranları

Bölüm dışı ekranlarda dokunmatik düğme gerekiyorsa `DokunKatman.kur(kök, [[Rect2, yazı, değer, vurgulu], ...])` kullan (OYUN BİTTİ, görev sonucu, ad girişi, Son Frekans); "DURAKLAT'a bas" yazma. Yazısı boş girdi yalnız dokunma alanıdır. Test: testler/dokun_ekran.tscn.

Otomatik ateş her yerde açık gelir (`seri_atis` anahtarı). `evren_derinlik.gd` UFUK_BAS manzaranın bölüm başındaki yerini kaydırır (7. bölümün bayrağı).

# 12.82 · Promosyon kodu

Ana menü > PROMO KOD: game/promo_sayfasi.gd (Yerel panelinde), `Satin.kod_kullan` mağazanın kod sayfasını açar (`Satin.KOD_ADRES`). Kod oyunda denetlenmez ve listelenmez; ürün olağan satın alma yolundan gelir. Android'de oyuna dönüşte `yenile` çağrılır. Kod oluşturma ve sunucu notu: docs/PROMO_KOD.md. Test: testler/promo.tscn `-- --menu --sessiz --satin-sahte --god`.

Eğitimde silah ısıtma görevi yoktur; ısı sistemi oyunda aynen durur.

# 12.81 · Kahraman renkleri ve belgeler

Komando'nun kıyafeti `Gorunum.RENKLER` (mağazada RENKLER sekmesi, ürün kimliği `r_<renk>`). Seçim `Ayar.renk`, alınanlar `Ayar.gorunum_acik` içinde. Yalnız görünümdür, ağa gitmez. Yeni renk: RENKLER, KIYAFET, ISIK ve VURGU tablolarına birer satır, adı on dile. Bir kahramanın rengini `Gorunum.renk(id)` üzerinden oku; "komando" anahtarı renk tablolarında yoktur. Krediyle satılan her yeni kimliği `Gorunum.satilik` tanımalı (kayıt güvenliği ve yedek buna bakar).

Oyuncuya giden metinler OKU_BENI.txt ve KAYNAKLAR.txt: menü, tuş, yazı tipi, kitaplık ya da müzik değişirse ikisini, HAKKINDA sayfasını (BaslikEkrani.JENERIK) ve jenerik.gd'yi birlikte güncelle. Windows paketine `lisanslar` klasörü girer: addons/webrtc_native/LICENSE.* ve assets/yazi/*OFL.txt. Eski plan ve devir notları docs/arsiv içinde.

# 12.80 · Mola ayarları, sahne geçme, ateş düğmesi

Mola menüsündeki AYARLAR `Main.mola_ayar`: BaslikEkrani `molada` ile yalnız ayar sayfasını açar, açıkken `Dunya.ayarda` tuşları keser. Bölüm içinde değişmemesi gereken ayar AyarTablosu.sekmeler `molada` listesine girmez; ağ oyununda düğme yoktur.

Sahneler (hikâye, harita, geçiş, jenerik): START her zaman bütün sahneyi geçer; dokunmatikte sağ üstteki geçme düğmesi ya da ekrana basılı tutmak (Dokunmatik.TUT). Oyun içi telsiz: kutuya dokunuş sonraki satır, ATLA hepsi (`TelsizKutusu.tikla`); duraklatma düğmesi konuşmayı geçmez. Yön kolunun çevresi kutudan önce gelir. Test: testler/mola.tscn.

Asansör ve kayan platform sesi `HareketliZemin.motor_sesi` ile yalnız üstünde oyuncu varken çalar.

Ateş düğmesi kullanıcının çizimi: araclar/grafik/hd_oto/ates_dugme.py -> assets/hd/arayuz/ates.webp.

# 12.79 · Patron hasarı, eğitim alanı

Patron hasarı tek yerden geçer: `PatronTemel.hasar_payi` canın en erken kaç saniyede biteceğini sınırlar (EN_AZ_SURE; az görünen patronda `birikim` yüksek), `zirh_vur` zırha ya da kırık parçaya gelen merminin SIZAN payını en yakın silaha geçirir. Yeni patronun `vur` işlevi zırhta Isabet.sekme değil zirh_vur çağırmalı, kapanan silahı varsa `_acik` yazmalı: hasarsız isabet kalmamalı.

Eğitim bölümlerde değil, ilk oyundan önce ayrı alandadır (oyun_modu "egitim", `EgitimGorevleri.alan`); `_bolume_git` açar, `_on_finished` seçilen bölüme döner. Test: testler/egitim.tscn `-- --bolum 1 --egitim --sessiz`.

`Main._hazir_olunca_ac`: dokular ve gölgelendiriciler hazır olana dek (en çok 4 sn) oyun perdenin arkasında durur; eşli oyun beklemez.

Eşli oyun: ışık ve parçacık yalnız kaliteye göre açılır (Ayar.hd_etkin), o dallarda global randf/randi kullanma, Parcacik.rng kullan. Test: testler/kopma.tscn, bir tarafa `--gorev 9 --pilli`.

# 12.78 · Mağaza görüntüleri

Mağaza ve README görüntüleri: `araclar/magaza/anlar.txt` (10 an, en güçlüsü önce); menü resimleri `--baslik-sayfa ana|modlar|hazir --pencere-resmi`. README kopyaları docs/gorsel (1280x720). Mağaza metinleri ve sürüm notları docs/MAGAZA_SAYFASI.md. Kişi adları testler/ceviri.gd NOTR listesindedir.

# 12.77 · Son denetim

Kör Salyangoz'un uyarı süreleri `ayar["hucum"]`, `ayar["hortum"]` içinde. Patron zorluğunu ölçmek için tek bölümü altı tohumla koş; patron başına bir ölümün altı normal modda iyi hedeftir.

# 12.76 · Sadeleştirme

Yedek etiketi: yedek-12.75. Aynı gövdeli işlev ya da kullanılmayan metin eklememek için PatronTemel'e (`_warn`, `can_kati`) bak.

# 12.75 · İdman rekorları

PATRON İDMANI en iyi süresi Skor.sayac "id:<bölüm><ara|patron>" (kare), vurulmadan yenme "idh:..." (DusmanDosyasi.idman_kaydet).

# 12.74 · Kayıt güvenliği

Kayit nesne taşıyan cfg dosyasını (`Object(`, `Resource(`) çözmeden reddeder. Kullanıcı verisi yalnız Kayit üzerinden okunur ve yazılır. JSON'dan gelen sayı ondalıklıdır (`1 in [1.0]` yanlış): dizi sayaçları Skor.sayac_oku ile okunur.

# 12.73 · Başarım bildirimi

BasarimBildirimi patron kartı ya da ipucu şeridi varken bekler (Gosterge.mesgul). _process ile yer değiştiren arayüz düğümünde fizik ara değerlemesini kapat, yoksa görünür olduğu ilk karede (0,0)'dan kayar.

# 12.72 · Taşmayan yazılar

testler/ceviri.tscn oyun içi tek satır yazıların (patron kartı, notlar, öğütler, başarımlar) genişliğini on bir dilde ölçer ("TAŞAN" satırı hatadır). Patron kartı uzun satırı küçültür; uçan yazı göstergenin altına yükselmez.

# 12.71 · Arka duvar, bayraktan devam

İç mekân duvarı ("duvar" karosu) ortak gri çizimden gelir: tas_duvar_doku (doğa temaları), metal_duvar_doku (SANAYI), izgara; duvar64.gdshader temanın kendi duvar rengine boyar. Üretim: araclar/grafik/hd_oto/duvar.py.

Devam eden oyuncunun zemini bayrağın kendi katından aranır (Dunya._test_ust); Oyuncu._dogus_yap ayağı zemine gömülüyse yukarı alır. testler/surdur.tscn adım 2 her bölümün her bayrağından devam eder. Görsel tarama: testler/tarama.tscn (her bölümden fotoğraf).

# 12.70 · Takılmasız doku hazırlığı

HD görüntülerin küçültme ve mip üretimi `CizHD.isle` ile arka iş parçacığında biter (OnYukleyici kuyruğu), ana iş parçacığı yalnız dokuyu kurar. Başka düşmanın içinden çıkan yaratık (BULASIK, yumurta, yürüyen kovan) bölümün tür listesine eklenmeli, yoksa ilk doğduğu karede 30 ms takılır. Ölçüm: `--kare-csv` içinde ms - bot_ms; bölüm ortasında 16 ms üstü kare olmamalı.

# 12.69 · Ses sınırlayıcı

Studyo.kur ana hatta AudioEffectHardLimiter kurar (tavan -0,5 dB): müzik -11 LUFS, sekiz efekt üst üste binince tepe kesiliyordu. Ses kaydı ve ölçümü: `--write-movie X.avi` ile bot koşusu, tepe 1,0 olan örnek kalmamalı. Yeni ses dosyası: müzik -12 ile -10,5 LUFS arası.

# 12.68 · Renk görüşü, mermi halkası

AYARLAR > GÖRME (eski IŞIK sekmesi, kimliği hâlâ "isik"). Renk düzeltmesi son görüntüde yapılır: hd2d.gdshader `goz` (0 kapalı), hem oyun hem arayüz katmanında. Mermi halkası DusmanMermisi.Halka; yeni düşman mermisi DusmanMermisi'nden türemiyorsa halkayı kendi eklemeli.

# 12.67 · Tuş atama

Tuşların tek kaynağı game/tuslar.gd: `Tuslar.klavye` ve `Tuslar.kol` (eylem -> tuş listesi; ilk tuş ipuçlarında görünür). Ayar yükler, `uygula()` InputMap'i kurar; TusIpucu ve iki kişilik okuma (Main._oyuncu_tuslari) aynı tabloyu okur. Atanan tuş başka eylemdeyse iki eylem yer değiştirir, hiçbir eylem tuşsuz kalmaz. Ekran yazısında tuş adı yazma, {jump} gibi işaret kullan. Test: testler/tuslar.tscn.

# 12.66 · Düşman dosyası, karne

EN İYİLER > DÜŞMANLAR sayfası DusmanDosyasi.DOSYA tablosundan ([düzenleyicideki harf, türler]) kurulur; simge DuzenSimge'den gelir. Öğüt, düşmanın betiğindeki gerçek davranışa uymalı. Sayaçlar Skor.sayac içinde: "av:<tür>", "dus:<tür>" (patronda "tür@bölüm"), "patron", "t:<sure|olum|vurulma|atis|isabet>"; Dunya sahneden çıkarken Skor.oyunu_say yazar. Hepsi bulut yedeğindedir.

# 12.65 · Ölüm ipucu, patron idmanı

game/dusman_dosyasi.gd: `bilgi(sebep, bölüm)` ölüm sebebini (Oyuncu.vur) [ad, öğüt] yapar; `Dunya.dusuren` ve `Dunya.ogut`, `Main._dusuren_yaz` kullanır. Yeni düşman, tuzak ya da patron eklenince DUSMAN / PATRON tablosuna satır ekle. PATRON İDMANI da PATRON tablosundan kurulur (meydan görevi, kimliği "idman"): madalya, kredi ve rekor vermez. Test: testler/idman.tscn (53 patronun hepsi).

Patron canı `PatronTemel.can_kati()` ile çarpılır (zorluk, iki kişide 1,6 kat). Yeni patronda doğrudan Ayar.d("patron_can") okuma.

# 12.64 · Takılana yardım

Main._olum_yerleri hikâyede ölüm yerlerini tutar, Dunya.takildi aynı 200 pikselde üçüncü ölümden sonra true olur, Oyuncu._dogus_yap fazla kalp ve koruma verir. ZOR, TEK VURUŞ, bot ve öteki modlarda kapalıdır; ağ oyununda bölüm başında boşalır (iki taraf eşit kalmalı). Yedek.topla `yer` alanında Surdur kaydını taşır (Marshalls, nesne kabul etmez). Bölüm sayısı sınırı için Hikaye.SON kullan. Test: testler/surdur.tscn.

# 12.63 · DEVAM ET ve 120 Hz

game/surdur.gd (Surdur) hikâyede kalınan yeri imzalı user://surdur.cfg içinde tutar. Yazan yerler main.gd: `_yer_yaz` (bölüm başı, kontrol noktası, bölüm sonu, oyun bitti), `yer_birak` (menü, arka plan, kapanış: yalnız can ve silah güncellenir, can artmaz). Açan `_yer_ac`. Arcade, meydan okuma, koşu, düzenleyici, ağ oyunu ve bot yazmaz. Bölüm sayıları `tasinan.ist` ile taşınır (Dunya.SAYILAR); derece ya da krediyi etkileyen yeni sayaç eklenirse oraya da yaz. Test: testler/surdur.tscn (iki adım, komutu dosyanın başında).

iPhone çizicisi Metal'dir (Mobile): export_presets.cfg içindeki iki iOS ayarının `additional_plist_content` alanı `godot_cmdline` ile `--rendering-method mobile` verir. OpenGL (Compatibility) ProMotion ekranda 120'ye çıkamıyordu. Metal açılamazsa motor OpenGL'e döner; proje ayarı bu yüzden gl_compatibility kalmalı. Yeni gölgelendirici iki çizicide de denenir: `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json godot --rendering-method mobile ...` (mesa-vulkan-drivers).

Tank: SELECT ile inilir (dokunmatikte düğme mor çıkış okuna döner), merdivenin önünde YUKARI tutunca doğrudan merdivene geçilir. Merdivendeki oyuncuya KOLAY ve NORMAL'de piyade ateş etmez, tepeye varan 1,2 sn korunur. Test: testler/arac_merdiven.tscn.

EkranHizi.kis_dene telefonda 90/120 Hz tutmayınca Ekran.ic'i düşürür; `_androidden_iste` ekran kipini ister (gerçek cihazda denenmedi). FPS göstergesi: `[hedef / ekran Hz, çizim yüksekliği]`.

# 12.61 · Lobi ve arkadaşlar

Ana menüde iki giriş: "lan" (AĞ OYUNU) `Yerel.ac()` ile LOBİ, "arkadas" `Yerel.ac(true)` ile ARKADAŞLAR sayfasını açar (`Lobi830.lobide`). Lobi `_lobi_tazele` ile `public` (açık odalar) ve `lobi` (bekleyen oyuncular) düğümlerini okur; oyuncu kendini 40 sn'de bir `lobi/<uid>` altına yazar, sayfadan çıkınca siler, 90 sn'den eski kayıt gösterilmez. `lobi` kuralı firebase/database.rules.json içindedir ve canlıya ayrıca yüklenir; yüklü değilse liste boş kalır, oyun bozulmaz. Arkadaş sayfası `tazele`: davet ve istek 5 sn, durum 20 sn. Oturum açılamazsa (`cevrimdisi`) ilk sayfa yerel ağdır (`yerel_ag`).

Hazır odasında ev sahibi GÖREVİ BAŞLAT'a basınca hazır sayılır, konuk hazır olunca oyun kendiliğinden başlar; ağ iletileri değişmedi. Düğmeler LevhaStil ile menünün levhalarını kullanır.

Dokunuş `Yerel.girdi` içinde elle işlenir: liste düğmesi parmak kalkınca basar, sürükleme listeyi kaydırır. iOS klavyesini açarken imleç yeri mutlaka verilir (`virtual_keyboard_show` son değişkenleri), yoksa klavye yazıyı silemez.

Test: testler/lobi_foto.tscn (her dilde sığma, fotoğraf, parmakla kaydırma), testler/lobi_iki.tscn (iki süreç, gerçek sunucu; emülatörde `--firebase-test --lan-dene ev /tmp --lobi-kural` yalnız oyuncu listesini sınar), firebase/test_rules.py. App Store inceleme metni 12.57'nin yolunu (NETWORK PLAY > ONLINE) anlatır; yeni yapı incelemeye giderse güncelle.

Oyun simgesi: araclar/grafik/hd_oto/simge.py, nano1262/simge.jpg çiziminden bütün platformların simgesini üretir (12.62).

Windows paketi: `application/modify_resources` açık kalmalı, yoksa exe Godot simgesiyle çıkar.

# 12.60 · iPhone'da dokunuş gecikmesi

`window/ios/hide_home_indicator` kapalı kalmalı: açıkken iOS, kenar hareketlerini erteleme ayarını (suppress_ui_gesture) yok sayar ve ekran kenarındaki dokunuşu bekletir; yön kolu ve ateş düğmesi oradadır. `testler/dokunus_hizi.tscn` dokunuştan yürüme, zıplama, ateş ve atılmaya geçen fizik karesini ölçer (yürüme, zıplama ve ateş 1, atılma en çok 2).

Yeni ekran yazısından sonra `testler/ceviri.tscn` çalıştır: ayarların bütün değerlerini ve betiklerdeki Türkçe metinleri on dilde arar (Türkçe harfi olmayan sözcükleri betikte göremez). Japonca ya da Korece değişince yazi_cjk.py.

# 12.59 · Piksel taraması, trenin geri dönüşü

`testler/piksel_tara.tscn` bot oynarken görünen her dokunun birim başına piksel sayısını ölçer; yeni çizim eklenince ilgili bölümde çalıştır (komut dosyanın başında, "PIKSEL TARA hata=0" olmalı). Kodla çizilenleri ölçemez, CIZIM satırları olarak listeler.

Tuş ve kol simgeleri, tren tekeri, piston kolu: araclar/grafik/hd_oto/parca59.py. Simge yalnız TusIpucu.ciz ile çizilir. İnce geçitlerin (fizik kodu 1) altını cevre64.gd Kiris çizer, eski karo maskelenir. TrenVagon alt satırı bölümün boyundan bulur ve aktörlerin hemen altındadır.

# 12.58 · Sabit yön kolu, çizilmiş eşyalar

Telefonda yön kolu varsayılan olarak sabittir (`kol_sabit` kaydı; eski `sabit_kol` okunmaz). Dokunmatik iOS'ta titreşim motorunu 600 karede bir açık tutar. Düşen eşyalar: esya.py -> assets/hd/esya.webp, sıra çanta, kask, kredi. poz.py `govde`: elle verilen gövde sınırı; `yerine`: çizimde ayrı olmayan kemik eşiyle gider (yazılmazsa o kemik gövdede kalır ve hızlı harekette parça koparır).

# 12.57 · Kullanıcının çizimleri: on patron, üç kahraman, altı ufuk

Kaynak çizimler: araclar/grafik/hd_oto/poz/kaynak (patronlar), kahraman (A..D sayfaları), nano1251/ufuk_NN.jpg. Hepsi önce sr.py ile 4 kat büyütülüp bir klasöre konur, betikler o klasörü okur.

- Patron: `poz.py AD KLASÖR`. Çizilmiş pozlu altı patronun (komiser, muhafiz, iki_ayakli, kovan_zihni, biyo_cekirdek, tohum_kovani) gövdesi "kati", yürüyüşü çoğunda hâlâ kesilmiş kukladır; ilk parça kopunca adı ~ ile biten diziler oynar. Büyük atlas AD_2.webp'ye taşar. Tırpan: tirpan_cizim.py şerit karelerini değiştirir, kutular özgün şeritten okunur.
- 3. perdenin üç patronu (kusatma_yuruteci, yildirim_topu, ilk_zihin) iskeletini, kutularını ve saldırılarını eski patrondan alır, çizimi `IskeletSerit.cizim_adi` ile kendi atlasıdır (`Uyanis.uyandir`'in son değeri). Tablodaki `es` eski kutu ve namlu noktalarını yeni çizime taşır.
- Kahraman: `kahraman_atlas.py KİMLİK KLASÖR` dört atlası, menü resmini (assets/hd/menu/asker_<kimlik>.webp) ve portreyi yazar. Sayfalar komandonun atlasıyla aynı kadrajdadır; kareyi aşan namlu sıkıştırılır. Kızıl yeniden üretilince ardından `kizil_kilic.py` çalıştır: savururken sırttaki kılıcı silen yamalar.
- Ufuk 22–27: `perde3.py ufuk KLASÖR`, sonra `harita` ve `panel`.

# 12.48 · Diller

Diller Dil.ADLAR'da; metin assets/dil/<dil>.json içinde Türkçesiyle aranır, yoksa İngilizcesi. Betikte `if Dil.ingilizce()` yazma: tek metin `Dil.cevir("...")`, iki dilli tablo `Dil.iki(tr, en)`. Yeni metinden sonra `python3 araclar/metin/dil_kaynak.py` her dilde eksik sayısını yazar, `DIL DOSYA` eksikleri çıkarır, `--al DIL DOSYA` çeviriyi denetleyip ekler. ja ya da ko değişince `araclar/grafik/yazi_cjk.py` çalıştır. Satır bölme yalnız `Yazi.sar` ile. Denetim: testler/menu_tur.tscn her dilde.

# 12.47 · Bulut kaydı ve satın alma

game/yedek.gd (Yedek.topla, Yedek.uygula: kayda alan eklenince sınırıyla ikisine de ekle), game/kayit_sayfasi.gd (menü kimliği "kayit"), firebase/worker kasa.mjs ve satin.mjs. Satın alınan kalıcı ürün yedeğe girmez. Uçlar, gizli değişkenler ve testler: docs/SUNUCU.md; oyun merkezi: docs/PLATFORM_SKOR.md. Test: testler/yedek.tscn, testler/satin.tscn, firebase/worker içinde node testleri.

# 12.46 · Fotoğraf modu

game/foto.gd (FotoModu): mola menüsünden açılır, bütün girdi Ekran._input'tan ona gider, oyunun durumuna dokunmaz. Yakınlaştırma vp.global_canvas_transform iledir. Android kaydı MediaStore, iPhone'da sistem yolu yok. Test pencere ister: testler/foto.tscn `-- --bolum 5 --god --sessiz [--cikti KLASOR]`.

# 12.45 · Kopma ve birebir dünya

Eşli oyun birebir tekrarlanır: dünya fizik adımında, boş World2D'de kurulur; bekleme kararı yalnız FizikKapisi'nden verilir. Oynanışta duvar saati ve SceneTreeTimer kullanma, sayaç adım içinde azalsın. Oynanış değişince iki süreçli testler/kopma.tscn (docs/AG_1245.md): `ortak=50 fark=0 düzeltme=0` vermeli.

# 12.44 · Rastgele koşu

oyun/kosu: kosu.gd akış (Main.kosu, oyun_modu "kosu"), oda.gd oda türleri ve kapı (Dunya.mevzi), gucler.gd güç tablosu, kosu_guc.gd etkiler (Dunya.gucler, öteki modlarda null), etki.gd yanma/donma, secim.gd kart ve kapı ekranı, ozet.gd koşu sonu. Odalar kesitler.json'dan kurulur (bölüm metinleri pakete girmez); bölüm metni değişince `python3 araclar/kosu_kesit.py` (`--denetle`), sonra testler/kosu.tscn. Yeni güç: gucler.gd TABLO satırı, kosu_guc.gd kancası, en.json, testler/kosu_guc.gd. Oda zorluğu Ayar.oda_deger ile yazılır, koşu bitince boşaltılır. Seçimler tohum üreteçlerinden gelir. Deneme: --kosu TOHUM [--kosu-oda K] [--kosu-guc ad,ad] [--kosu-tur baskin]; botla --test-botu --kosu TOHUM --hiz 8.

# 12.43 · Günün koşusu

game/gun_kosu.gd (GununKosusu, Main.gun_kosu, menü kimliği "gunkosu"), game/siralama.gd liste, firebase/worker/kosu.mjs sunucu. Koşu girdi kaydıyla birebir tekrarlanır; denge sınırları gun_kosu.gd ve worker/kosu_kural.mjs içindedir, birlikte değiştir. Oynanış değişince testler/gun_kosu.tscn. Sunucuyu kurma ve günlük denetim (araclar/kosu_denetle.py): docs/SUNUCU.md.

# 12.42 · Mağaza

Mağaza kartları kart.py ile üretilir (y_<yetenek>, kahraman). Karta basınca `BaslikEkrani.urun` ürünüyle "urun" sayfası açılır. DENE `Meydan.deneme(urun)` koşusudur: Magaza.deneme ve Gorunum.deneme yalnız o koşuda doludur, `_show_title` boşaltır; kredi, madalya ve rekor yazılmaz. Fiyatı olan kahramanın `fiyat` alanı vardır. Test: testler/magaza.tscn `-- --menu --sessiz --god`.

# 12.39 · Kahramanlar

Kahraman verisi `Kahraman.LISTE`: silah, kalp, hız, bekleme (`ara`), pelerin boyu, parçalar. Listede olmayan görünüm Mavi gibi oynar. Parçalar `KahramanParca.guncelle(sprite, kim, kare, sol)` ile takılır; kare adı harf + sıra (k komando, a kosu10, n nisan12, t tirman05, m0 menü askeri). Üretim (araclar/grafik/hd_oto): kahraman_capa.py, kahraman_parca.py pelerin, kahraman_parca.py parca; poz sayfası testler/kahraman.tscn `-- --resim KLASOR`. Parçalar komandonun kızıl/gri/mavi paletinde boyanır, rengi Gorunum.giydir verir; kahraman `hd.giy(id)` ile değişir. Kendi çizimi gelince assets/hd/kahraman/<id>_<atlas>.png yeter. Patronda `op(o)` görünmez oyuncunun son görülen yeridir: yalnız nişanda kullan, değme denetiminde global_position. SilahVerisi: `dusus` yay, `omur` menzil.

# 12.38 · Kesilmiş kukla patronlar

Altı patron yeni çizim olmadan, var olan HD çizimden kesilen parçalarla oynar: poz/<ad>.json içinde `dur.katman` parçaları tanımlar (k, kes, dol, cikar, kaynak, kaydir, kopuk), öteki pozlar `aci` ile yazılır (kemik -> [derece, x, y, boy]), `temel` hepsine eklenir. `ik` tabanı yerde tutar, dizi PozOrgu._bacak hesaplar; `yuruyus` sekiz adımı üretir. Ara hareketler: "Topar", "Sersem", "inis", "<hareket>!" (geri tepme). Önizleme: `poz.py AD KLASOR --bak X.jpg [pozlar]`; "UZAK" yazarsa ayak yetişmiyor. Çizim ölçüsü değişince `es` noktalarını düzelt. Parça kutusu gövde kenarına ulaşmalı. Tırpan'ın çizilmiş kareleri: tirpan_cizim.py; DURUS yalnız görüntüdür. Test: testler/poz38.tscn.

# 12.37 · Dokunmatik

`Dokunmatik._hangi` parmağın bastığı düğmeyi seçer: YAKALA kenar payı, `_kayma` alışılmış sapma (çizim yerinde kalır). Birim en çok MM_EN_COK milimetredir. `Dokunmatik.vurgu` eğitimin istediği denetimi parlatır, `_tikla` titreşimi Ayar.dokunma_titresim'e bakar. Test: testler/mobil.tscn (komutlar testler/mobil.ps1 içinde); dokunuş hatası binde 10'u aşmamalı.

# 12.36 · Eğitim ve gösteri

Eğitim görevleri `EgitimGorevleri.GOREVLER` sırasındadır. `sektir` ve `sogut` görevlerinde `Tanitim` (game/tanitim.gd) yanda gösteri oynatır; yeni gösteri SURE tablosuna ve _draw'a eklenir. Alıştırma mermisi `alistirma` metasını taşır, can yakmaz. `Tabanca.alistirma` yalnız soğutma görevinde açıktır. Test: `godot --headless --path . --fixed-fps 60 res://testler/egitim.tscn -- --bolum 1 --egitim --sessiz`.

Kiriş (kiris.gd) yüksekliğini en yakın oyuncunun ayağından alır. Kaçışı olmayan tehlike yazma: her zeminde yatarak ya da zıplayarak kurtulma yolu kalmalı.

# 12.35 · Kartlar ve kahraman kıyafetleri

Mod kartları araclar/grafik/hd_oto/kart.py ile oyunun kendi çizimlerinden kurulur (`python3 kart.py [ad...]`); kullanıcı kart çizerse aynı adla assets/hd/kart'a konur. Kahramanların kıyafeti Gorunum.KIYAFET tablosudur (pelerin, zırh, kumaş, vizör, desen); game/kahraman.gdshaderinc boyar, `Gorunum.giydir(malzeme, id)` verir. Menüdeki büyük asker, oyundaki kahraman, portreler ve gösterge aynı tabloyu kullanır. Yeni kahraman çiziminde kızıl pelerin ve omuz, gri zırh, mavi vizör kuralına uyulursa sekiz renk kendiliğinden çalışır.

# 12.34 · Menü düzeni

game/baslik.gd: `_sayfa_verisi` sayfanın düğmelerini, `_yerlesim` yerlerini verir; `_sec` işi, `_degistir` oklu değeri yapar. Yeni sayfa: BASLIKLAR + GERI_SAYFA + _sayfa_verisi. Yeni mod: MODLAR ve MOD_AD'a kart, assets/hd/kart/<kimlik>.webp (araclar/grafik/hd_oto/kart.py), ACIKLAMA'ya açıklama. Ayarlar tablosu game/ayar_tablosu.gd (AyarTablosu.T ve sekmeler). `izgara` sayfalarda dört yönde gezilir, satir -1 sekme şerididir. Her ekrana ana menüden en çok iki dokunuş: bunu bozma.

testler/menu_tur.tscn bütün sayfaları gezer, taşan ve çakışan yazıyı bulur, çevirisi eksik metni yazar: `godot --headless --path . --fixed-fps 60 res://testler/menu_tur.tscn -- --menu --sessiz --dil en` (pencereyle ve `--cikti KLASOR` ile fotoğraf). Diller Dil.ADLAR'da; assets/dil/<dil>.json, olmayan metin İngilizceye düşer.

# 12.33 · Denge

Hedef: normal modda bot her bölümde ortalama 2 ile 5 kez ölür. 12.33'te yumuşayanlar (yalnız KOLAY ve NORMAL; ZOR eski değerinde): spor patlaması dört çapraz mermi (düz şeritler güvenli), bataklık gazı kısa kalır, sinyal kirişi 84 kare önceden uyarır, Ele Geçmiş Avcı'nın sporu ve canı, Kaf Kapısı'nın halka aralığı. Kum ve toprak parçası: Parcacik türü 6 (dönen köşeli topak).

# 12.32 · Telefon ölçümü ve çökme kaydı

game/telefon_olcum.gd (TelefonOlcum, Ekran kurar): her bölümün hızı, uzun karesi, belleği, ısısı ve pili user://olcum.json içinde (son 40). user://oturum.json `acik: true` kalmışsa geçen oturum yarıda kapanmıştır; motor hataları son_hatalar.txt'ye anında yazılır (Logger). Hiçbir şey kendiliğinden gönderilmez, rapor TEŞHİS sayfasından yollanır. Denemek için `--teshis` (XDG_DATA_HOME ile ayrı klasörde), çökme: süreci kill -9 ile kapat. Android ısı durumu 3 ve üstündeyse EkranHizi.sicak: 60 Hz ve DÜŞÜK kalite. Android okuması JavaClassWrapper iledir, gerçek telefonda denenmedi.

# 12.31 · Bit görünümleri HD görüntüden

Oyun ve arayüz her zaman HD çizilir. `Ayar.evren_modu` (64, 32, 16, 8) yalnız ekran süzgecidir: game/ekran.gd `_bit_kur` HD görüntüyü 426x240 piksele, game/bit.gdshader renkleri assets/hd/palet_16.png ve palet_8.png tablolarına indirir (araclar/grafik/hd_oto/palet.py). Ayrı retro çizim yolu yoktur, yeni çizim kodu da yazma. Eski kareler (sprites.png) isabet maskesi, siper ölçüsü ve çapa için okunur. Bit görünümünde yazılar piksel yazı tipine geçer: Yazi Jersey, HudHD.yaz küçük boyda Tiny5.

Görünüm çevrimiçi kurallardan çıktı, iki oyuncu farklı görünümde oynayabilir. DÜŞÜK kalite de HD çizimi 2 kat çözünürlükte gösterir. ArkaPlan düğümü yalnız bölge sınırlarını taşır (ışık geçişi); arka planı evren_derinlik.gd çizer. Bilgi ekranlarının arkası CizHD.fon.

# 12.53–12.56 · Diller

Diller Dil.ADLAR içinde; metinler assets/dil/<dil>.json. Yeni metin: Türkçesini koda, İngilizcesini en.json'a yaz, `araclar/metin/dil_kaynak.py DIL DOSYA` eksikleri verir, `--al` biçimini denetleyip ekler. Sonra testler/menu_tur.tscn ile o dilde taşan yazı var mı bak.
Rusça ve Arapça harfler piksel atlasta yoktur; ölçü Yazi._vektor ile yazı tipinden (kiril.ttf, arapca.ttf) alınır, retro görünümde de HD çizilir.
Arapça: Yazi.arapca(satır) doğruysa satır parçalara bölünüp sağdan sola dizilir, harfleri motor birleştirir. Metni harf harf açan kod `substr` yerine Yazi.ilk kullanmalı (Arapça satır bütün gelir). Paragraf yaslaması Yazi.Hiza ile elle verilir (telsiz_kutusu, hikaye_ekrani). Kök yerleşim soldan sağa sabittir (project.godot), denetim metinleri RLI/PDI ile sarılır.

# 12.52 · Bölüm düzenleyici

oyun/duzen: DuzenVeri model ve kod, DuzenListe izin listesi, DuzenDepo user://bolumler (en çok 20), DuzenDenet yol araması, DuzenOturum oyunla bağ (Main.duzen, oyun_modu "duzen"), Duzenleyici ekran. Ayrıntı docs/DUZENLEYICI.md.
- Dışarıdan gelen bölüm yalnız `DuzenVeri.metinden` ile okunur; DuzenListe'de olmayan değer geçmez. Var olan harfin anlamını değiştirme, eski kodlar bozulur; biçim değişirse SURUM ve KOD_BASI artar.
- Oyuncu bölümünde Skor.etkin ve Magaza.etkin kapalıdır: kredi, rekor, başarım yok. Yeni ödül ekleyen bunu korusun.
- Paylaşma koşulu dizin.cfg'deki imzalı bölüm özetidir; ad özete girmez.
- BolumYapici'de karo kuralı değişirse DuzenDunya._hucre de değişir. Yeni düşman ya da düzenek: PALET, AD, gerekirse EK_TUR; sonra testler/duzen_simge.tscn (pencere ister) ve hd_oto/duzen_simge.py.
- Test: `godot --headless --path . --fixed-fps 60 res://testler/duzen.tscn -- --menu --sessiz --windowed --pencere 852x480 [--botsuz] [--cikti KLASOR]`

# 12.51 · 3. perde

Bölüm sayısı Hikaye.SON (27); 21 yalnız maratonda ve 2. perde sonunda sabittir. Bölümler araclar/bolum/perde3_tasarla.py ile yazılır, sonra `--bolum-yap`. Bölüm başlıkları (çöken köprü, şalterli kapı, düşük yerçekimi, karanlık, bölge) oyun/dunya/perde3.gd ve oyun/mekanik/salter_kapi.gd içinde. Uyanmış patronlar (ara_uy_*, boss_uy_*) var olan patronun gövdesini kullanır: ad, renk, can ve saldırı sırası oyun/dusman/patron/uyanis.gd tablosunda. Ufuk, panel ve harita3 resimleri araclar/grafik/hd_oto/perde3.py ile bileştirilir; harita simgeleri resme gömülüdür, YER3 değişirse yeniden üret. Yeni metin: `araclar/metin/dil_kaynak.py` eksikleri sayar, Japonca ve Korece değişince yazi_cjk.py yazı tiplerini yeniler. Test: testler/perde3.tscn (`-- --sessiz --god`).

# 12.30 · Çizilmiş ana menü, iki dilde isim

Menü çizimleri kullanıcının: araclar/grafik/hd_oto/nano1230 (menu.jpg yazılı, menu_bos.jpg yazısız, menu_en.jpg İngilizce logo; 1344x756, 426x240 birimle aynı kadraj). `menu1230.py [logolar|asker|ana]` assets/hd/menu dosyalarını (9 piksel = 1 birim) ve assets/baslik_tr.png, baslik_en.png piksel logolarını üretir. Levhalar dokuz parçalıdır: `BaslikEkrani.Cizim.ciz(düğüm, "satir"|"secili"|"yarim"|"kutu", dikdörtgen)`; HD'de yeni panel çizerken bunu kullan. Logo `_logo_sec` ile dile ve görünüme göre seçilir.

Uygulama adı: project.godot `config/name` "Line of Fire", `name_localized` tr "Ateş Hattı". iPhone Türkçe adı ancak assets/dil/uygulama_tr.po kayıtlıysa yazar, silme. Pencere başlığını Dil.denetimler ayarlar.

canvas_item gölgelendiricide fragment içindeki COLOR dokuyla çarpılmış gelir; renk katmak için vertex'te bir varying'e al, yoksa resim koyulaşır. Kenar yumuşatma (hd2d.gdshader) FXAA 3.11'dir: harf ve nokta bozulursa önce buraya bak.

# 12.30 · Katı parçalar: nişan alan namlular

IskeletSerit "katı parça": iskelet.json'da kemiğin "parca" kutuları örgüden ayrılır, gövdenin altına bükülmeden çizilir ve kemiğin ekseninde (konum) döner. Parçanın yerini aldığı eski kemiğin ağırlığı 0'dır. Tablo: araclar/grafik/hd_oto/pozlar.py PARCA (eksen, kutular, açı aralığı, bağlı hasar parçası, eş kemik); betik kemikleri ve itişlerini iskelet.json'a yazar. Kutuyu namlunun gerçek dış çizgisine göre kes, altında gövde çizimi varsa kesme: yerinde delik kalır (Kaf Kapısı).

Açı: `serit.nisan` INF ise parça oyuncuyu izler, sayıysa o dereceyi tutar (VeriPatronu.NAMLU_ACISI, saldırı değişince sıfırlanır). Yeni yatay ya da kavisli saldırı eklenince tabloya satır ekle. Namlu noktası kutunun içinde kalmalı ki yuzey_nokta parçayla dönsün. Yörünge Lazeri'nin ışını namlu ekseninden hesaplanır (_tarama_yer).

Kum Solucanı ve Şahmeran dik çıkışta `iz` dizisini geri sararak girer (DERIN: başın görünmediği derinlik). Patron süreleri: `d.jsonl` içindeki `patronlar[].sure`; normal modda botun ara patronu 6, bölüm sonu patronunu 8 saniyeden kısa sürede bitirmesi az candır. Bir parçanın saniyede alacağı hasar PatronParcasi.PAY ve PAY_HIZI ile sınırlıdır (oyuncu başına 24): patron yine de çabuk bitiyorsa can ekle.

# 12.28–12.29 · Çizilmiş patron pozları, ara kareler, düşman zekâsı

Patron gövdesi üç yolla canlanır:
- Çizilmiş poz (game/poz_orgu.gd, on üç patron): araclar/grafik/hd_oto/poz/<ad>.json pozların eklem noktalarını ve hareket sıralarını tutar; `poz.py <ad> SAYFA_KLASORU` assets/hd/poz/<ad>.json ve .webp üretir (sayfalar önce sr.py ile 4 kat büyütülür; atlas 4096 pikseli aşarsa `piksel` küçült). JSON alanları poz.py başında yazılı. `namlu`: o pozda atışın çıktığı kemik; oyun kodu VeriPatronu._atis ile sorar. Elleri gövdesinin önündeki poz `bitisik` olmalı. `bolge` (poz.py bolgele) her örgü köşesinin hangi kemiğe ait olduğunu silüetten bulur; bir parça yanlış kemikle gidiyorsa önce eklem noktalarını düzelt. Sıra bütün pozlarda aynı olmalı. Silah `ek` kemiğidir, ele tutunduğu yerden döner. İnsan biçimli olmayan patron kendi `iskelet` tablosunu verir (en çok 16 kemik). `resim` alanı olan poz başka pozun çizimini kendi eklem noktalarına büker: tek çizimden yürüyüş ve soluk böyle yapılır. `dongu`: başa dönen diziler. PozOrgu.BENZER: aynı çizimi kullanan soluk ikiz (Albastı). Yeni atlasın .import dosyasında compress/mode=1, lossy_quality=0.92, mipmaps/generate=true olmalı.
- İskelet (game/iskelet_serit.gd): poz 60 Hz fizik adımında hesaplanır (_poz_adimi), _process yalnız ara değer verir. Namluyu veya kutuyu etkileyen hiçbir şeyi _process'e koyma: çevrimiçi oyun kopar. testler/iskelet_esit.tscn iki ayrı --fixed-fps ile aynı özeti vermeli.
- Kare şeridi (game/serit.gd): <şerit>_akis.png iki kare arasındaki hareketi taşır (akis.py, RIFE ister), serit_akis.gdshader kaydırır. Şerit değişirse haritayı yeniden üret.

Düşman ara kareleri: ara_kare.py -> *_ara.webp, game/ara_kare.gd. Atlas kendi boyunu size override ile özgün ölçüde bildirir; düğümün scale değerine dokunma.

Zekâ: Ayar zorluk tablosunda "zeka" (kolay 0,35, normal 0,7, zor 1), oyun/dusman/takim.gd (ongoru, kacis, goruyor). Patron seçimi PatronTemel._uygun_saldiri ve DURUM tablosu: yeni saldırıya [en yakın, en uzak, havadaki oyuncuya uygunluk, durana uygunluk] satırı ekle. Tek düşman görmek için testler/dusman_sahne.tscn.

# 12.27 · HD savaş göstergesi, çizim bitkiler, yazı tipi

HD gösterge oyun/arayuz/hud_hd.gd (HudHD): oyuncu kümesi, Isi, Halka (oyuncunun çocuğu), Puan, Kombo, Patron. Gosterge.Ust yalnız veriyi taşır; `Ust.hd_yenile` kümeyi besler. Durağan levhalar `_anahtar` değişince çizilir, yeni bir değer eklersen anahtara da ekle. Küme 144 birimden geniş olmamalı (patron çubuğu orada başlar). Çizgileri HudHD.cizgi, yay ve daire ile çiz: draw_polyline'ın yumuşatması oyun birimindedir, 4K'da bulanır. Test ve fotoğraf: testler/hud_hd.tscn (--patron-basi, --ara-basi, --iki-oyuncu, --dokunmatik-test, --cikti KLASOR).

Bitkiler: araclar/grafik/hd_oto/bitki.py -> assets/hd/dekor (8 piksel = 1 birim). cevre64.gd `_bitki` ve Dekor09 (kırılan kaktüs) kullanır; rüzgâr, kar ve mor mercan bitki_hd.gdshader içinde.

Yazı: HD_CAP yazı tipinin büyük harf oranıdır; yazı tipi değişirse güncelle ve satır genişliği oranını ölç (harfler yatay gerilmemeli).

Hikâye panelinde `"yukselis": true` game/sahne/yukselis.gd sahnesini kurar.

# 12.26 · Bütün patronların özel saldırıları, mermi özleri

Özel saldırısı olan patron sayısı 26. Yeni saldırı 12.25 bölümündeki düzenle yazılır; kalan sıra bitti.

Mermi özü: oyun/silah/oz.gd (YOK, BUZ, ZEHIR, ATES, ELEKTRIK). PATRON tablosu patronun, TEMA tablosu bölümün mermisini, GULLE ve ROKET ortak mermilerin resmini verir. Etki yalnız isabette, Oyuncu._etkilen içinde uygulanır; vuran alanın "oz" metası okunur. Yeni tema veya patron eklenince tabloya satır ekle. Etki oyuncunun atılmasını veya zıplamasını kesmemeli: 12. bölümün krateri gibi yerlerde haksız ölüm olur (test botu "YOL BULUNAMADI" der).

Çizimler kullanıcının: araclar/grafik/hd_oto/nano1226/*.jpg. nano1226.py hamle atlasını ve assets/hd/saldiri çizimlerini (8 piksel = 1 birim, Hamle.buyuk), kurbaga_dil.py dil sahnesini üretir. hamle.py yalnız hücrelerin yerini ve ölçüsünü verir; önce o, sonra nano1226.py çalışır.

Atış noktası: `patron_saldiri.tscn -- --izgara` patronun üstüne nokta() koordinatlarını ve namluları çizer; yeni nokta buradan okunur. Kemiğe bağlı ek resim IskeletSerit.kemige_tak, çizim anındaki yer kemik_yeri. Hamle çizimi _process içinde istenir, yoksa bir önceki poza bağlanır.

İtme ve çekme: Hamle.itme, Dunya.patron_itme üstünden rüzgâr gibi işler.

Ağ ekranlarının Label, Button ve LineEdit metinleri motorun çeviri yolundan en.json'a bakar (Dil.denetimler); yeni metnin İngilizcesini en.json'a ekle. Başka oyuncunun adı ekrana yalnız AdSuz.goster ile yazılır (App Store 1.2: süzme, bildirme, engelleme).

# 12.25 · Patronların özel saldırıları

Dokuz patronun (biyo_cekirdek, yorunge_lazeri, asansor_kapisi, lokomotif, kurbaga_kral, kristal_dev, iki_ayakli, ele_gecmis_avci, savas_gemisi) özel saldırıları kendi betiğindedir: `_ad()` + `_hazirlan` / `_vurus` / `_end_act`. Saldırı nesneleri `hamle(yer, {özellik: değer})` ile doğan oyun/dusman/patron/hamle.gd'dir (uçma, sekme, uyarı süresi, ışın, vurulabilirlik; `is_adi` doluysa saldırı bitince söner). Resimleri araclar/grafik/hd_oto/hamle.py, mermi görünümü oyun/silah/oz.gd.

Poz: iskelet.json `hazirla_<saldırı>` ve `saldiri_<saldırı>` (araclar/grafik/hd_oto/pozlar.py yazar; `tut`: saldırı sürerken kalan pay). Poz yoksa ortak `saldiri` kullanılır. 60 dereceyi aşan kol dönüşü örgüyü bozar.

Yeni saldırı eklenince: oyun/bot/pilot.gd `_ozel_dodge`, araclar/on_yukleme_uret.py (saldırı adı "kaya", "mayin" gibi doku klasörü adı olmasın), Yerel.SURUM. Görmek için: `DISPLAY=:99 godot --path . res://testler/patron_saldiri.tscn -- --windowed --bolum 7 --patron-basi|--ara-basi --god --sessiz --saldirilar nefes,hucre --her 12 --cikti KLASOR [--ofke] [--varyant N] [--evren 16]`.

# 12.24 · Mağaza güvenliği

Kayit.cfg_kaydet dosyanın sonuna imza yazar; telefonda (Kayit.imza_zorunlu) imzası tutmayan dosyada kredi ve satın alma alanları kullanılmaz (Kayit.guvenli). Yeni para değeri taşıyan alan eklersen aynı denetimden geçir. Tarihli görev kredisi telefonda sunucu tarihiyle doğrulanır (main._odul_gecerli, Kayit.gunu_tutar). Test: testler/kayit_700.gd.

Firebase: hesap başına bir arkadaş kodu ve bir oda. Kod `players/uid/code` ile, oda `owner/uid` ile aynı işlemde yazılır (bulut830.toplu). Kural değişince `firebase emulators:exec --only database,auth --project demo-ates830 "python3 test_rules.py"` (firebase/ içinde; Java 21 ile firebase-tools 14) ve testler/siltest.tscn `-- --firebase-test --lan-dene` çalıştır.

# 12.21 · 4K çizimler ve geniş arka planlar

Ölçü: ekran 426x240 birim, 4K = 9 kat. Yeni HD çizim en az 8 piksel/birim olmalı. `Ayar.cozunurluk` iç çözünürlüğü (Ekran.ic, en çok 9, telefonda 6) seçer; test: `--cozunurluk 4k`. OTOMATİK + YÜKSEK kalite bilgisayarda pencerenin 1,5 katını çizer (hızlı ekran görüntüsü için `--kalite orta`). Oyun alanı 16:9 kalır, oran seçeneği yalnız pencereyi değiştirir. hd2d.gdshader `kenar` kenar basamaklarını yumuşatır.

Üretim (araclar/grafik/hd_oto, torch gerekir, bkz. sr.py): `buyut.py kare|serit|karo|ufuk|mermi`, sonra bir kez `buyut.py iki DOSYA...` (yerinde 2 kat; ikinci kez çalıştırma), sonra `cila.py` (kenar eritme, duman ve toz; şeffaflığı her çalışmada azaltır, bir kez çalıştır), en son `mekanik.py`, `dekor.py` ve `nano1222.py` (7. bölümün uzaylısı, taret, lazer taret, yumurta taret; nano1222/ çizimlerinden). `nisan.py` komandonun nişan karelerini (nisan12), `nehir.py` 8. bölüm nesnelerini, `harita.py NO RESİM` sefer haritalarını büyütür (yeni harita gelince işaretler ve yollar HaritaEkrani YER1, YER2 ve ROTA1, ROTA2 içinde). Atlas iki katına çıkınca onu kullanan bölge tabloları da iki katına çıkar (hd_komando RECTS, konvoy KES_HD, tekne, zirhli_arac, takip, gecis_sinematik, p16/tablo.json ölçeği). zirh05 atlasları UV ile okunur, değişmez.

Arka plan: `genis.py NN YENI.png` Nano Banana ile sağa genişletilmiş resmi eskisiyle hizalayıp assets/hd/ufuk/NN.jpg yazar (promptlar docs/ARKA_PLAN_PROMPTLARI.md). Yalnız `CizHD.ufuk` ile yükle. hd_manzara.gdshader görünen payı resmin oranından hesaplar.

Image olarak içe aktarılan dokular CizHD.doku ile yüklenir (mip'li, telefonda yarı ölçü; bilgisayarda `--telefon-doku` ile dene, `--bellek-rapor F` ölçer). Yeni HD jpg/png `load()` ile Image bekleniyorsa .import dosyasında importer="image" olmalı. Karo: assets/hd/karo, karo_hd() 18 piksellik dolgulu atlası dolgusuz HD sayfaya eşler. İsabet maskeleri her görünümde özgün PNG'den okunur (Serit.maske), HD dokudan okuma.

Çevrimiçi oyun adım adım eşlidir: oynanışı etkileyen kod yalnız Yerel.KURALLAR içindeki ayarlara bakabilir (evren_modu bunlardan değildir: her oyuncu kendi görünümünü seçer), görsel rastgelelik Parcacik.rng kullanır. Oynanış değişince Yerel.SURUM artmalı. Oyuncu mermisi her görünümde KOMANDO_NAMLU noktasından hesaplanır; Tabanca.HD64_NAMLU yalnız çizimi kaydırır.

Zemin çizgisi karo tepesinin 6 altındadır; 16'ya yuvarlanan nesnelerin çizimi 10 yukarı alınır (alev_jeti, elektrik_zemin, gaz_bacasi).

EkranHizi.sinir(): hedef ekran hızına eşitse sınırlayıcı kapalıdır (dikey eşitleme yeter); hız tutmazsa `bolen` artar. Kare ölçümü: `--kare-csv F --kare-log F`; bot_ms botun kendi süresidir.

# 12.20 · Piksel kalmayan HD

game/piksel_hd.gd (autoload PikselHD) malzemesi olmayan bütün 2B düğümlere piksel_hd.gdshader verir; TileMapLayer için karo=16 sürümü. Yeni özel gölgelendirici yazarsan HD'de texture() yerine game/piksel_hd.gdshaderinc içindeki piksel_hd() çağır. `material == null` denetleyen kod PikselHD.malzeme değerini de boş saymalı. Yeni _draw kodunda game/ciz_hd.gd (CizHD.levha, isik, pul, bulut) kullan.Sıvılar oyun/dunya/sivi64.gdshaderinc içinde.

Hikâye panelleri: araclar/grafik/hd_oto/hikaye.py, v545/kaynak içindeki 2172 piksellik çizimlerden assets/hd/hikaye üretir; eski komandoyu siler, kosu10 atlasındaki yeni komandoyu koyar. _m.png maskesinin R kanalı MAVİ, G kanalı KIZIL rolünün boyalı yerleridir (game/sahne/zirh20.gdshader). Panel ölçüsü set_size_override ile 406x144 kalır.

Önyükleme: oyun/cekirdek/on_yukleyici.gd ortak HD atlasları açılışta, bölümün çizimlerini Dunya kurulurken arka planda yükler. Hangi türün neyi istediği oyun/cekirdek/on_yukleme.json içindedir; yeni düşman veya patron eklenince `python3 araclar/on_yukleme_uret.py` çalıştır (`--denetle` güncel mi bakar). Yayın paketinde GDScript source_code boştur, çalışma anında betik metni okuma. Takılma ararken `--olcum DOSYA` kullan; "BOT girdi" satırları oyunun değil botun süresidir.

# 12.19 · HD kareler ve yaratıklar

assets/hd/oto/oto.json HD kareleri listeler: anahtar -> [çapa x, çapa y, genişlik, yükseklik] (oyun pikseli). Sprites._oto_ciz büyük dokuyu oyun ölçüsünde gösterir; düğümün scale, rotation ve material değerlerine dokunma, oyun kodu bunları kullanıyor. PNG'ler "image" olarak içe aktarılır. Üretim: araclar/grafik/hd_oto (uret.py hepsini baştan üretir; yaratik.py Nano çizimlerini pozlar, nesne.py nesneleri çizer, mech.py hasarlı Mech). Önce anahtarlar.txt dosyasını /tmp/dump/keys.txt yapıp testler/_dok_dok.gd çalıştır. Elle çizilen patronlar assets/hd/p16/tablo.json içinde kalır. hd12 ve hd13 testleri "-- --bolum 1" ister. Bot koşarken başka test çalıştırma, günlük dosyası ortaktır.

# 12.17 · HD buz ve mağara kayaları

`buz_kaya_b.png` ve `buz_kaya_a.png` buz teması için, `magara_kaya.png` ve `magara_sirt.png` mağara teması için kullanılır. Dış dama alanı gerçek alfaya çevrilmiştir; her temada dünya x konumuna göre iki görünüm sırayla seçilir. `testler/hd_kaya.gd` alfa, doku yönlendirmesi ve taban hizasını sınar.

# 12.16 · HD çevre sandığı

`assets/hd/dekor/sandik.png`, Nano Banana sandık çiziminden gerçek alfa ile temizlenmiştir. HD çevredeki sandık sprite'ı `cevre64.gd` içinde 32×32 oyun birimine çizilir; karo, çarpışma ve eşya yerleşimi değişmez. `testler/hd_sandik.gd` alfa kenarlarını ve görsel içeriği doğrular.

# 12.14 · HD sahneler

HD kamyon gövdesi ve ön paneli geçiş sinematiğinde birlikte oynar. Kum Solucanı ve Şahmeran dönüş noktaları boss_kum_solucani.gd içinde tanımlıdır. Dekor eşlemesi cevre64.gd içindedir.

# 12.13 · Savaş ekranı ve kadraj

Bölüm sonu kadrajını Dunya.zafer_kadraji ve oyuncu fizik adımı yönetir. testler/hd13.tscn iki kenarı ve normal oynanışın etkilenmediğini sınar.

# 12.12 · Masaüstü mola menüsü ve HD başlık

Esc, ekran.gd üzerinden main.gd geri akışını kullanır. Dunya.mola_bitir devam ve ana menü işlemlerini birleştirir. HD menü ufuk1 ve kosu10 atlaslarını kullanır. Siper yön kontrolü, patron zincirleri ve karakter yetenekleri testler/hd12.tscn içinde sınanır.

# 12.11 · Savaş ve hava efektleri

HD rüzgâr, sis ve yağmur yoğunluğunu game/hava.gd bölüm saatinden hesaplar. Silah vuruşları, patronlar ve kırılabilen dekorlar görseldir. testler/hd11.tscn sürüm kontrollerini içerir.

# 12.10 · HD hareket, ışık ve patlamalar

kosu10 ve olum10 atlasları HD ara pozları içerir. testler/hd10.tscn iki yönü, düşüşleri, evren geçişlerini ve patlama sürelerini kontrol eder. ortam10.gdshaderinc çevre ışığını zeminle bitkilere uygular.

# 12.09 · HD patronlar ve çevre

17–28 numaralı patronlar doga09, arac09 ve zihin09 atlaslarını kullanır. Parça merkezleri game/zirh05.gd içinde, doku sınırları game/zirh05.gdshaderinc içindedir. testler/hd09.tscn geçiş ve hasarı sınar. HD dekorlar oyun/dunya/cevre64.gd içinde.

# 12.08 · HD geçişleri

Atlası olmayan iskeletli patronlarda kabartma08.gdshader yüzey ışığını hesaplar. Retro modlarda bu malzeme kapatılır. testler/hd08.tscn sabit pozda ve hareketli geçişlerde görünümü denetler.

# 12.07 · Organik patronlar ve ikmal

HD modunda organik07 ve kovan07 atlaslarını game/iskelet_serit.gd seçer. game/zirh05.gd ve shader dosyaları parça hasarını gösterir. Albastı ayrı renklendirme kullanır. İkmal sandıkları ve kapsüller ikmal07 atlasındadır. testler/hd07.tscn dokuz patronun evren geçişlerini denetler.

# 12.06 · HD araç, efekt ve patron kontrolleri

Tekne ve tank oyun/mekanik, özel görev araçları game/konvoy.gd, patlamalar ve namlu ışığı oyun/efekt içinde. Görsel değişim fizik kutularını etkilememeli. Dört yeni patron için testler/zirh05.tscn sahnesini -- --zirh06 ile, önceki patronlar için seçenek vermeden çalıştır. Atlaslar assets/hd altında. HD ve retro geçişleri için testler/hd06.tscn kullan.

## 12.05 · HD animasyon sürekliliği ve mekanik patronlar

HD modda doğuş, su, merdiven, eğim ve düşüşte eski sprite katmanını açma. Özgün kareler hâlâ fizik ve siper ölçümleri için gerekli. Ek komando pozları assets/hd/tirman05.png, düşman düşüşleri dusme05.png, üç zırhlı patron zirh05.png dosyasında. İskeletin dinlenme koordinatlarından atlas UV dönüşümü game/zirh05.gdshaderinc içinde. Vuruş ve çizim aynı eşlemeyi kullanmalı. testler/zirh05.tscn geçişleri ve ek pozları denetler.

Dron, örümcek robot, bombacı, ayakta ve siperde nişancı için oyun/dusman/hd_birim.gd kullanılır. Pozları ilgili düşmanın _hd_goster metodu seçer. Çizimden önce _ciz çalışmalı, özellikle siper.gd hedef kutusunu özgün kareden hesaplar. Mekanik ve nöbet atlasları assets/hd içinde. Normal pozlar, siper kesimi ve geçişler için testler/hd_birim.tscn çalıştır. Görsel kontrol için pencereyle açarken -- --sessiz DOSYA.png eklenebilir.

HD piyade katmanı oyun/dusman/asker.gd içinde. assets/hd/piyade.png atlasında (zırhlı asker; ölüm kareleri dusme05 ve olum10 ile aynı karakter olmalı) ölçek sabit, ayak çapaları EKSEN ve TABAN dizilerinde. Çarpışma kapsülünü çizime göre büyütme. Eski ölüm kareleri retro geçitler için korunuyor. Patron istihbarat armaları ve oyuncu portresi oyun/arayuz/gosterge.gd içinde. testler/hd_piyade.tscn dosyasını --headless ile çalıştır. Demir Komiser, Kar Mekaniği ve Son Muhafız HD iskelet kaplaması kullanıyor. 12.12 sürümünde İki Ayaklı, Ağır Muhafız, Kovan Muhafızı ve Avcı Gemisi de yenilendi. Kalan patronlar eski gövdeleri kullanıyor.

Godot 4.8. Ana giriş game/main.gd, simülasyon oyun/dunya/dunya.gd. Eşli paylaşım game/ortak_paylasim.gd ve game/yerel.gd üzerinden yürür. Fizik 60 Hz kalmalı. Kayıt veya ağ kurallarını değiştirirken docs/MAGAZA_1190.md dosyasını oku. Test botunu kolay modda 1–21 tek oturumda da çalıştır. Bölümleri gruplamak silah devrini değiştirir. Denetim eşiklerini koru.

# Ateş Hattı 13.9 • Claude başlangıç rehberi

Godot 4.8 stable, mobil yapı 192. [Ana dal](https://github.com/vturkman/ates-hatti/tree/master). Türkçe yanıt ver. Önce DEGISIKLIKLER.txt başına, işine göre docs/AG_1245.md (ağ), docs/MAGAZA_1190.md (kayıt, veri), docs/DUZENLEYICI.md, docs/SUNUCU.md belgelerine bak. Eski notlar docs/arsiv içinde; bugünkü oyunu anlatmaz. Kullanıcı yeni karakter çizimlerini onaylamadan görselleri değiştirme. Ana dalı geçmişi koruyarak güncelle.

## Başlatma

Godot 4.8 yürütülebilir dosyasını PATH'e godot adıyla eklediysen proje kökünde çalıştır.

```sh
godot --headless --path . --import
godot --path . -- --bolum 1 --dokunmatik-test --dil tr
godot --headless --path . res://testler/dusman_kareleri.tscn -- --sessiz
```

Windows'ta tam test için Python 3.10+, PowerShell 7 ve Godot 4.8 konsol sürümü gerekir. Motor yolunu kendi bilgisayarına göre değiştir.

```powershell
python docs/tam_test.py "C:/Godot/Godot_v4.8-stable_win64_console.exe"
```

Sürüm değişirse `project.godot`, `game/main.gd`, `export_presets.cfg` içindeki sürüm adı ve yapı numarası ile `DEGISIKLIKLER.txt` başını birlikte güncelle. Eski Claude ortamının /home/claude betikleri bu pakette yok.

## Teknik referans • önceki sürümlerden

- Test args: --bolum N, --karakter mavi|kamuflaj|mor|oncu07|kizil, --tum-kilitler-acik, --silah H|Y|L|A|G|R, --dil tr|en,
  --dokunmatik-test (+ --dokunmatik-sim "kare:d|s|b:parmak:x:y;..." , --guvenli-alan x,y,w,h), --ekran son, --dusme-test, --gecis N, --meydan ID, --arcade, --dusmansiz, --kutu-goster, --iskeletsiz. `--x` = camera left edge; spawn shield covers ~300 frames.

- Quality (v5.61): `Ayar.kalite` 0 DÜŞÜK / 1 ORTA (mobile default, internal res <=3x, lights, no bloom) / 2 YÜKSEK (desktop default, <=6x + bloom); `--kalite dusuk|orta|yuksek`. Scaling in Ekran._yerlestir + game/hd2d.gdshader (sharp bilinear).
- Frame pacing (v5.62): `Ayar.ekran_hizi` (EkranHizi: OTOMATİK/60/90/120), FPS overlay `Ayar.fps_goster`/`--fps-goster`, `--kare-log F [--kare-csv F]` (KareOlcer), headless touch tests need `--pencere 1278x720`; ordinary-kill hit-stop is off on touch (env ATES_ESKI_DONMA=1 restores for comparison); Isitma preloads sfx at level start.
- Store screenshots: `bash araclar/magaza/magaza_goruntu.sh` (flags `--magaza-goruntu DIR --magaza-ad NN --magaza-kare F`, `--patron-basi`); details in IOS_YAYIN.md.

## Code map
| Where | What |
|---|---|
| game/main.gd | entry, modes (hikaye/arcade/meydan), scene flow |
| game/baslik.gd, ayar_tablosu.gd, menu_kart.gd | main menu, subpages, settings table, mode cards |
| game/ayar.gd, dil.gd, erisim.gd | settings/save, TR/EN texts, light sensitivity (Erisim.sakin()) |
| game/sprites.gd | atlas + override layer `ust` (assets/v57/sprite + capalar.json, assets/v543/*) |
| game/gorunum.gd | player palette skins (silah_boya.gdshader) |
| game/iskelet_serit.gd | skeletal boss animation (iskelet.json per boss folder) |
| game/isabet.gd | hit sparks/sfx |
| game/sahne/ | story, map, cinematic transition (gecis_sinematik.gd), credits (jenerik.gd), victory |
| oyun/MIMARI.md | v5 engine layers and physics layers — read for engine work |
| oyun/dunya/dunya.gd | level loading, spawning, auto-placement (siper, arac, topçu, parça), donma hit-stop |
| oyun/oyuncu/ | oyuncu.gd states, oyuncu_gorunum.gd frames (ESKI_OYUNCU_EK), tabanca.gd fire/heat/muzzles, kos_faz.gd |
| oyun/dusman/ | dusman.gd base (BULASIK), yaratik.gd, patron/ (PatronTemel, VeriPatronu, 40 bosses) |
| oyun/silah/ | weapons data, bullets, silah_ikon.gd (HUD icons), silah_kapsul.gd |
| oyun/mekanik/ | DusenEsya (enemy drops; hooks Dusman._can_bitti + PatronTemel._start_death), platforms, press, SurprizAlan, ZihinParcasi, ZirhliArac, KirilirSiper |
| oyun/efekt/ | explosions, geri_bildirim (shake/rumble), namlu_alevi, kovan |
| oyun/arayuz/gosterge.gd | HUD |
| oyun/arayuz/dokunmatik.gd | touch buttons (Dokunmatik; action_press into existing input actions; owned by ekran.gd CanvasLayer); menu taps: Ekran._input -> Main.menu_tikla -> BaslikEkrani.tikla; Ekran.guvenli_alan = iPhone safe area; IOS_KILAVUZ.md |
| oyun/skor/ | records, basarimlar.gd (57 achievements, STEAM id map) |
| oyun/bot/ | test bot (A*, Hayalet, pilot, denetci) |
| levels/ | bolumN.txt + .tscn (levels/OKU_BENI.txt = format) |
| araclar/grafik/v5xx/ | art pipeline per release (slicing, black key, palette, anchors) |
| araclar/grafik/v543/kaynak/, v545/kaynak/ | user's latest ChatGPT drawings (v545: new Mavi Komando; pipeline v545.py -> assets/v545/oyuncu) |
| araclar/metin/ | radio dialogue + achievements source; telsiz_uret.py -> assets/dil/telsiz.json (TelsizKutusu: game/sahne/telsiz_kutusu.gd) |
| araclar/ses/ | music/sfx generators |

## Revert constants (old art)
v5.53 P3 removed the enemy/mechanic ones (ORUMCEK, ISKELET, SANDIK, ARAC, SIPER, SICRAYAN, ASKER, CEKIRDEK); old files are in araclar/arsiv_eski/ (.gdignore; mekanik, v2, v35, v57_patron/{kovan_cekirdegi,tirpan,kaya}). Remaining:
ESKI_ONCU07 (Gorunum; Öncü-07 = Mavi palet varyantı, true = eski o7_* çizimi), ESKI_DRON, ESKI_GECIS, ESKI_OYUNCU_EK, ESKI_MAVI_V545 (OyuncuGorunum; yeni Mavi Komando: Sprites harita.json, KosFaz, Tabanca.KOMANDO_NAMLU_V545, portre_pgn).

## Tasarım tercihleri

- Kan yerine kıvılcım ve stilize efektler kullan. Erisim seçeneklerini koru.
- Özgün çizimleri değiştirmeden önce kullanıcıya sor. Zıplama boyunca asker boyu ve ayak hizası tutarlı kalmalı.
- Değişiklik geçmişini koru. Çakışmada iki sürümün notlarını da sakla.

## 12.13 HD diyaloglar

game/sahne/portre13.gd oyuncu seçimini senaryo rolüyle eşleştirir. assets/hd/portre13.png, özgün küçük portreler referans alınarak üretilen 3×2 konuşmacı atlasıdır. Son hücre oyuncu rengine boyanır. testler/portre13.tscn tüm ikilileri ve 21 bölümün telsiz satırlarını denetler. Kalan görsel işler docs/arsiv/HD_1213.md dosyasında.

HD yazı katmanı game/yazi.gd içinde Saira Semi Condensed Bold (12.27 öncesi Barlow Condensed), savaş göstergesi Saira Condensed Bold kullanır. Lisansı assets/yazi/Saira-OFL.txt içindedir. Yazı ölçüleri Jersey düzeniyle uyumlu kalır. game/ikon13.gd HD menü simgelerini çizer. 8, 16 ve 32 bit görünümlerde Jersey, savaş göstergesinin küçük yazılarında Tiny5 kullanılır.
