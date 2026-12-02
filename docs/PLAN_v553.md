# Ateş Hattı - v5.53 sonrası plan (2026-12-02, v5.52 durumuna göre)

Salt okunur inceleme sonucu. Sayılar kodda doğrulandı; "doğrulanmadı" yazanlar tahmin.
Kural hatırlatma: ajanlar Sonnet + ayrı worktree, aynı anda en çok 2; Opus birleştirir, DEGISIKLIKLER.txt yazar.

## Durum özeti (bulgular)
**Kod sağlığı**
- TEMIZLIK.md madde 1 (26 patron `yeni` çatalı) NEREDEYSE BİTMİŞ: `var yeni` yalnız `boss_kovan_cekirdegi.gd` içinde kaldı (satır 20/26/35). Belge bayat; güncellenmeli.
- Hâlâ duran ESKI_* sabitleri (hepsi `false`): ESKI_GECIS (main.gd:43 + gecis_sinematik.gd:32), ESKI_ARAC_V549, ESKI_V542, ESKI_GECIS_V550, ESKI_ASKER, ESKI_ORUMCEK, ESKI_SANDIK, ESKI_ISKELET (ara_tirpan, ara_kaya), ESKI_CEKIRDEK, ESKI_SICRAYAN, ESKI_OYUNCU_EK, ESKI_MAVI_V545, ESKI_DRON, ESKI_SIPER, ESKI_ARAC = 16 sabit, 15 dosya. Her biri ölü dal + eski PNG tutuyor (ör. assets/v542 1.2 MB, assets/v2, v35, v53, */bg/eski 244 KB, `Sprites._mavi_yukle` sürekli pg_* silip yeniden bağlıyor).
- `.claude/worktrees/agent-a9974455c145fbd21` (272 MB, locked) artık gereksiz; `grep` sonuçlarını ikiye katlıyor. `git worktree remove -f -f`.
- `araclar/` 405 MB, `build/` 175 MB, `__pycache__` var (araclar/grafik/sd).
- Dev dosyalar: baslik.gd 1985, gecis_sinematik.gd 1685, main.gd 1428, dunya.gd 1219 satır; menü + dokunma + ayar mantığı baslik.gd içinde iç içe.
- 22 yerde `ResourceLoader.exists(...)` ile yeni/eski ayrımı, atlas `ust` katmanı (TEMIZLIK madde 3) kararsız: atlasta hâlâ ölü eski kareler (mech_*, drake_*, akbaba_*, solucan_*, sahmeran_*, pg_kos_* 16 kare x 6...). Atlas 8.4 MB RGBA.
- Katalogda bölüm dosyalarında doğrudan geçmeyen betikler var (boss_mech/tank/drake/akbaba/gun, ara_kaya...). Bölüm sembolleri varsayılan tablodan gelebilir; ÖLÜ KOD DİYE SİLMEDEN ÖNCE `levels/*.tscn`/OKU_BENI varsayılanlarına bakılmalı (doğrulanmadı).

