# Ateş Hattı: savaş animasyonu ve oyun hissi planı

Kaynak: kod okuması (oyun/silah, oyun/oyuncu, oyun/dusman, game/parcacik.gd, game/isik.gd, game/ses.gd, oyun/dunya/kamera.gd) + Godot koşularından kare kayıtları.
Kayıt klasörü: /tmp/claude-0/-home-claude/c5bf1095-5bb8-53fa-acbe-7ba80bd1342c/scratchpad/savas_plan/
Proje dosyalarına dokunulmadı.

## 0. Neyi gördüm, neyi görmedim
GÖRDÜM (kare kare):
- 8 silahın ağız alevi, mermisi ve isabeti, Bölüm 1'deki ara patron "Kaya"ya karşı (konum 880,418, ateş T+B): w_N1 (tüfek), w_H1 (makineli), w_Y1 (yayılım), w_L1 (lazer), w_A1 (alev), w_G1 (güdümlü), w_R1 (roket), w_Z1 (şimşek), w_B1 (seken bomba), w_L3, w_R3, w_Y3 (seviye 3). Her klasör 2 karede bir PNG. Okunaklı özetler: cH.png, cY.png, cL.png, cA.png, cG1.png, cR1.png, cZ1.png, cB1.png, cR3.png; tüfek için c.png.
- Oyuncunun vurulması (kızıl yanıp sönme, geri savrulma yok): pv/ klasörü, özet cH2.png.
- Doğuş ışık sütunu (god modda çukura düşünce): bt/ klasörü.
GÖRMEDİM (uydurmuyorum):
- Büyük patron dövüşü (Zehir Tankı): konum tahminim yanlıştı, oyuncu çukura düştü. Büyük patron için yalnız kod okudum (patron_temel.gd, iskelet_serit.gd).
- Sıradan asker/taret/dron ölümü, oyuncunun ÖLÜM animasyonu, atılma (C tuşu betikte etki etmedi, atılma karesi yakalanmadı), sektirme. Bunlar için "kod okuması" olarak yazdım, görsel kanıtı yok.
- Ses ve titreşim duyulamaz; yalnızca koddan.

