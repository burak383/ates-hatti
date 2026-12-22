# 12.21 · 4K çizimler ve geniş arka planlar

Ölçü: ekran 426x240 birim, 4K = 9 kat. Yeni HD çizim en az 8 piksel/birim olmalı. `Ayar.cozunurluk` iç çözünürlüğü (Ekran.ic, en çok 9, telefonda 6) seçer; test: `--cozunurluk 4k`. OTOMATİK + YÜKSEK kalite bilgisayarda pencerenin 1,5 katını çizer (hızlı ekran görüntüsü için `--kalite orta`). Oyun alanı 16:9 kalır, oran seçeneği yalnız pencereyi değiştirir. hd2d.gdshader `kenar` kenar basamaklarını yumuşatır.

Üretim (araclar/grafik/hd_oto, torch gerekir, bkz. sr.py): `buyut.py kare|serit|karo|ufuk|mermi`, sonra bir kez `buyut.py iki DOSYA...` (yerinde 2 kat; ikinci kez çalıştırma), sonra `cila.py` (kenar eritme, duman ve toz; şeffaflığı her çalışmada azaltır, bir kez çalıştır), en son `mekanik.py`, `dekor.py` ve `nano1222.py` (7. bölümün uzaylısı, taret, lazer taret, yumurta taret; nano1222/ çizimlerinden). `nisan.py` komandonun nişan karelerini (nisan12), `nehir.py` 8. bölüm nesnelerini, `harita.py NO RESİM` sefer haritalarını büyütür (yeni harita gelince işaretler ve yollar HaritaEkrani YER1_HD, YER2_HD ve ROTA1_HD, ROTA2_HD içinde). Atlas iki katına çıkınca onu kullanan bölge tabloları da iki katına çıkar (hd_komando RECTS, konvoy KES_HD, tekne, zirhli_arac, takip, gecis_sinematik, p16/tablo.json ölçeği). zirh05 atlasları UV ile okunur, değişmez.

Arka plan: `genis.py NN YENI.png` Nano Banana ile sağa genişletilmiş resmi eskisiyle hizalayıp assets/hd/ufuk/NN.jpg yazar (promptlar docs/ARKA_PLAN_PROMPTLARI.md). Yalnız `CizHD.ufuk` ile yükle. hd_manzara.gdshader görünen payı resmin oranından hesaplar.