**Performans / iOS**
- `OnYukleyici.KLASORLER` v57/patron + v57/sprite + craftpix + sfx'i bölüm başında yükleyip `tutulan`da tutuyor. RGBA açılmış boyut: v57/patron ~120 MB, craftpix ~50 MB, v57/sprite ~13 MB = ~185 MB doku; tüm assets 315 MB. 3-4 GB'lık iPhone'da jetsam (bellek öldürmesi) riski. Yalnız o bölümün patron/düşman klasörlerini yükle, bölüm sonunda bırak.
- Dışa aktarım: `textures/vram_compression/import_etc2_astc=true` ama piksel sanatı için ASTC/ETC2 renk bozar; "Lossless" bırakmak doğru, bu yüzden bellek ancak yükleme azaltılarak çözülür. `.import` dosyalarında per-texture mod denetimi yapılmadı.
- Satır çizen HUD (gosterge.gd 64 draw_ çağrısı) ve `_draw` kullanan 15 dosya: her karede çiziliyor, mobilde batching iyi ama ölçülmedi. `Olcum` aracı var (`--olcum`), gerçek cihaz ölçümü yok.
- `get_nodes_in_group/get_children` 28 yer (bot hariç): çoğu muhtemelen kare başı değil; ölçerek bak.
- levels/*.txt export'tan çıkarılmış (preset exclude); `main.gd:675` `d.txt` okuyor yalnız txt-tabanlı girişte. 21 bölümün hepsinin .tscn'i var, ama export'lu iOS yapısında bölüm adı/yükleme testi yapılmadı (doğrulanmadı).
- Windows-merkezli sert kodlar: `Ayar`/`main.gd` kontroller.cfg `OS.get_executable_path()`; mobilde `res://kontroller.cfg` yedeği var, tamam.

**Kayıt dosyası uyumu**
- ayarlar.cfg (ConfigFile), skorlar.json, basarimlar.json, profil.cfg: hepsi `FileAccess.WRITE` ile yerinde yazılıyor (atomik değil: güç kesilmesi/çökme = bozuk dosya). Sürüm alanı yok (yalnız `oyun/bolum_duzeni`). Okuma çoğunlukla varsayılanlı ve toleranslı (iyi). Yedek dosya (.bak) ve bozuk dosyada sıfırlama uyarısı yok.
- Öncü-07 / Kızıl Muhafız kaldırılırsa: kayıtlı `gorunum/secim1,2` ve `gorunum/acik` içinde "oncu07"/"kizil" kalır; mağazada 900 kredilik alım (`yetenek_alinan`/`gorunum_acik`) iade edilmeli; "bes_yuz" başarımı (YUZ_SAYISI = 5) 3'e düşer ya da değişir; `Gorunum.bul` bilinmeyen kimlikte mavi'ye düşmeli (doğrulanmadı).
- Başarım/kayıt bütünlüğü (HMAC), şifreli PCK: yok (planda "sonra").

**Denge (docs/DENGE_RAPORU.md, bot ölçümü v5.36; sonrası ölçülmedi)**
- Açık: 2. perde yengeç ölüm zincirleri (13/16/18/20. bölüm NORMAL ölümlerin %68-88'i), L2 tepe x=800-1050 / 1400-1600 (NORMAL 13, ZOR 40 ölüm), Bataklık Yaratığı 65 sn (7. bölüm; zayıf nokta kutuları 28x20/22x16), meydan okuma altın süreleri bota göre 3-7x gevşek, kredi dengesi.
- Kredi: v5.37'de bölüm kredisi %0,2'ye indi (NORMAL ~3.600 oyun boyu, mağaza 2.450 + Kamuflaj 600 + Öncü-07 900 + yetenekler). v5.43 düşen altın (normal düşman %10 x 5 kredi, ara patron 3-5 x 10, bölüm sınırı 30 eşya) EKLENDİ ve ölçülmedi: bot düşen eşyayı kapalı tutuyor. Üst sınır tahmini: bölüm başına <= ~150 + ara patron ~40; yani NORMAL'de oyun boyu +%80-100 olabilir: mağaza yine 3-4 bölümde dolabilir. Ölçülmeli.
- 20. bölüm Kovan Çekirdeği (v5.43 kale görünümü): davranış/can aynı (SOL/SAĞ DÜĞÜM 44, KALP 70, kilit zinciri), yalnız çizim ve kutular değişti. Bot ölçümü v5.36'dan (NORMAL 123 sn / 18 ölüm / son patron 19,9 sn; ZOR 78 sn) ve kutular yeni olduğundan geçersiz. Riskler: kol darbesi (YAĞMUR) telegrafı (50 kare), uzun lazer; görünür kutu 173x164, düğüm kutuları 36x34 küçük, `lock_screen_x` ve `gorunur_kutu` yorumunda "bölüm 19" yazıyor (kod/yorum tutarsız). Yeniden ölç.
- 57 başarım: STEAM tablosu (id eşlemesi) var, Steam API yok. Etki: "devamsiz", "hasarsiz", "kuru_ayak", "hizli" gibi zor olanlar denge baskısı yaratmıyor ama `tek_hata`, `zirve`, `hepsi_s`, `puan500k` kredi/puan dengesine bağlı: puan/ödül değişirse bozulur. `ilk_kan` adı "kan yok" kuralıyla çelişmez (hurda metni) ama Steam mağazasında "İLK KAN" kimliği (ACH_ILK_KAN) yaş derecesi formunda dikkat çekebilir: kimliği değiştir. Başarımların bot ile tetiklenme testi yok (Skor botta kapalı).

**Görsel (hangisi hâlâ eski?)** (dosya tarihleri + atlas anahtarları)
- Kullanıcının çizdiği: Mavi Komando, 8 asker seti HD kareleri (c,k,m,o,t,u,x,z: kosu/yuru/ates/bomba/olum), yengeç, sıçrayan, örümcek bot, ikmal sandığı, düşen eşyalar, kale patronu, silah ikonları, geçişler, harita, 41 hikâye paneli, menü, L2 ve L4 arka planı, kamyon/heli/tekne/mekik.
- ESKİ / ilk paket: **Yer düşmanları atlas'ta**: ahtapot, balık, spor, mayın, kurbağa (atak/yürü), salyangoz (dur/tükür), uzaylı, tsolucan, yumurta, mayın; **sabit**: taret, lazer_taret, gaz bacası, alev jeti, kırış, elektrik, düşme platformları.
- ESKİ asker setleri: L1 (set "" -> "e", 156 atlas karesi), L2 "f" (yalnız f_26t_1 + atlas), L4 "n" (n_kos 10, _kosu/_ates/_bomba yok): HD_SET listesinde olmayan 3 bölüm (1, 2, 4) = oyunun ilk izlenimi eski. Not: `keskin_nisanci.gd:11 HD_SET = [c,k,m,o,t,u,x,z]`.
- Patronlar (40): hepsi `assets/v57/patron` SD (Stable Diffusion) iskeletli ya da CraftPix: Zehir Tankı (L1), Kaya, Tırpan (L2) CraftPix ücretsiz paketi. Kullanıcı elçizimi yalnız kale çekirdeği (L20) ve Hücumbotu/ bazı v543 öğeleri.
- Ön plan zemin döşemeleri: 19 tema `tiles.png` (256x80) AYNI şablonun renk tonu kaydırması (ekran görüntüsü karşılaştırması). Yeni elle çizilmiş arka planlarla (L2, L4) ve HD askerlerle stil uyuşmuyor. En çok göze çarpan tutarsızlık bu.
- Arka planlar: 17 bölüm SD (v5.16-5.18 tarihli, hepsi 2026-11-18), 2 bölüm kullanıcının (L2, L4). L2 duvar dokusu ve L4 gök yeni; L1-L3, L5-L21 SD.
- HUD: kodla çiziliyor (gosterge.gd 64 draw_), yalnız silah çerçevesi/ikonu kullanıcının; kalp, can, ısı çubuğu, skor plakası kod.
- Yazı: Jersey 10/15 TTF (OFL) + `buyuk`/`kucuk` bitmap yazı (assets/yazi) + font.png; arka plan tabela yazıları "yazısız" kuralı dışında. Yazı için çizim gerekmiyor; yalnız "tek tutarlı font" kararı.
- Efektler: patlama_b (atlas), ısı/duman/kıvılcım kodla çizim; v5.35 namlu alevi/kovan kodla. Büyük patlama eski.
- Eski karakterler: Öncü-07 (o7_* 18 anahtar grubu) ve Kızıl Muhafız (km_* 17 grup): ölçek/palet/animasyon sayısı yeni Mavi Komando'dan geri (ör. koşu 16 kare vs 8, takla/dash/yüzme yok -> mavi'ye düşüyor?). doğrulanmadı.

**Ses / müzik**
- Efekt: 64 .wav, hepsi `araclar/ses/efektler.py` ile sentezlenmiş (3.3 MB). Perde ±%5 ve 1 dB varyasyon, 8 ses. Zayıf olanlar (üretim türünden çıkarım, kulakla doğrulanmadı): `yumruk`, `tirpan`, `zipla_d` (yaratık sıçrama), `taret`, `gaz`, `asit`, `yazi`, ayak sesi YOK (koşu/iniş: `"land": ""` boş), merdiven, su sıçraması/dalış `dalis`, ölüm sesi tek (`olum`), hikâye/telsiz sesi yok, UI için tek `menu`. Konuşma/ünlem yok.
- Müzik: 43 MB ogg. Patron başına `patronNN` + `patronNN_ofke` (öfke evresine ölçü başında çapraz geçiş: dinamik müzik VAR), ara patron teması (`ara_*`, bölüme kaldığı yerden dönüş). Bölüm içinde dinamik yok (tek döngü). 2. perde 6 bölüm 1. perde şarkısını yeniden kullanıyor: L8=bolum1, L13=bolum4 (neon), L15=bolum6, L17=bolum5, L19=bolum9, L21=bolum10 (OGA CC0 ansimuz parçalar; atıf listesi var ama jenerik tam mı kontrol et).
- Ortam: yalnız yağmur/motor; bölüm ortam sesi (rüzgar, makine uğultusu, kovan) yok. Ayak/tekne ses zemini yok.

**Mobil / iOS (v5.52 sonrası kalan risk)**
1. Gerçek cihaz testi hiç yok (Linux simülasyonu). 2. Bellek (yukarıda, ön yükleyici). 3. HD-2D bloom (24 örnekleme) eski iPhone'da; "MOBİL DÜŞÜK KALİTE" varsayılan açık ama kalite/FPS ölçülmedi. 4. `application/targeted_device_family=2` (iPhone+iPad) iken iPad yerleşimi/güvenli alan test edilmedi. 5. Dokunmatik: düğme yerleşimi cihazda ayarlanacak; titreşim/haptik yok; pause menüsü, ad girişi, hikâye geçişleri (A tuşu) dokunmatikte uygun mu bir tur gez. 6. iCloud/oyun merkezi, başarım için Game Center yok (`entitlements/game_center=false`). 7. Uygulama kapanırken kayıt (arka plana geçince `NOTIFICATION_APPLICATION_PAUSED`) yok mu kontrol et: mobilde kayıt yalnız bölüm sonunda yazılıyor olabilir. 8. Ağ: skor sunucusu bağlantısı; gizlilik formu. 9. Paket boyutu (müzik 43 MB + dokular). 10. 2P mobilde yok (kabul).

**Steam hazırlığı (boşluklar)**
- Steam API (GodotSteam) yok; başarım kimlik tablosu hazır (57). Bulut kayıt yok (`user://` dosyaları bulut kuralına eklenecek; kayıt dosyası adları ve boyutları küçük, uygun). Overlay/Steam Input: kol var ama Steam Input yapılandırması yok.
- Güvenlik: kayıt dosyası düz metin (puan/kredi/başarım elle düzenlenir; `Skor` HMAC'li istek var ama yerel dosya imzasız), PCK şifreli değil (`encrypt_pck=false`), test bayrakları (`--god`, `--tum-kilitler-acik`, `--test-botu`) Windows sürümünde komut satırıyla açık: release'te `OS.has_feature("editor")`/`debug` ile kapat ya da Steam kimliği kontrolü.
- Lisans: KAYNAKLAR.txt bayat ve çelişkili ("grafikler sıfırdan yapıldı"); hâlâ projede CraftPix (tank, iri, örümcek, Industrial Zone tile, şehir arka planları: assets/sehir hâlâ 43 PNG), OGA-BY / CC-BY 3.0 atıf gerektiren öğeler (Redshrike/Emcee Flesher bestiary, Master484 Open Gunner (Komando eski kareler?), ansimuz CC0, Luis Zuno "tek başına dağıtılamaz"). CraftPix "free" lisansı kaynak dosyaların ticari dağıtımına ve yeniden satışa sınırlama koyar: Steam'de ücretli satış için lisans metnini yeniden doğrula (doğrulanmadı) ya da değiştir. Jenerik (jenerik.gd) atıf listesi gerçek kullanılanlarla karşılaştırılmadı.
- YAPAY ZEKÂ BİLDİRİMİ: Steam "AI Generated Content Disclosure" formu zorunlu. Projede Stable Diffusion (SDXL + pixel-art-xl LoRA: 17 arka plan, 40 patron) ve ChatGPT görselleri kullanıldı; KAYNAKLAR.txt'de ve jenerik'te SD/ChatGPT ifadesi YOK (grep sonucu boş). SDXL/LoRA lisansları (TEMIZLIK.md madde 7'de not edilmişti) yazılmadı. Mağaza sayfasında "Pre-generated" bildirimi gerekir; canlı üretim yok.
- Mağaza sayfası: kapsül görselleri (header 460x215, küçük 231x87, ana 616x353, dikey 374x448, kütüphane 600x900/ hero 3840x1240), ekran görüntüleri, fragman, açıklama TR/EN, yaş derecelendirmesi, fiyat; hiçbiri hazır değil (kullanıcı kararı: önce oyun "mükemmel").
- Sürüm/derleme: `SURUM` + export_presets sürümü elle tutuluyor (iki yerde).

---
## ÖNCELİKLİ İŞ PAKETLERİ

### P1 - Kayıt dosyası dayanıklılığı + sürümleme + test bayrakları  (S-M)
- Neden: iOS ve Steam'de kullanıcı verisi kaybı en pahalı hata; çıkış/arka plan/çökme anında yarım dosya riski; yerel kayıt imzasız.
- Dosyalar: game/ayar.gd (kaydet/yukle), oyun/skor/skor.gd (skorlar/basarimlar/profil), game/main.gd (bayraklar), game/magaza.gd.
- Yap: ortak `Kayit.yaz(yol, metin)` (yaz `.tmp`, `DirAccess.rename`, önceki dosyayı `.bak` bırak); okuma bozuksa `.bak`'a düş, ikisi de bozuksa varsayılan + ekranda tek satır uyarı; her dosyaya `kayit_surumu` alanı (eksikse 1 say, göç fonksiyonu); bilinmeyen görünüm kimliği -> "mavi" + iade; `NOTIFICATION_APPLICATION_PAUSED / WM_CLOSE_REQUEST` ile kaydet; Windows release'te test bayraklarını (`--god`, `--tum-kilitler-acik`, `--test-botu`, `--input`) `OS.has_feature("editor") or debug` arkasına al (Steam ve iOS için). HMAC: yalnız başarım/skor için opsiyonel, şifreli PCK Steam öncesi.
- Bölünme: 1 ajan (tek yazma noktası, ayar.gd + skor.gd + main.gd bayrak bloğu). Bayrak bloğu ayrı 2. ajan olabilir ama main.gd çakışır, sıralı yap.
- Test: eski kayıt dosyalarıyla (v5.2x, v5.4x örnekleri; yoksa elle üret) açılış, dosya ortasında kesilmiş JSON, boş dosya; `godot --headless` ile kaydet/yükle birim betiği; botta `SCRIPT ERROR 0`.

### P2 - iOS bellek ve performans düzeltmeleri + cihaz ölçüm kiti  (M)
- Neden: en büyük teknik risk; ~185 MB dokunun hepsini önden yüklemek.
- Dosyalar: oyun/cekirdek/on_yukleyici.gd, game/sprites.gd (ust yükleme: bölüm başına), game/ayar.gd (mobil_dusuk), game/olcum.gd, export_presets.cfg.
- Yap: ön yükleyiciyi bölümün kullandığı patron/düşman/tema klasörleriyle sınırla, bölüm bitince `tutulan`ı bırak; `Sprites._ust_yukle` ve `_mavi_yukle`'yi tek geçişe indir, `ESKI_MAVI_V545` dalı gidince pg_* sil-yeniden-bağla gerekmez; ekran üstü `--olcum` raporu (fps, bellek `OS.get_static_memory_usage`, doku belleği `RenderingServer.get_rendering_info`); yüksek yük sahneleri (L15 yumurta kümesi, L19 asansör, L20 kale) için 60 sn tara raporu; mobilde yazı/arka plan çarpanı; `process_mode` ile menüde fizik kapalı.
- Bölünme: 2 ajan: (A) on_yukleyici.gd + olcum.gd + export_presets.cfg; (B) sprites.gd + oyuncu_gorunum.gd (P3 ile çakışır; P3 sonrası yap).
- Test: Linux'ta `--olcum` karşılaştırması önce/sonra (bellek tepe değeri), bot 1,10,15,20; gerçek iPhone/iPad'de Xcode Instruments (kullanıcı, TestFlight).

### P3 - Temizlik dalgası (ESKI_* sabitleri, ölü kod, eski varlık klasörleri)  (M-L, kolay dallanır)
- Neden: 16 revert sabiti + ölü kod bakım yükü; ajanlar yanlış dosyayı okuyor; paket boyutu; iOS bellek (atlas ölü kareler).
- Dosyalar: bkz. liste yukarıda; asset: assets/v2, v35, v53, v542, */bg/eski, assets/bg (kullanılıyorsa kalsın), assets/v57/sprite/{mech_*, drake_*, akbaba_*, sahmeran_*, solucan_*, pg_kos_*...} (ikisi de atlas+ust), docs/TEMIZLIK.md (güncelle), `.claude/worktrees`, araclar/grafik kök betikler (kullanılmayanı eski/'ya).
- Kural: önce `grep -rn` ile başvuru yok kanıtı; silinecek PNG'lerle `.import` birlikte; `godot --headless --path . --import`; önce yedek. KARAR bekleyen: Öncü-07/Kızıl Muhafız (P4) silinmeden o7_*/km_* dokunma.
- Bölünme (çakışmasız): Ajan 1: ESKI_ASKER, ESKI_ORUMCEK, ESKI_SANDIK, ESKI_SICRAYAN, ESKI_DRON, ESKI_SIPER, ESKI_ARAC, ESKI_ISKELET, ESKI_CEKIRDEK dosyaları (oyun/dusman/*, oyun/oyuncu/yardimci_dron.gd, oyun/mekanik/kirilir_siper.gd, zirhli_arac.gd, patron/ara_tirpan.gd, ara_kaya.gd, boss_kovan_cekirdegi.gd) + ilgili asset klasörleri. Ajan 2: ESKI_GECIS*/ESKI_ARAC_V549/ESKI_V542 (game/main.gd, game/sahne/gecis_sinematik.gd, harita/jenerik) + assets/v542, assets/gecis eski dosyalar. Ajan 3 (sonra): ESKI_OYUNCU_EK / ESKI_MAVI_V545 (oyun/oyuncu/*, game/sprites.gd, tabanca.gd, kos_faz.gd) - P2/B ile aynı dosyalar, birlikte yap. En çok 2 aynı anda.
- Test: tam bot 21 bölüm (`--hiz 16`, `SCRIPT ERROR 0`), `ESKI` grep boş, dosya sayısı/boyut öncesi sonrası, `bot` ekran görüntü karşılaştırması 5 bölüm (piksel farkı sıfır beklenir).

### P4 - Karakter kararı: Öncü-07 / Kızıl Muhafız  (S ya da M)
- Öneri: SİL ya da palet görünümüne çevir. Gerekçe: o7_*/km_* ek animasyonlar (takla, atılma, yüzme, çapraz koşu) yeni komandonun gerisinde; iki ayrı kare seti 218+ dosya ve ayrı kod yolları (Gorunum onek "o7"/"km", namlu tabloları, ışık renkleri). Eğer silinirse: kilit/iade (900 kredi), `Gorunum.LISTE`, "bes_yuz" (5 yüz) -> 3 ya da yeni palet ekle: iki yeni ÇALIŞMA ZAMANI PALETİ (turuncu-siyah "Öncü", pelerin kırmızısı "Kızıl") `PALETLER` tablosuna eklenerek aynı yüz sayısı korunur ve sıfır sanat gerekir. Kızıl Muhafız pelerinli keşif askeri portre/ölüm animasyonu (v5.42) kullanıcının çizimi: silmeden önce kullanıcıya sor.
- Dosyalar: game/gorunum.gd, game/baslik.gd (satır 41-42 açıklamalar, seçim şeridi), game/ayar.gd, oyun/skor/basarimlar.gd (bes_yuz), oyun/oyuncu/oyuncu_gorunum.gd, tabanca.gd, game/sprites.gd, assets/v57/sprite/{o7_*, km_*}, araclar/grafik/v541.
- Bölünme: tek ajan. P1 (göç) ile birlikte yap: görünüm göçü P1'in bir kalemi.
- Test: `--karakter oncu07`/`kizil` eski kayıtla açılış (mavi'ye düşer), mağaza listesi, bot 1P/2P karakter başına 1 bölüm, başarım `bes_yuz` mantığı.

### P5 - Açık denge işleri ve ölçüm turu (v5.53 botu)  (M)
- Neden: 2. perde yengeç, L2 ve Bataklık bulguları aylar önce kayda geçti, ayar yapılmadı; v5.43 düşen kredi ve L20 kale patronu ölçülmedi.
- Dosyalar: oyun/dusman/yaratik.gd (YENGEÇ hız/ihtimal/telgraf), oyun/dusman/patron/ara_bataklik_yaratigi.gd + veri, levels/bolum2.txt (+.tscn tet. yerleşimi x 800-1050, 1400-1600), oyun/dusman/patron/boss_kovan_cekirdegi.gd, oyun/mekanik/dusen_esya.gd, game/meydan.gd (altın süreleri), araclar/denge/*, oyun/skor/skor.gd (kredi).
- Yap sırası: (1) bota yengeç vurma (eğilip ateş) ve DusenEsya.etkin ölçümü için bot bayrağı `--esya-ac`; (2) NORMAL 3 tohum tam tur ölçüm: oyun başı kredi (düşen + bölüm), L2/L13/L16/L18/L20 ölümleri; (3) ayar: yengeç ölüm zinciri için doğuş koruması ya da ilk telgraf 16 -> 22 kare (insan testi sonrası), L2 tareti 1 yerine/aşağı çek; Bataklık Yaratığı zayıf nokta kutuları büyüt + görünür gövde kutusu; meydan okuma altınlarını insan denemesiyle %30-40 sıkılaştır; kredi: düşen altın değeri 5 -> 3 ya da bölüm sınırı 30 -> 20 (hedef: mağaza tam doluluk ~7-8 bölümde); (4) L20: kol darbesi telegrafı, düğüm hasar kutusu, lazer süresi insan denemesi; yorum "bölüm 19" -> 20.
- Bölünme: Ajan A (ölçüm aracı + bot yengeç/eşya bayrakları: oyun/bot/*, araclar/denge/*, game/main.gd bayrak). Ajan B (ayar değişiklikleri: yaratik.gd, levels/bolum2, ara_bataklik, dusen_esya, meydan). Yazma alanları çakışmaz; B, A'nın ölçüm raporu çıkınca başlar.
- Test: DENGE_RAPORU.md'ye v5.53 tablosu; önce/sonra ölüm sayısı (yengeç %68-88 -> hedef <%50), kredi toplamı, 21 bölüm tamamlandı; insan testi şart (kullanıcı 5 bölüm).

### P6 - Eski görünen düşman ve zemin envanterinin kapatılması (kod tarafı, sanat gelince)  (L, sanata bağlı)
- Neden: görsel tutarsızlığın ana kaynağı (yukarıda): L1/L2/L4 askerleri, 2. perde yaratıkları, taret, zemin döşemeleri.
- Dosyalar: game/sprites.gd + capalar.json, oyun/dusman/dusman.gd, keskin_nisanci.gd (HD_SET), asker.gd, bombaci.gd, siper.gd, yaratik.gd, taret.gd, lazer_taret.gd, uzayli.gd, game/arka_doku.gd + assets/<tema>/tiles.png, araclar/grafik/v553 (yeni boru hattı: v543.py şablonu).
- Alt işler: (a) HD_SET'e "e", "f", "n" ekle ve 3 yeni asker seti (kare sayıları c,k,m ile aynı); (b) yaratıklar için v543 `sicrayan` örneği gibi `ahtapot_/salyangoz_/kurbaga_/balik_/spor_/yumurta_/mayin_` şeritleri ve `kare animasyon` kodu; (c) taret / lazer taret şeritleri; (d) zemin döşemeleri: tema başına tiles.png yenisi (en az act1 endüstri / act2 organik / uzay 3 aile + renk kaydırması).
- Bölünme: art geldikçe her alt iş bağımsız ajan; dosyalar ayrı: (a) keskin_nisanci/asker/bombaci/siper + sprites capalar, (b) yaratik.gd + uzayli.gd, (c) taret.gd + lazer_taret.gd, (d) arka_doku.gd + tiles. (a) ve (d) önce.
- Test: ekran görüntü karşılaştırması (`--shots`), bot 0 eksik kare, `--dusman-denet` ayak/gömülü denetimi, EN/TR.

### P7 - Ses cilası (yeni efektler, 2. perde müziği, ortam sesi)  (M)
- Neden: Steam incelemelerinde ses en çok not edilen cila alanlarından; 2. perde müziği tekrar ediyor; ayak/iniş/dalış zayıf.
- Dosyalar: araclar/ses/efektler.py (+ muzik.py, muzik_patron*.py), assets/sfx, assets/music, game/ses.gd (EFEKT tablosu, "land" boş), oyun/oyuncu/oyuncu.gd (ayak/iniş çağrısı), game/hava.gd (ortam), levels/bolum*.txt (muzik: satırı, yalnız L8, L13, L15, L17, L19, L21).
- Yap: ayak sesi (zemin türüne göre 3 tür: metal/toprak/su), iniş, merdiven, vurulma sesini ölüm sesinden ayır (2. ve 3. `olum` varyantı), yaratık sesleri (yengeç tıkırtısı, spor patlaması, kurbağa), taret dönme, patron kalkan/vurma, UI (onay/geri/hata 3 ses), ortam döngüleri (fabrika uğultusu, mağara damla, kovan nabzı); 6 yeni bölüm şarkısı (L8, L13, L15, L17, L19, L21) ya da mevcutların farklı aranjmanı; opsiyonel: bölüm içinde 2 katmanlı yoğunluk (ara patron/çok düşman yaklaşınca vuruş katmanı); ses düzeyi dengeleme (LUFS) ve mobil için müzik boyutu (ogg kalitesi 5 -> 4, 43 MB -> ~30 MB).
- Bölünme: Ajan A: efektler (efektler.py + sfx + ses.gd + oyuncu.gd çağrıları). Ajan B: müzik (muzik*.py + music + bölüm txt muzik satırları + dongu.json). Çakışma yok.
- Test: `godot --headless` ile tüm sfx/ogg yüklenir; boş çalma yok; bot 0 hata; kulakla kontrol (kullanıcı); ses düzeyi ölçüm betiği (tepe -1 dBFS, ortalama).

### P8 - Steam entegrasyonu ve lisans/AI beyanı (kullanıcı "hazırım" deyince)  (M-L)
- Dosyalar: yeni oyun/skor/steam.gd (GodotSteam: başarım eşleme STEAM tablosu, bulut), project.godot/export_presets (şifreli PCK), KAYNAKLAR.txt, game/sahne/jenerik.gd (atıf), game/baslik.gd (hakkında).
- Yap: GodotSteam (4.7 uyumlu sürüm doğrula) ile başarım aç/yükle (`Skor.basarim_acildi` sinyaline bağla), sayaçları `stat` yap; Steam Cloud için `user://` dosya listesi (P1 sonrası, .bak ve .tmp hariç); PCK şifreleme + anahtar; test bayrakları kapalı (P1); lisans denetimi tablosu (hangi varlık hangi lisans, hâlâ kullanılan mı), CraftPix ve CC-BY atıf metni jenerik'e, eksik olanı değiştir (P6 sanatıyla); AI beyanı metni (SD arka planlar + patronlar, ChatGPT piksel sanatı: "tüm içerik önceden üretildi, çalışma zamanı üretimi yok") hem KAYNAKLAR.txt hem mağaza formu; `ACH_ILK_KAN` yeniden adlandır.
- Bölünme: 2 ajan: (A) steam.gd + skor.gd köprüsü + export; (B) KAYNAKLAR/jenerik/lisans denetimi (belge + jenerik.gd). Çakışma yok. Mağaza görselleri kullanıcıyla (ART REQUESTS 9-10 ile).
- Test: Steam istemcisi + test app id (480) ile başarım/bulut; PCK şifreli sürüm açılışı; jenerik taşma kontrolü TR/EN.

### P9 - Görsel cila: HUD çerçevesi, zemin tutarlılığı, taret/efekt (kod tarafı)  (M)
- Neden: P6'ya bağlı olmayan, kod tabanlı kazançlar: HUD tutarlılığı, zemin döşemelerinde renk/ton uyumu, yeni arka planlarla kontrast.
- Dosyalar: oyun/arayuz/gosterge.gd, oyun/arayuz/dokunmatik.gd, game/arka_doku.gd, game/arka_kenar.gd, assets/<tema>/tiles.png ton ayarı (araclar/grafik/sd/ tema renk betiği), GORSEL_DENETIM.md (#8, #9, #11, #22 açık maddeler: logo çengeli, L11/L13/L15/L18 iç duvar kenarı, düşman gömülü şüphesi, taktik harita çizgileri).
- Bölünme: Ajan A: HUD/dokunmatik (gosterge.gd, dokunmatik.gd). Ajan B: zemin/arka kenar/iç duvar (arka_doku.gd, arka_kenar.gd, tiles). Çakışma yok.
- Test: 21 bölüm `--shots` kontak sayfası öncesi/sonrası; `Erisim.sakin()` açıkken yanıp sönme yok; dokunmatik `--dokunmatik-test`.

### P10 - Ürün/dokümantasyon sağlığı  (S)
- docs/TEMIZLIK.md ve YOL_HARITASI.md güncelle (bayat); CLAUDE.md revert sabit listesi; `SURUM` tek kaynak (export_presets sürümünü paketle.sh güncellesin); `.claude/worktrees` sil; araclar/ 405 MB için `.gdignore`; `sd/kaynak` 88 MB temizlik. Tek ajan, dokunulan: docs/*, CLAUDE.md, paketle.sh. Test: `godot --headless --path . --import` ve tam bot.

### Önerilen sıra
P1 -> P2(A) + P3(ajan 1,2) -> P4 -> P5 -> P7 -> P3(3)+P2(B) -> P6 (sanat geldikçe) -> P9 -> P8 (kullanıcı hazır deyince) -> P10 sürekli.
En yüksek getiri: P1 (veri güvenliği), P2 (iOS çökmesi), P5 (oynanış), P6 (ilk izlenim: L1/L2/L4 askerleri + zemin).

---
## ART REQUESTS (ChatGPT'ye çizdirilecekler)

Ortak kurallar (her isteme eklenir): 16-bit pixel art, düz saf siyah (#000000) arka plan, HİÇ yazı/sayı/etiket/ok/ızgara çizgisi yok, destek/prop yok (zemin, silah standı, gölge, kamera yok), karakter sağa bakıyor, yerinde animasyon (yer değiştirmeden), her animasyon ayrı satır, kareler eşit aralıklı, aynı boyutta; kare başına karakter kesilmez ve komşu kareye taşmaz; aynı palet tüm karelerde; temiz keskin pikseller (anti-aliasing / bulanıklık yok); kan yok (yeşil sıvı / kıvılcım). Büyük sayfa (en az 2048 px genişlik) iste.

### 1) 1. perde askerleri: L1 sınır askeri, L2 fabrika robotu, L4 neon siber polis (YÜKSEK, 3 sayfa)
- Yer: L1 (set "" / "e"), L2 (set "f"), L4 (set "n"): şu an eski atlas karelerindeler, c/k/m/o/t/u/x/z setlerinden stil olarak geri.
- İstem şablonu (3 kez, KİMLİK satırını değiştir): "16-bit pixel art sprite sheet of a side-view enemy soldier, [L1: khaki border-guard soldier with helmet and rifle | L2: heavy industrial combat robot, orange and steel, glowing visor | L4: neon cyber-police trooper, dark armor with cyan and magenta light strips]. Facing right. Pure black #000000 background, no text, no labels, no grid lines, no props, no ground. One animation per row, evenly spaced frames, identical frame size: row 1 idle 4 frames; row 2 run 8 frames; row 3 walk 8 frames; row 4 shooting rifle forward 6 frames; row 5 throwing grenade overhead 6 frames; row 6 hit and death 9 frames (falls backwards, no blood, sparks only); row 7 aiming 3 poses: up, diagonal-up, down. In place, same height in every frame (about 40 px tall character). Same palette on all rows."
- Referans görsel: EVET: mevcut bir HD asker sayfası (ör. araclar/grafik/v543/kaynak altındaki k veya m sayfası) "aynı çizim stili ve kare düzeni" için.

### 2) 2. perde yaratıkları sayfası A: ahtapot, salyangoz, kurbağa (YÜKSEK)
- Yer: yaratik.gd türleri 2, 3, 5 (L12-21; 13/15/17 çok görülür). Şu an eski atlas: ahtapot (4 kare), salyangoz dur/tükür, kurbağa yürü/atak.
- İstem: "16-bit pixel art sprite sheet of three alien creatures, side view, facing right, pure black #000000 background, no text, no props, no ground, no blood (green fluid only). Creature A: floating purple tentacle octopus drone, glowing eyes. Row 1 idle hover 6 frames, row 2 drop spore attack 6 frames, row 3 death 8 frames. Creature B: armored acid-spitting snail, translucent green shell. Row 4 idle 4 frames, row 5 spit acid 8 frames, row 6 death 8 frames. Creature C: amphibian harpooner frog soldier. Row 7 patrol hop 6 frames, row 8 harpoon attack 6 frames, row 9 death 8 frames. One animation per row, in place, equal frame size (about 48x48 px each), evenly spaced."
- Referans: mevcut yengeç/sıçrayan sayfası (stil eşleşmesi) EVET.

### 3) 2. perde yaratıkları sayfası B: spor, yumurta kümesi, mayın, balık, kovan solucanı (ORTA-YÜKSEK)
- Yer: yaratik.gd türleri 4, 6, 7, 8, 9; yumurta kümesi L15/L16/L20 yengeç üretiyor (ölüm zinciri kaynağı: okunabilir telegraf animasyonu ver).
- İstem: "16-bit pixel art sheet, black #000000 background, no text, no grid, no ground: Row 1 floating spore pod, 4 frame pulse. Row 2 spore burst explosion 6 frames (spores scatter). Row 3 egg cluster idle 4 frames. Row 4 egg cluster opening and releasing a small crab 6 frames. Row 5 egg cluster destroyed 6 frames. Row 6 floating naval mine, 4 frame blink-free pulse (no flashing). Row 7 piranha-like fish leaping arc 8 frames. Row 8 burrowing sandworm emerging from ground and biting 10 frames. One animation per row, in place, facing right, equal frame size, same palette per creature."
- Referans: yok (ya da yengeç sayfası).

### 4) Zemin döşemeleri (ön plan) - 3 aile (YÜKSEK, tutarsızlığı kapatan en büyük iş)
- Yer: 19 tema `tiles.png` (şu an aynı şablonun renk kaydırması): 1. perde endüstri (L2 Demir, L3 Magma, L5 Buzul...), 2. perde organik/uzaylı (L12-21), gemi/uzay (L10, L19, L20).
- İstem (aile başına bir kez): "16-bit pixel art tileset sheet, 16x16 pixel tiles on a strict 16x16 grid, pure black #000000 background between tile groups, no text, no labels. [AILE: industrial steel factory floor with orange hazard stripes | organic alien hive flesh with glowing green veins | spaceship hull with blue panel lights]. Include: top-edge ground tiles (flat left, flat middle, flat right, inner corner), solid fill 4 variants, underside/ceiling tiles, vertical wall left and right, one-way thin platform 3 tiles, stairs 45 degrees up and down, hanging pipes / roots decoration, spike hazard 2 tiles, liquid surface 4 frames. Seamless tiling, same palette as the matching hand-drawn background."
- Referans: EVET: o aileye giren bir bölümün (L2 Demir, L4 Neon, 2. perde için L13) yeni arka plan görseli (palet uyumu) ve mevcut `tiles.png`.

### 5) Taretler: normal taret, lazer taret, arka plan topçusu (ORTA)
- Yer: taret.gd (L1-L4+), lazer_taret.gd (L3, L11), arka_topcu.gd (ufuk topçusu); `lazer_taret` kodla çiziliyor.
- İstem: "16-bit pixel art sprite sheet of wall-mounted enemy turrets, facing right, black #000000 background, no text, no props, no wall. Turret A (ground cannon): row 1 idle 3 frames, row 2 aiming rotation 8 poses from straight forward to straight up (clockwise), row 3 firing recoil 4 frames, row 4 destroyed with smoke 6 frames. Turret B (laser turret, glowing red lens): row 5 idle 3 frames, row 6 charge-up 6 frames, row 7 firing 3 frames, row 8 destroyed 6 frames. One animation per row, in place, equal frame size (~32x32), no flashing white frames."
- Referans: yok.

### 6) Kızıl Muhafız ve Öncü-07 (yalnız kullanıcı "yeniden çiz" derse; P4 karar)
- Yer: Gorunum seçim ekranı, oyuncu karakteri (o7_*, km_*). Önerim: çizdirme, palet kullan.
- Eğer çizilecekse (her biri ayrı sayfa; yeni Mavi Komando ile aynı satır düzeni): "16-bit pixel art sprite sheet of the same commando as the reference image, but [Öncü-07: black armor, orange shoulder guards | Kızıl Muhafız: red hooded scout with long cape]. Facing right, pure black #000000 background, no text, no grid, no props. One animation per row, in place, equal frame size: idle/breath 6, run 8, diagonal-up run 8, diagonal-up aim idle 4, aim up 4, crouch/prone 4, prone fire 4, jump somersault 16, dash 5, hit 3, death 10, swim 8, ladder climb 8."
- Referans: EVET (Mavi Komando sayfaları kare düzeni için: araclar/grafik/v545/kaynak/).

### 7) Normal düşman ve patron yenileme: 1. perde (Zehir Tankı, Kaya, Tırpan) (ORTA, lisans da çözer)
- Yer: L1 patron Zehir Tankı, L1 ara patron Kaya, L2 ara patron Tırpan (CraftPix; lisans riski + stil uyumsuz).
- İstem (her biri ayrı sayfa): "16-bit pixel art boss sprite sheet, side view facing left (toward the player), pure black #000000 background, no text, no props, no ground. [Zehir Tankı: massive green toxic-waste tank with a rotating cannon, hazard markings | Kaya: huge stone-skinned brawler with fists | Tırpan: giant mechanical scythe-armed spider walker]. Rows: idle 6 frames, walk 8 frames, attack 1 (primary) 8 frames, attack 2 (secondary) 8 frames, hit flash-free damaged pose 4 frames, death in 10 frames (explosion pieces, no blood). In place, equal frame size (about 200x200), same palette."
- Referans: EVET: mevcut kale çekirdeği patron sayfası (stil) ve mevcut patronun ekran görüntüsü (siluet).

### 8) Patlama ve çarpma efekt sayfası (ORTA)
- Yer: Efekt (`patlama_b` atlası, `oyun/efekt/*`), büyük patlama, mermi çarpması, toz.
- İstem: "16-bit pixel art VFX sprite sheet on pure black #000000 background, no text, no grid, no props. One animation per row, in place, centered, equal frame size 64x64: row 1 small explosion 8 frames (orange and yellow, no white flash frames), row 2 big explosion 12 frames, row 3 metal-debris burst 8 frames, row 4 green alien fluid splash 8 frames (not blood), row 5 energy hit spark 6 frames (cyan), row 6 fire hit spark 6 frames, row 7 ground dust landing puff 6 frames, row 8 smoke column rising 8 frames loop. Avoid pure white full-screen flashes."
- Referans: yok.

### 9) HUD parçaları (ORTA)
- Yer: oyun/arayuz/gosterge.gd (can kalbi, ısı çubuğu, skor plakası, patron can çubuğu çerçevesi, kredi simgesi), dokunmatik düğmeler.
- İstem: "16-bit pixel art HUD kit for a run-and-gun game on pure black #000000 background, no text, no numbers, no labels, no grid. Each element separate with generous spacing: full heart, empty heart, half heart (24x24); steel health bar frame empty (horizontal, 160x16) and a separate fill gradient strip; overheat gauge frame (horizontal, 80x12) with fill strip going blue to red; score plate frame (horizontal, 128x28); boss health bar frame with ornate end caps (horizontal, 240x20); weapon slot frame square 40x40; gold credit coin 4 frame spin 16x16; round touch-button base and pressed (64x64), triangular D-pad arrow. Metallic dark steel with orange accent."
- Referans: EVET: mevcut silah çerçevesi (assets/v543/silah) ve ana menü paleti.

### 10) Mağaza (Steam) görselleri ve ana kapsül (kullanıcı hazır deyince, DÜŞÜK-ORTA)
- Yer: Steam mağaza sayfası (header 460x215, küçük kapsül 231x87, ana kapsül 616x353, dikey 374x448, kütüphane hero 3840x1240, logo), iOS App Store ekran görüntüsü.
- İstem: "16-bit pixel art key art, wide cinematic composition: the blue commando in front firing a plasma rifle, a giant purple fortress core boss and a red alien hive behind, orange explosions, dusk sky, empty clean area on the left third and the center for a logo to be added later. NO TEXT, NO LOGO, no letters anywhere, no UI. Dark background fade at the edges, high contrast." (Yatay ve dikey (2:3) iki ayrı istek.)
- Referans: EVET: Mavi Komando sayfası + kale patron sayfası.

Not: arka planlar (L1, L3, L5-L21 SD) için sıradaki sanat isteği (aynı bölüm başına 1 görsel, 1672x941, katmanlı kesim) listeye girmedi; HD asker/zemin/yaratık işleri tamamlanınca 2. perde (L12-L21) ile başla.