## 1. Şu anki durum
Kod gerçeği: dunya.salla(süre) kamerayı yalnızca ±2 px, iki karede bir yön değiştirerek titretir (kamera.gd, siddet yok, azalma yok). Hit-stop yok (tek istisna: sektirmede 0.14 sn x0.35 yavaş çekim, oyuncu.gd satır ~765). Gamepad titreşimi hiç yok (kodda start_joy_vibration araması sonuçsuz). Sarsıntı/flaş kapatma ayarı yok (Ayar'da böyle bir alan yok).

| Olay | Şimdi ne görünüyor | Zayıflık | Kanıt |
|---|---|---|---|
| Ağız alevi (tüfek/makineli/yayılım/lazer/alev) | Mermi sprite'ı doğrudan namlu ucunda beliriyor; HDIsik.parla ile 4 karelik küçük ışık. Namlu ağzında ayrı bir alev/ışın kareleri yok, kovan yok | Ateş "çıkıyor" ama "patlamıyor"; her silah aynı kalıp | cH.png, c.png |
| Mermi | Küçük parlak sprite, seviye 2-3 kısa iz. Tüfek mermisi küçük mavi damla | İz yalnız seviye>=2; seviye 1 mermiler sönük | c.png |
| İsabet (tüfek/makineli/yayılım/lazer) | 3 kıvılcım pikseli + küçük yıldız (kivilcim), ~6 kare | Yanında patron boyu ile kıyaslanınca çok küçük; yön bilgisi yok (mermi yönüne kıvılcım saçmıyor), duvar/zırh/et ayrımı yok | cH.png, cY.png |
| Düşman/patron vurulması | Tüm gövde 3 kare tam beyaz silüet (modulate 2,2). Geri savrulma, ezilme, hit-stop yok (Kaya gibi eski çizimli patronlarda) | Hızlı ateşte ve lazerde (5 parça) beyaz silüet 10+ kare üst üste kalıyor: patron "beyaz leke" olur, strobe ve okunaklılık sorunu; vuruşlar birbirinden ayrışmıyor | cH.png, cL.png, cB1.png |
| Lazer | Peş peşe dizilen parçalar, uzun mavi şerit; isabette küçük yıldız | İyi başlangıç, ama çarpma noktasında parlama/ışık yok | cL.png |
| Alev silahı | İnce turuncu kıvılcım oku; alev gibi değil, ağız ve yol boyunca ateş/duman parçacığı yok | İsim "ALEV SİLAHI", görüntü "turuncu lazer" | cA.png |
| Güdümlü | Yeşil mavi top, hafif iz; hedefe dönüş net | Kilitlenme göstergesi, füze izi yok | cG1.png |
| Roket | Ağızda sarı patlama, çarpınca piksel NES patlaması + HDIsik + kor: en iyi hissettiren | Kamera sarsıntısı yok (patlama için salla çağrılmıyor), duman izi yok, ses tek katman | cR1.png, cR3.png |
| Roket 3 | Ekranı sarı yıkayan büyük ışık patlaması | İyi ama flaş limiti/ayarı yok (erişilebilirlik) | cR3.png (son kareler) |
| Şimşek | Boss'ta ince zikzak çizgi, isabette yıldız | Çatal çok ince; çarpmada ışık yok | cZ1.png |
| Seken bomba | Parlak top, patlama + ışık | Seken sırada iz/kıvılcım var ama yetersiz | cB1.png |
| Isınma | Isı çubuğu HUD'da; aşırı ısınınca duman + "AŞIRI ISINDI!" | Isınırken silahta/namluda görsel ipucu yok (kızıl ısıtma yok), ses değişimi yok | tabanca.gd |
| Düşman ölümü (asker/taret/dron) | Kod: dusus_baslat = geriye savrulup düşme, sonra patlama; taret 4 küçük patlama; "enemy_down" sesi | Parçalanma/kan/metal parça yok, hit-stop yok, ölüm kıvılcımı yönsüz | dusman.gd (görsel kanıt yok) |
| Ara patron isabeti | Tam beyaz parlama, hasar çubuğu düşüyor | Aynı sorun: beyaz leke | cH.png |
| Büyük (iskeletli) patron | Kod: isabette yaylı ezilme (isabet_yay), parça parlaması (parlat_bolge), saldırıda hazırlık-vuruş-geri tepme, ölümde 10 patlama + 60 karelik sönme, "!" uyarısı | En gelişmiş katman; ama ölümde hit-stop/yavaş çekim/beyaz flaş yok, patlamalar rastgele 7 karede bir | patron_temel.gd, iskelet_serit.gd (görsel kanıt yok) |
| Oyuncu vurulması | Kızıl/mavi ardışık yanıp sönme (koruma 1,5 sn), 0,12 sn sarsıntı, ses; geri savrulma yok, kareler arası ekran tepkisi yok | Darbe anı (impact frame) yok; kızıl-mavi her 3 karede alternatif = hızlı strobe | cH2.png |
| Oyuncu ölümü | Kod: ölümde geri savrulur (-75,-135) sonra yerde yatar 1,6 sn | Hit-stop/yavaş çekim/kamera vurgusu yok (görsel kanıt yok) | oyuncu.gd |
| Doğuş | Işık sütunu + halka (iyi) | - | bt/ klasörü |
| Ses | Tek örnek/olay, perde varyasyonu yok, "hit" olayı hep "zirh" sesi (metal), 8 ses kanalı, aynı ses 30 ms'de bir | Et/metal/patron ayrımı yok, katman yok, yaklaşan darbe hissi yok | game/ses.gd |
| HUD tepkisi | Kalp/puan değişir, "UcanYazi" yükselen yazı | Vurulunca HUD sarsılmıyor, combo/çarpan yok vurgusu | gosterge.gd |

Genel teşhis: oyun "okunaklı ve temiz" ama düşük geri bildirimli. Elde zaten iyi parçalar var (HDIsik ışık, Parcacik, patronun yaylı iskeleti, roket patlaması); eksik olan katman: kamera ve zaman tepkisi, isabet kıvılcımının büyüklüğü/yönü, ses katmanı, titreşim, ölümün "tatmin edici" sonu.

## 2. Hedef: Galuga / Blazing Chrome / Metal Slug ilkeleri
- İsabet donması (hit-stop): vuruş anında 2-4 kare (33-66 ms) donma, yalnızca öldürücü/büyük isabette. Galuga'da elit ölümü ve patron aşaması geçişinde belirgin. Sürekli ateşte kullanılmaz.
- Ağız alevi kareleri: 2-3 karelik şekilli alev (yön ile döner) + namlu parlaması; Blazing Chrome'da silah başına farklı.
- Mermi izi ve "yaşlanan" mermi: kuyruk, ışık, çarpınca yüzeye göre farklı kıvılcım/parça.
- Kovan: yan ya da yukarı fırlayıp seken küçük sprite; piksel sanatta ses+görsel zenginliği ucuza verir.
- Düşmanın geri savrulması: ölürken mermi yönünde savrulma, vuruşta 1-2 px geri itilme.
- Parçalanma: ağır silahta (roket, bomba) kol/bacak/metal parçası; kan düzeyi seçeneklerle (metal parça/kıvılcım ya da ceset). Metal Slug'da ölümler abartılı ve komik.
- Işık patlaması: çok kısa (3-6 kare) beyaz-sıcak flaş ve ışık; zaten HDIsik var.
- Kamera: yön ve şiddet sönümlemeli (trauma^2), patlamada vuruş yönünde kısa "tekme", patron ölümünde yakınlaşma (zoom punch).
- Ses katmanları: ateş (tok vuruş + tiz klik), isabet (malzemeye göre), ölüm (ince çıtırtı + alçak gümbürtü), patlamada düşük frekans; perde ±%5 rastgele.
- Titreşim: Galuga/Blazing Chrome pad titreşimi; kısa vuruşlar, ateşte hafif, vurulmada orta, patron ölümünde uzun.
- Yavaş çekim anları: patron son vuruşu (0,3-0,5 sn x0,3), son kalp, sektirme (zaten var).
- HUD tepkisi: vurulunca kalpler sarsılsın, kırmızı kenar vinyeti, çarpan/puan sıçraması.

## 3. Öneriler
Boyut: S <= 0,5 gün, M ~1-2 gün, L > 2 gün. "Kod" = çizim gerekmez. Risk kısaltmaları: P performans, O okunabilirlik, 2P iki oyuncu, B bot/test.

Ortak altyapı (diğer her şeyin ön koşulu): yeni bir "Geri Bildirim" modülü (ör. oyun/efekt/geri_bildirim.gd, statik): salla(trauma, yön), dur(kare), titret(oyuncu_no, zayıf, güçlü, süre), flaş(renk, süre). Ayar bayrakları: Ayar.sarsinti (0-100), Ayar.flas_azalt, Ayar.titresim (0-100). Böylece erişilebilirlik tek yerden.

| # | Öneri | Ne yapılır | Neden hissi artırır | Dosyalar | Boyut | Çizim | Risk |
|---|---|---|---|---|---|---|---|
| 1 | Trauma tabanlı kamera sarsıntısı | Kamera._sarsinti süre yerine trauma (0-1, azalan), offset = trauma^2 x gürültü (sin toplamı), yalnızca tam piksel; dunya.salla(süre) çağrıları korunur (süreyi trauma'ya çevir) ve yeni salla2(trauma, yön) eklenir. Roket/bomba/büyük patlama/patron ayağı için çağrı | Şimdiki ±2 px iki yönlü titreme "cızırtı", ağırlık hissettirmiyor | kamera.gd, dunya.gd, patlama.gd, mermi.gd | S | Kod | O: kamera ile arka plan alt piksel kayması (HD) taşmasın; B: bot yok etki |
| 2 | Erişilebilirlik ayarları | Sarsıntı %, flaş azalt, titreşim %; ayar menüsüne satır (baslik.gd), cfg'ye kayıt (ayar.gd) | Beyaz flaş ve sarsıntı bazı oyuncuları rahatsız eder; ayrıca TV'de kullanıcı tercihi | ayar.gd, baslik.gd, geri bildirim modülü | S | Kod | - |
| 3 | Gamepad titreşimi | Input.start_joy_vibration(cihaz, zayıf, güçlü, süre): ateş (zayıf 0,15 / 0,04 s, makineli seyrek), vurulma (0,6/0,8 / 0,25 s), roket patlaması (0,2/0,7 / 0,2 s), patron ölümü (0,5/1,0 / 0,8 s), ısınma kilidi (nabız). Oyuncu no -> cihaz kimliği: 1. oyuncu ilk pad, 2. oyuncu ikinci pad (main.gd'deki eşleme) | Pad ile TV'de oynayan için en ucuz "fiziksel" geri bildirim. Godot 4.7'de destekli; yalnızca titreşim destekleyen pad'de çalışır, desteklemeyende sessiz geçer | geri bildirim modülü, oyuncu.gd (vur), tabanca.gd (ates), mermi.gd (patla), patron_temel.gd | S-M | Kod | 2P: her oyuncuya kendi pad'i; ateşte çok sık çağrı pil/titreşim yorar: sınırla. Cihaz yoksa get_connected_joypads boş. Doğrulanamaz (bu ortamda pad yok), gerçek pad ile denenmeli |
| 4 | İsabet kıvılcımı büyütme ve yön | kivilcim(): mermi yönünün tersine koni, 6-10 parça, 1 px "tink" çizgi; zırhta sarı, ette kırmızı-turuncu (Dusman.tur'a göre), 2 karelik çarpma flaşı (beyaz 6 px halka). Seviyeye göre sayı artar | Şimdi 3 piksel = hissedilmiyor. Hasar yerinde görünür | dunya.gd (kivilcim), parcacik.gd, mermi.gd, dusman.gd | S | Kod | P: Parcacik.EN_FAZLA 600'e dayanmasın (makineli + yayılım); sayıyı ateş hızına göre kıs |
| 5 | Beyaz silüet yerine yumuşak isabet parlaması | _parla süresi 3 kare -> 2 kare ve yoğunluk 2,2 -> 1,5 (renk ağırlıklı; gölgelendirici ile yalnızca kenar+ton); lazer çok-vuruşta tek parlama (en az 4 kare ara). Patron için zaten iskelet parlaması var, eski çizimli patron/ara patron için bu | Beyaz leke okunabilirliği bozuyor ve strobe, TV'de göz yorar | dusman.gd (_ciz), patron_temel.gd (_ciz), parca_parlama.gdshader | S | Kod/gölgelendirici | O: parlamanın hasar hissini azaltmaması gerekir: ses ve kıvılcım ile dengele |
| 6 | Küçük hit-stop (yalnızca öldürücü ve büyük) | Engine.time_scale yerine yerel donma: Dusman/Patron _physics_process'i 2-3 kare atlasın + sprite 1 px titreşim; küresel donma yalnız patron ölümü, oyuncu ölümü, ara patron bitişi (3-5 kare). time_scale kullanılırsa yalnız ==1.0 iken (bot --hiz ve sektirme yavaş çekimi ile çakışmasın) | Vuruşun ağırlığı; Galuga'nın imzası | dunya.gd (yeni donma sayacı), dusman.gd, patron_temel.gd, oyuncu.gd | M | Kod | B: bot hızlandırması Engine.time_scale'i kullanıyor (main.gd:1033); iki yavaş çekim üst üste binmeyecek. Ses yavaşlamaz: donma kısa tutulmalı. Giriş tamponu: oyuncu donma sırasında basarsa kaybolmamalı. 2P: küresel donma ikinci oyuncuyu da dondurur, bu yüzden küçük süre |
| 7 | Ağız alevi karelerinin tasarımı | Namlu ucuna silaha özel 2-3 karelik parlama: tüfek kısa mavi çatal, makineli sarı kıvılcım, yayılım geniş koni, lazer lens parlaması, alev dil, roket duman + geri tepme. Kodla (_draw / Parcacik) ya da küçük sprite; silah_aurasi.gd'deki kit ile aynı mantık | Şimdi mermi çıkışı "çıplak" | tabanca.gd (ates), silah_aurasi.gd veya yeni MermiAlevi düğümü | M | Kodla başla, sonra isteğe bağlı çizim | O: karakterin ön koluna binmesin |
| 8 | Kovanlar | Her atışta (silah türüne göre) küçük kovan sprite: yukarı-arkaya fırlar, 1 seken, 0,5 sn sonra söner. Roket/lazerde yok. Piksel kare 1-2 px. Çizim ya da renkli 2x1 piksel | Hem görüntü hem hareket hissi; ucuz | tabanca.gd, yeni Kovan düğümü (efekt/) | S | Kod (2x1 px) | P: makineli saniyede 9 kovan: havuz (en çok 24) |
| 9 | Mermi iz ve çarpma yüzeyi | Seviye 1 mermiye de 3 karelik iz; çarpmada yüzeyin türüne (zemin/düşman/zırh/patron) göre farklı parçacık; duvar/zemin çarpmasında toz | Mermi "uçar", yüzeye "çarpar" | mermi.gd | S | Kod | P |
| 10 | Düşman geri itilmesi ve ölüm savrulması | Vurulan sıradan düşman 1-2 px geri (0,08 sn yaylanma); ölürken mermi yönünde savrulma (şimdi sabit DUSUS_HIZ), büyük silahta daha uzağa | Vuruşun fiziksel karşılığı | dusman.gd (vur, dusus_baslat) | M | Kod | Fizik: yalnızca görsel offset, çarpışma kutusu aynı kalsın; bot yolu etkilenmesin |
| 11 | Parçalanma / ölüm parçaları | Büyük silah ya da roket ile ölen düşmandan 4-8 parça (metal kıvılcım, mekanik dişli, et/sümük parçası kan düzeyi ayarına göre) fırlar ve seker, 0,6 sn söner; taret/dronda metal çarkı | Metal Slug tadı; her ölüm farklı | dusman.gd, yeni parca efekti (Parcacik tür 3: "kırıntı"), temaya göre renk | M | Kod (renkli piksel) | Kan düzeyi (bkz. 5. bölüm açık soru) |
| 12 | Işık patlaması ayarı | Patlama flaşı: 3-6 kare beyaz-sıcak, hızlı sönme; HDIsik havuzu (24) dolmasın. Flaş azalt ayarı bunu renk tonuna çevirir | Mevcut roket 3 ışığı güzel ama sürekli ve geniş | patlama.gd, isik.gd | S | Kod | Erişilebilirlik: 3 flaş/sn |
| 13 | Isınma görsel/işitsel | Isı arttıkça namlu kızıl parlama, duman, hafif titreme ve ses perdesi yükselsin; kilitte buhar | Isınma sistemi şimdi yalnızca HUD'da | tabanca.gd, silah_aurasi.gd, ses | M | Kod | O |
| 14 | Oyuncu vurulma tepkisi | Vurulma anında 3-4 kare donma + kısa beyaz karakter + 1 px geri savrulma (kontrol kaybı yok) + kenar kızıllığı vinyeti 0,3 sn; yanıp sönmeyi alternatif kızıl-mavi yerine "şeffaflık nabzı" yap | Şimdiki kızıl-mavi 3 karede alternatif strobe; "vuruldum" anı belirsiz | oyuncu.gd (vur), oyuncu_gorunum.gd, gosterge.gd | M | Kod | Gamepad titreşimi ile eşlenmeli (#3); O |
| 15 | Oyuncu ölümü sahnesi | Ölümde 6 kare donma, kısa yavaş çekim (0,35 x 0,5 sn), ışık flaşı, kamera ölüm noktasına küçük zoom, "olum" sesi öncesi sessizlik kesiti | Ölüm "adil ve etkileyici" olur | oyuncu.gd (vuruldu), dunya.gd, kamera.gd | M | Kod | Ses yavaşlamaz; ölüm sonrası hızlı yeniden doğuş akıcılığı bozulmasın |
| 16 | Patron ölümü finali | Son vuruşta 6 kare donma, beyaz flaş (flaş azalt açıksa renk tonu), yavaş çekim 0,4 sn x0,3, sonra patlama zinciri (şimdi her 7 karede rastgele) artan sıklık ve kamera sarsıntısı ve "büyük" ses; en sonda kamera zoom punch + puan sıçraması | Büyük patron ölümü oyunun en büyük ödülü | patron_temel.gd (_start_death/_die), veri_patronu.gd, kamera.gd | M | Kod | O; B: bot patron ölümünü bekler (süre uzarsa zaman aşımı), bot --hiz altında yavaş çekim atlanmalı |
| 17 | Patron saldırı hazırlığı ("!") | "!" yanında yerde hedef gölge/çizgi, saldırıdan 6 kare önce patron 1 kare tam parlar (telegraf), ses yükselen perde. İskelet zaten hazırlık-vuruş yayına sahip | Okunabilirlik ve gerilim | patron_temel.gd (_warn), iskelet_serit.gd | S-M | Kod | O: aşırı efekt saldırı okunmasını bozmasın |
| 18 | Ses katmanları | Aynı olaya 2-3 örnek rastgele (perde +-%6, ses +-1 dB), isabet sesi malzemeye göre (metal "zirh", et "vurus_et", patron "parca"), patlamada alçak gümbürtü katmanı; araclar/ses/sentez.py ile yeni sesler | Ses ucuz ve güçlü; şimdi her şey aynı | game/ses.gd (play'e perde/varyasyon), araclar/ses/efektler.py, assets/sfx | M | Ses sentezi (kod) | 8 ses kanalı: yığılma; ayrı bir "darbe" kanalı |
| 19 | HUD tepkisi | Vurulunca kalp sarsılsın ve kırmızı parlasın, çarpan arttıkça "x2.5" sıçrasın, boss çubuğu hasarda kısa beyaz vurgu ve gecikmeli kırmızı iz (kayıp hasar) | Patron çubuğunda hasarın görünür olması | gosterge.gd | S | Kod | - |
| 20 | Silah kimliğine özel görünüm | Alev silahına gerçek ateş dili (parçacık + duman), şimşek çatalını kalınlaştır, güdümlü için kilit halkası, seken bombaya iz | Şimdi bazı silahlar renk dışında benzer (alev = turuncu lazer) | mermi.gd, parcacik.gd, silah_ikon.gd | M | Kod, istenirse yeni çizim | O |
| 21 | Zoom punch ve vurgu kamerası | Kamera.zoom 1.0->1.03 kısa nabız (piksel mükemmelliği bozmaması için tam sayı ölçek korunur; yalnızca HD katmanda), patron girişinde yavaş yaklaşma | Sinematik anlar | kamera.gd, ekran.gd | L | Kod | Piksel keskinliği (olcek_tam), TV ölçeği: dikkatli; bu yüzden en sonda |
| 22 | Yeni çizimler (isteğe bağlı) | Ağız alevi sprite sayfası (silah başına 3 kare), kovan, düşman parçalanma parçaları, isabet halkası; araclar/beceriler/create-game-assets hattı (Stable Diffusion) ile | Kod efektinden daha "çizili" görünüm | assets/efekt/ (yeni), sprites.gd | L | Evet | Stil tutarlılığı, atlas boyutu |

Titreşim değerlendirmesi: Godot 4.7'de Input.start_joy_vibration(device, weak, strong, duration) kullanılabilir; Xbox/PS pad'lerde çalışır, Windows paketinde ek bağımlılık yok. TV'de Windows ile oynanan bir pad için en iyi fayda/maliyet oranına sahip (#3). Hız sınırı koyup, duraklatmada Input.stop_joy_vibration çağırmak gerekir. İki oyuncuda Girdi.no -> cihaz eşlemesi kullanılmalı. Bu ortamda pad olmadığından davranış doğrulanamadı.

## 4. Yol haritası (3 dalga)
Kurallar: Her paket kendi worktree'sinde, aynı dosyaya iki paket dokunmaz. Doğrulama: --god ile ilgili silahı koş (komut aşağıda), ekran görüntüsü karşılaştırması + bot koşusu (bölüm 1, 6, 13 bitmeli).
Ortak test komutu: `DISPLAY=:99 godot --fixed-fps 60 --path . --resolution 852x480 -- --windowed --sessiz --bolum 1 --sahnesiz --god --silah H --seviye 1 --konum 880,418 --input GIRDI.txt --shots DIZIN --shot-every 2 --frames 320` (GIRDI: `1 RIGHT` / `60 RIGHT+B+T`; konum 880,418'de "Kaya" ara patronu çıkıyor). Dikkat: bu konum Bölüm 1 içinde; ateşin sürekli çıkması için B+T birlikte basılı olmalı.

### Dalga 1: hemen, düşük maliyet, büyük etki (hepsi kod)
- Paket 1A (altyapı): geri_bildirim.gd (+ Ayar.sarsinti/flas_azalt/titresim, menü satırı). Dosyalar: yeni oyun/efekt/geri_bildirim.gd, game/ayar.gd, game/baslik.gd. Kabul: ayar kaydedilir ve yeniden açılınca korunur; %0 sarsıntıda kamera offset her zaman 0; menüde 3 satır. Test: oyunu aç, ayar değiştir, cfg dosyasına bak.
- Paket 1B (kamera): trauma sarsıntı (#1). Dosyalar: kamera.gd, dunya.gd, patlama.gd (yalnızca salla çağrıları). Kabul: roket patlamasında belirgin ama 1,5 sn'de biten sarsıntı; hiçbir kamera pozisyonu yarım piksel olmasın; bot 1, 6, 13 bitsin. Bağımlılık: 1A'nın ayar değerleri (1A bitince birleştir).
- Paket 1C (isabet): kıvılcım büyütme, silüet yumuşatma, mermi izi (#4, #5, #9). Dosyalar: dunya.gd (kivilcim), parcacik.gd, mermi.gd, dusman.gd (_ciz), patron_temel.gd (_ciz). Kabul: aynı w_H1 koşusunda boss beyaz silüeti en çok 2 ardışık kare; kıvılcım >=8 parça; Parcacik 600 tavanına dayanmıyor (kare süreleri --olcum ile 1 ms'den fazla artmamalı).
- Paket 1D (pad titreşimi): #3. Dosyalar: geri_bildirim.gd'ye bir fonksiyon + çağrı noktaları oyuncu.gd (vur), tabanca.gd (ates), mermi.gd (patla), patron_temel.gd (_start_death). Kabul: gerçek pad ile ateş/vurulma/patlama/patron ölümü hissi; pad yokken hata yok. Not: 1B ve 1D aynı satırlara dokunabilir (mermi.gd): sırayla birleştir.
- Paket 1E (HUD): #19. Dosya: gosterge.gd. Kabul: vurulunca kalpler sarsılır.
- Paket 1F (ses): #18 (yalnızca perde/ses varyasyonu ve yeni sesler). Dosyalar: game/ses.gd, araclar/ses/*.py, assets/sfx. Kabul: aynı sesin ardışık iki çalışı farklı perde; yeni et/metal isabet sesi.

### Dalga 2: orta
- Paket 2A (hit-stop): #6, #14, #15. Dosyalar: dunya.gd, dusman.gd, oyuncu.gd. Kabul: 3 kare donma yalnızca ölümde ve vurulmada; bot --hiz 16 ile bölüm 1 hâlâ biter; sektirmenin yavaş çekimi ile çakışmaz; donma sırasında basılan tuş kaybolmaz.
- Paket 2B (ağız alevi + kovan): #7, #8, #13. Dosyalar: tabanca.gd, silah_aurasi.gd, yeni oyun/efekt/kovan.gd. Kabul: 9 silahın hepsinde namlu parlaması görünür; kovan havuzu <=24.
- Paket 2C (düşman ölümü): #10, #11. Dosyalar: dusman.gd, parcacik.gd, asker/taret/dron ölüm betikleri. Kabul: asker ölümünde mermi yönünde savrulma; çarpışma kutuları ve bot davranışı aynı.
- Paket 2D (patron): #16, #17. Dosyalar: patron_temel.gd, veri_patronu.gd, iskelet_serit.gd (yalnız telegraf). Kabul: bir patron öldüğünde donma + flaş + zincir; saldırı okunabilir; botun patron testleri bitiyor.
- Paket 2E (silah kimliği): #20. Dosyalar: mermi.gd, silah_ikon.gd. (2B ile mermi.gd çakışır: sıraya koy.)

### Dalga 3: büyük
- Paket 3A: yeni çizimli ağız alevi/kovan/parça sayfaları (#22) (araclar hattı, ev bilgisayarı SD).
- Paket 3B: zoom punch, patron girişi kamerası (#21).
- Paket 3C: oyunculara yavaş çekim anları ve tekrar (son kalp, patron son vuruşu), seviye bazlı ince ayar.
- Paket 3D: tüm bölümlerde denge: efekt yoğunluğu, performans ölçümü (--olcum), 2P denemesi.

## 5. Açık sorular (kullanıcıya)
1. Kan/parçalanma düzeyi: yalnızca metal ve kıvılcım (temiz), yoksa et ve sümük parçaları da (Metal Slug gibi) olsun mu? Seçenek menüde ayar olarak da konabilir.
2. Kamera sarsıntı şiddeti: hafif / orta / güçlü; varsayılan hangisi olsun?
3. Beyaz flaş (patlama ve patron ölümü) varsayılan açık mı olsun, yoksa renkli ton mu?
4. Gamepad titreşimi varsayılan açık mı? Hangi pad'i kullanıyor (Xbox/PS/diğer)?
5. Kısa donma (hit-stop) çok kısa kalsın mı (2 kare) yoksa belirgin mi (4-6 kare), özellikle patron ve ölümde?
6. Yeni görseller (ağız alevi, kovan) için önce kodla yaklaşık yapıp sonra çizim ister misin, doğrudan çizim mi?
7. Çok oyunculu modda küresel donma ve sarsıntı ikinci oyuncuyu da etkilesin mi?
8. Ses: yeni isabet/ölüm seslerinin tonu (daha sert/arcade ya da gerçekçi)?