Image olarak içe aktarılan dokular CizHD.doku ile yüklenir (mip'li, telefonda yarı ölçü; bilgisayarda `--telefon-doku` ile dene, `--bellek-rapor F` ölçer). Yeni HD jpg/png `load()` ile Image bekleniyorsa .import dosyasında importer="image" olmalı. Karo: assets/hd/karo, karo_hd() 18 piksellik dolgulu atlası dolgusuz HD sayfaya eşler. İsabet maskeleri her görünümde özgün PNG'den okunur (Serit.maske), HD dokudan okuma.

Çevrimiçi oyun adım adım eşlidir: oynanışı etkileyen kod yalnız Yerel.KURALLAR içindeki ayarlara bakabilir (evren_modu da bunlardan biri), görsel rastgelelik Parcacik.rng kullanır. Oynanış değişince Yerel.SURUM artmalı. Oyuncu mermisi her görünümde KOMANDO_NAMLU noktasından hesaplanır; Tabanca.HD64_NAMLU yalnız çizimi kaydırır.

Zemin çizgisi karo tepesinin 6 altındadır; 16'ya yuvarlanan nesnelerin çizimi 10 yukarı alınır (alev_jeti, elektrik_zemin, gaz_bacasi).

EkranHizi.sinir(): hedef ekran hızına eşitse sınırlayıcı kapalıdır (dikey eşitleme yeter); hız tutmazsa `bolen` artar. Kare ölçümü: `--kare-csv F --kare-log F`; bot_ms botun kendi süresidir.

# 12.20 · Piksel kalmayan HD

game/piksel_hd.gd (autoload PikselHD) HD görünümde malzemesi olmayan bütün 2B düğümlere piksel_hd.gdshader verir; TileMapLayer için karo=16 sürümü. Yeni özel gölgelendirici yazarsan HD'de texture() yerine game/piksel_hd.gdshaderinc içindeki piksel_hd() çağır. `material == null` denetleyen kod PikselHD.malzeme değerini de boş saymalı. Yeni _draw kodunda HD için game/ciz_hd.gd (CizHD.levha, isik, pul, bulut) kullan, draw_rect piksel desenleri retro görünümde kalsın. Sıvılar oyun/dunya/sivi64.gdshaderinc içinde.

Hikâye panelleri: araclar/grafik/hd_oto/hikaye.py, v545/kaynak içindeki 2172 piksellik çizimlerden assets/hd/hikaye üretir; eski komandoyu siler, kosu10 atlasındaki yeni komandoyu koyar. _m.png maskesinin R kanalı MAVİ, G kanalı KIZIL rolünün boyalı yerleridir (game/sahne/zirh20.gdshader). Panel ölçüsü set_size_override ile 406x144 kalır.

Önyükleme: oyun/cekirdek/on_yukleyici.gd ortak HD atlasları açılışta, bölümün çizimlerini Dunya kurulurken arka planda yükler. Hangi türün neyi istediği oyun/cekirdek/on_yukleme.json içindedir; yeni düşman veya patron eklenince `python3 araclar/on_yukleme_uret.py` çalıştır (`--denetle` güncel mi bakar). Yayın paketinde GDScript source_code boştur, çalışma anında betik metni okuma. Takılma ararken `--olcum DOSYA` kullan; "BOT girdi" satırları oyunun değil botun süresidir.

# 12.19 · HD kareler ve yaratıklar

assets/hd/oto/oto.json HD kareleri listeler: anahtar -> [çapa x, çapa y, genişlik, yükseklik] (oyun pikseli). Sprites._oto_ciz büyük dokuyu oyun ölçüsünde gösterir; düğümün scale, rotation ve material değerlerine dokunma, oyun kodu bunları kullanıyor. PNG'ler "image" olarak içe aktarılır. Üretim: araclar/grafik/hd_oto (uret.py hepsini baştan üretir; yaratik.py Nano çizimlerini pozlar, nesne.py nesneleri çizer, mech.py hasarlı Mech). Önce anahtarlar.txt dosyasını /tmp/dump/keys.txt yapıp testler/_dok_dok.gd çalıştır. Elle çizilen patronlar assets/hd/p16/tablo.json içinde kalır. hd12 ve hd13 testleri "-- --bolum 1" ister. Bot koşarken başka test çalıştırma, günlük dosyası ortaktır.

# 12.17 · HD buz ve mağara kayaları

`buz_kaya_b.png` ve `buz_kaya_a.png` buz teması için, `magara_kaya.png` ve `magara_sirt.png` mağara teması için kullanılır. Dış dama alanı gerçek alfaya çevrilmiştir; her temada dünya x konumuna göre iki görünüm sırayla seçilir. `testler/hd_kaya.gd` alfa, doku yönlendirmesi ve taban hizasını sınar.

# 12.16 · HD çevre sandığı

`assets/hd/dekor/sandik.png`, Nano Banana sandık çiziminden gerçek alfa ile temizlenmiştir. HD çevredeki sandık sprite'ı `cevre64.gd` içinde 32×32 oyun birimine çizilir; karo, çarpışma ve eşya yerleşimi değişmez. `testler/hd_sandik.gd` alfa kenarlarını ve görsel içeriği doğrular.

# 12.14 · HD sahneler

HD kamyon gövdesi ve ön paneli geçiş sinematiğinde birlikte oynar. Kum Solucanı ve Şahmeran dönüş noktaları boss_kum_solucani.gd içinde tanımlıdır. Dekor eşlemesi cevre64.gd içindedir. 8, 16 ve 32 bit modlarında klasik çizimler kullanılır.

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

Godot 4.8. Ana giriş game/main.gd, simülasyon oyun/dunya/dunya.gd. Görünüm evreni yalnızca menü tercihiyle seçilir; bölüm içinde geçiş yoktur. Eşli paylaşım game/ortak_paylasim.gd ve game/yerel.gd üzerinden yürür. Fizik 60 Hz kalmalı. Kayıt veya ağ kurallarını değiştirirken docs/MAGAZA_1190.md dosyasını oku. Test botunu kolay modda 1–21 tek oturumda da çalıştır. Bölümleri gruplamak silah devrini değiştirir. Denetim eşiklerini koru.

# Ateş Hattı 12.23 • Claude başlangıç rehberi

Godot 4.8 stable, mobil yapı 112. [Ana dal](https://github.com/vturkman/ates-hatti/tree/master). Türkçe yanıt ver. Önce docs/UC_EVREN.md, docs/EVREN_1000.md, docs/AG_840.md, docs/AG_830.md, docs/AG_820.md, docs/DEVIR_800.md ile DEGISIKLIKLER.txt başına bak. Kullanıcı yeni karakter çizimlerini onaylamadan görselleri değiştirme. Ana dalı geçmişi koruyarak güncelle.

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
| game/baslik.gd | main menu, subpages (Plakalar/SecimSeridi/Kutu), shop entry |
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

game/sahne/portre13.gd oyuncu seçimini senaryo rolüyle eşleştirir. assets/hd/portre13.png, özgün küçük portreler referans alınarak üretilen 3×2 konuşmacı atlasıdır. Son hücre oyuncu rengine boyanır. testler/portre13.tscn tüm ikilileri ve 21 bölümün telsiz satırlarını denetler. Kalan görsel işler docs/HD_1213.md dosyasında.

HD yazı katmanı game/yazi.gd içinde Barlow Condensed Bold kullanır. Lisansı assets/yazi/Barlow-OFL.txt içindedir. Yazı ölçüleri Jersey düzeniyle uyumlu kalır. game/ikon13.gd HD menü simgelerini çizer. 8, 16 ve 32 bit modlar Jersey piksel yazılarını ve özgün ikonları korur.
