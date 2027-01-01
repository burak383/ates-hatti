## Settings and progress (autoload "Ayar"): difficulty and the levels that
## have been reached. Saved to user://ayarlar.cfg (on Windows:
## %APPDATA%\AtesHatti\ayarlar.cfg).
extends Node

enum { KOLAY, NORMAL, ZOR }
const ADLAR := ["KOLAY", "NORMAL", "ZOR"]

## What each difficulty changes:
##   can           lives at the start of a game
##   zirh          hits a life can take (shown as hearts when more than 1)
##   silah_kalir   the weapon is kept after losing a life
##   mermi_hiz     enemy bullet speed multiplier
##   ates_arasi    multiplier for the pause between enemy volleys
##   ilk_ates      extra frames before an enemy that just appeared shoots
##   dogus_koruma  frames of blinking invulnerability after a new life
##   cukur_guvenli falling into a pit costs a heart instead of a life
##   patron_can    boss hit points multiplier
##   dusman_can    v1.9.2: hit points multiplier of the other enemies that
##                 take more than one hit (turrets, drones, spider robots...)
##   devam         continues after game over (-1 = unlimited)
##   zeka          12.28: 0..1, düşman ve patron kararlarının ne kadar akıllı olduğu (öngörü, kaçınma, saldırı seçimi)
##   ekstra_can    points for each extra life (kontroller.cfg [oyun]
##                 ekstra_can=N overrides it for every difficulty)
const DEGER := [
	# v1.9.2 (easier): KOLAY 4 hearts (was 3), NORMAL 2 (was 1); enemies and
	# bosses need fewer hits; a little more time between enemy volleys
	{"can": 5, "zirh": 4, "silah_kalir": true, "mermi_hiz": 0.75, "ates_arasi": 1.7, "ilk_ates": 45,
		"dogus_koruma": 0xc0, "cukur_guvenli": true, "patron_can": 0.45, "dusman_can": 0.5,
		"devam": -1, "ekstra_can": 20000, "zeka": 0.35},
	{"can": 3, "zirh": 2, "silah_kalir": false, "mermi_hiz": 1.0, "ates_arasi": 1.1, "ilk_ates": 0,
		"dogus_koruma": 0x80, "cukur_guvenli": false, "patron_can": 0.7, "dusman_can": 0.55,
		"devam": 3, "ekstra_can": 30000, "zeka": 0.7},
	{"can": 3, "zirh": 2, "silah_kalir": false, "mermi_hiz": 1.12, "ates_arasi": 0.96, "ilk_ates": 0,
		"dogus_koruma": 0x80, "cukur_guvenli": false, "patron_can": 0.80, "dusman_can": 0.68,
		"devam": 1, "ekstra_can": 50000, "zeka": 1.0},
]
const PATH := "user://ayarlar.cfg"

var zorluk := KOLAY
var zorluk_kayit := -1   # 12.52: oyuncu bölümü kendi zorluğuyla oynanırken dosyaya yazılacak asıl seçim
var acik_bolum := 1      # highest level that can be picked on the title screen
var dereceler := {}      # v5.4: level number -> best grade ("S", "A", "B", "C")
var bolum_rekorlari := {} # v5.33: level number -> highest score collected in that level
# v5.21: meydan okuma görev kimliği -> { "m": madalya harfi, "sure": kare } (en iyisi)
var madalyalar := { }
# v5.22: mağaza parası; bölüm sonlarında kazanılır (Magaza.bolum_kredisi)
var kredi := 0
var kredi_islemleri: Array = []  # Bakiye ile aynı dosyada, tek yazma işlemi.
# v5.26: alınmış Zihin Parçalarının bölüm numaraları (beşi de varsa gizli son)
var parcalar: Array = []
var finaller := 0
# v5.23: ÖZEL MODLAR > TEK VURUŞ: her zorlukta tek kalp, kredi x1,5
var tek_vurus := false
# v5.22: mağazadan alınan ve şu an takılı yetenek kimlikleri (takılı en çok 2)
var yetenek_alinan: Array = []
var yetenek_takili: Array = []
var ekstra_can_ayar := 0  # from kontroller.cfg; 0 = use the difficulty's value
## kontroller.cfg [oyun] asagi_zipla_atil: down + jump on the ground dashes
var asagi_zipla_atil := true
## v4.0: the gun heats up (AYARLAR > ISI SİSTEMİ; off = the old endless fire)
var isi_sistemi := true
## v5.44: hikâye bölümlerinin başında / sonunda telsiz konuşmaları (AYARLAR > TELSİZ)
var telsiz := true
## v4.0: "tr" or "en" (AYARLAR > DİL / LANGUAGE; first run: the system's)
var dil := Dil.cihaz()

var kosu_en := {}         # RASTGELE KOŞU'nun en iyisi: {"oda", "puan", "sure", "tohum", "sayi"} (Kosu.en_iyi_mi)
var oda_deger := {}       # RASTGELE KOŞU: o odada zorluğun yerine geçen değerler (Kosu.deger_ayarla); kaydedilmez

## Settings menu (v1.5). Defaults come from kontroller.cfg; what is changed
## in the game's AYARLAR menu is saved to user://ayarlar.cfg and wins.
var ses_muzik := 7        # 0 (off) .. 10
var telsiz_sesi := false
var telsiz_swap := false
var ses_efekt := 9
var mermi_parlak := true  # glowing bullets (false: the old small ones)
var otomatik_ates := true  # basılı tutunca seri atış
var olcek_tam := false    # whole-number screen scaling only
# Görsel tercih fizik veya ağ paketlerini etkilemez.
# 12.31: çizim her görünümde HD'dir; 32, 16 ve 8 bit son görüntünün piksele ve az renge çevrilmiş hâlidir (Ekran, bit.gdshader).
const EVRENLER := [64,32,16,8]
signal evren_gorunumu_degisti
var evren_modu := 64:
	set(yeni):
		if evren_modu != yeni:
			evren_modu = yeni
			evren_gorunumu_degisti.emit()

static func evren_tercihi(cfg: ConfigFile) -> int:
	var secim = cfg.get_value("ayar","evren",64)
	return int(secim) if secim is int and secim in EVRENLER else 64

var grafik_hd := true     # v3.0: HD-2D picture (lights, glow, depth); false: classic pixels only
var tam_ekran := true
## v5.52: mobil (iOS) - dokunmatik düğmeler (AYARLAR > GÖRÜNTÜ VE SES, yalnız dokunmatik cihazda)
var solak := false
var dugme_yerleri: Dictionary = {}
var dokunmatik_boyut := 100     # % (60-130)
# Hareket hızı fizik kare hızından bağımsızdır.
var seri_kosu := true
var sabit_kol := true              # 12.58: yön kolu yerinde durur, ilk dokunuş hemen yön verir
var hassasiyet := 1
var dokunma_titresim := 1          # 0 kapalı, 1 hafif, 2 güçlü
var kaydir_ates := true
var oto_kos := false
var yardim := 1
var yari_cap := [100,100,100]

func profil_uyuyor() -> bool:
	var i := hedefleme
	return hassasiyet==[1,2,1][i] and yardim==i and kaydir_ates==(i!=0) and oto_kos==(i==1) and hedef_ates==(i==2) and yari_cap==[[100,100,100],[95,105,105],[105,100,95]][i]

func profil_sec(i:int) -> void:
	# Solak modu ve kullanıcının taşıdığı merkezler profilden bağımsız.
	hassasiyet = [1,2,1][i]
	hedefleme = [0,1,2][i]
	yardim = [0,1,2][i]
	kaydir_ates = i!=0
	oto_kos = i==1
	hedef_ates = i==2
	yari_cap = [[100,100,100],[95,105,105],[105,100,95]][i].duplicate()

var hedef_ates := false
var uyarlanir := OS.has_feature("mobile")
var pil := false
var anlik_kalite := -1
var hedefleme := 1 # klasik, serbest, destekli
var dokunmatik_alfa := 58       # % (15-80)
## v5.61: GÖRÜNTÜ KALİTESİ: 0 DÜŞÜK (ışık / bloom kapalı, 1x çözünürlük; zayıf telefon),
## 1 ORTA (HD iç çözünürlük en çok 3x, ışık açık, bloom kapalı; mobil varsayılanı),
## 2 YÜKSEK (ekrana en yakın tam kat iç çözünürlük, ışık + bloom; masaüstü varsayılanı).
## Eski `mobil_dusuk` (v5.52-v5.60) kayıtları yüklenirken buna çevrilir.
const KALITE_ADLARI := ["DÜŞÜK", "ORTA", "YÜKSEK"]
const KALITE_IC_AZAMI := [2, 3, 9]      # 9 kat = 3834x2160
const COZUNURLUK := [0, 720, 1080, 1440, 2160]     # 0: ekranın kendi çözünürlüğü
const COZUNURLUK_ADLARI := ["OTOMATİK", "720P", "1080P", "2K", "4K"]
var cozunurluk := 0
var oran_1610 := false                  # pencere biçimi 16:10
var kalite := 1 if OS.has_feature("mobile") else 2
## v1.8: the player's look: 0 classic hero, 1 red soldier, 2 blue soldier
## (araclar/grafik/oyuncu_asker.py)
var karakter := 1          # v4.0: KOMANDO (the main look) by default
var oyuncu_sayisi := 1     # v3.6 co-op: 1 or 2 players (title menu)
var egitim := true         # v3.6: training tasks for new players (AYARLAR > EĞİTİM)
var egitim_bitti := false  # all of them done once
## v4.0: the red and blue soldier looks were removed (their sheets' licence
## was unknown); a saved 1 / 2 / 3 becomes KOMANDO
const KARAKTER_ADLARI := ["KLASİK", "KOMANDO"]
const KARAKTER_ONEK := ["p", "pg"]
## v5.41: KOMANDO ailesinin görünümleri (bkz. Gorunum): oyuncu başına seçili kimlik. `gorunum`
## etkin değerdir (test bayrağı --karakter ID dosyaya yazılmaz); `gorunum_kayit` dosyadaki değerdir.
## `gorunum_acik`: mağazadan alınan ya da koşuluyla açılan görünümler.
var gorunum: Array = ["komando", "hayalet"]
var gorunum_kayit: Array = ["komando", "hayalet"]
var gorunum_acik: Array = []
var mermi_renk := "iz_asil"         # oyuncu mermisi (Gorunum.MERMILER)
var renk := "beyaz"                 # Komando'nun kıyafeti (Gorunum.RENKLER)
var puan_istendi := 0               # mağaza puanı istenen son bölüm (Satin.PUAN_BOLUM)
var koleksiyon_odul := 0            # verilen koleksiyon ödülü sayısı (Magaza.ODUL)
var iz_renk := "atl_asil"           # atılma gölgesi (Gorunum.IZLER)
var silah_renk := "sl_asil"         # tüfeğin kaplaması (Gorunum.SILAHLAR)
var sezon := {}                     # sezon yolu (Sezon)
var etkinlik := {}                  # özel gün etkinliği (Sezon)
var dron_tecrube := {}              # gövde -> dron yanındayken yenilen düşman (DronGovde.TECRUBE)
var dron_govde := "gv_gozcu"        # yardımcı dronun gövdesi (Gorunum.GOVDELER)
var dron_renk := "dr_asil"          # yardımcı dron (Gorunum.DRONLAR)
## v1.9.1: enemy bullet speed (AYARLAR > DÜŞMAN MERMİSİ), on top of the
## difficulty's mermi_hiz: YAVAŞ, NORMAL (the default, slower than before
## v1.9.1) or HIZLI (as fast as up to v1.9)
var mermi_hizi := 1
const MERMI_HIZI_ADLARI := ["YAVAŞ", "NORMAL", "HIZLI"]
const MERMI_CARPAN := [0.6, 0.75, 1.0]
## v5.32: oyun hissi (AYARLAR > GÖRÜNTÜ VE SES). Kamera sarsıntısı 0-100
## (0 kapalı, 50 orta = varsayılan, 100 çok güçlü; bkz. GeriBildirim),
## flaş azaltma (büyük ışık parlamaları yumuşar) ve gamepad titreşimi.
var sarsinti := 50
## v5.32: IŞIK HASSASİYETİ sayfası (Erisim). flas_azalt artık 3 kademe: 0 NORMAL,
## 1 AZALTILMIŞ, 2 KAPALI (eski kayıtta bool: true = AZALTILMIŞ).
var flas_azalt := 0
var yanip_yumusak := false     # YANIP SÖNME: YUMUŞAK (3 Hz altı, solma)
var parlak_kisik := false      # PARLAK IŞIKLAR: KISIK (HDIsik, bloom)
var arka_sakin := false        # ARKA PLAN EFEKTLERİ: SAKİN (şimşek, alarm, elektrik)
var isik_uyarisi_goruldu := false  # ilk açılış ışık hassasiyeti uyarısı gösterildi
var titresim := true
## v5.35: vuruş / ölüm anında 2-10 karelik kısa küresel donma (hit-stop; AYARLAR > GÖRÜNTÜ VE SES)
var donma := true
## v5.62: EKRAN HIZI 0 OTOMATİK / 1 60 / 2 90 / 3 120 (bkz. EkranHizi); FPS GÖSTER: kare süresi göstergesi (KareOlcer)
var ekran_hizi := 0
var fps_goster := false
var renk_gorusu := 0           # 12.68: hd2d.gdshader `goz`: 0 normal, 1 kırmızı, 2 yeşil, 3 mavi zayıf
var mermi_cerceve := false     # düşman mermisinin çevresinde siyah beyaz halka
const SARSINTI_ADIM := 25
const SARSINTI_VARSAYILAN := 50
const FLAS_ADLARI := ["NORMAL", "AZALTILMIŞ", "KAPALI"]
const SARSINTI_ADLARI := ["KAPALI", "HAFİF", "ORTA", "GÜÇLÜ", "ÇOK GÜÇLÜ"]
signal degisti
signal girdi_degisti       # v5.53: dokunmatik katman göründü/gizlendi (ipuçları yenilenir)


## Volume step 0..10 to decibels (3 dB per step, 0 = silent).
static func db(n: int) -> float:
	return -80.0 if n <= 0 else (n - 10) * 3.0


static func _adim(db_value: float) -> int:
	return clampi(roundi(10 + db_value / 3.0), 0, 10)


## v5.56: son kullanılan aygıt (klavye / Xbox / PlayStation / Switch) ipucu simgeleri için.
func _input(e: InputEvent) -> void:
	TusIpucu.olay(e)
	Tuslar.olay(e)


func _ready() -> void:
	Input.joy_connection_changed.connect(TusIpucu.kol_degisti)
	var cfg := Kayit.cfg_yukle(PATH)      # v5.53: bozuksa .bak
	if not cfg.get_sections().is_empty():
		_goc(cfg, Kayit.cfg_surum(cfg))
		zorluk = clampi(int(cfg.get_value("oyun", "zorluk", KOLAY)), KOLAY, ZOR)
		acik_bolum = maxi(1, int(cfg.get_value("oyun", "acik_bolum", 1)))
		if cfg.has_section("bolum_rekor"):
			for k in cfg.get_section_keys("bolum_rekor"):
				bolum_rekorlari[int(k)] = int(cfg.get_value("bolum_rekor", k))
		if cfg.has_section("derece"):
			for k in cfg.get_section_keys("derece"):
				dereceler[int(k)] = str(cfg.get_value("derece", k))
		# v5.21-v5.26 kayıtları (mağaza, madalya, parça); eski dosyada yoksa varsayılan
		kredi = maxi(0, int(cfg.get_value("magaza", "kredi", 0)))
		var odemeler = cfg.get_value("magaza", "islemler", [])
		if odemeler is Array:
			kredi_islemleri = odemeler
		tek_vurus = bool(cfg.get_value("ayar", "tek_vurus", false))
		parcalar = Array(cfg.get_value("oyun", "parcalar", []))
		finaller = int(cfg.get_value("oyun","finaller",0)) & 7
		yetenek_alinan = Array(cfg.get_value("magaza", "alinan", []))
		yetenek_takili = Array(cfg.get_value("magaza", "takili", []))
		var kosu = cfg.get_value("kosu", "en", {})
		kosu_en = kosu if kosu is Dictionary else {}
		if cfg.has_section("meydan"):
			for k in cfg.get_section_keys("meydan"):
				madalyalar[k] = cfg.get_value("meydan", k)
		# v5.41: görünüm seçimi ve açılan görünümler
		gorunum_kayit = [str(cfg.get_value("gorunum", "secim1", "komando")), str(cfg.get_value("gorunum", "secim2", "hayalet"))]
		gorunum = gorunum_kayit.duplicate()
		gorunum_acik = Array(cfg.get_value("gorunum", "acik", []))
		renk = str(cfg.get_value("gorunum", "renk", "beyaz"))
		mermi_renk = str(cfg.get_value("gorunum", "mermi", "iz_asil"))
		puan_istendi = int(cfg.get_value("ayar", "puan_istendi", 0))
		koleksiyon_odul = clampi(int(cfg.get_value("gorunum", "koleksiyon", 0)), 0, Magaza.ODUL.size())
		iz_renk = str(cfg.get_value("gorunum", "iz", "atl_asil"))
		silah_renk = str(cfg.get_value("gorunum", "silah", "sl_asil"))
		sezon = Sezon.suz_sezon(cfg.get_value("gorunum", "sezon", {}))
		etkinlik = Sezon.suz_etkinlik(cfg.get_value("gorunum", "etkinlik", {}))
		dron_tecrube = Gorunum.tecrube_suz(cfg.get_value("gorunum", "dron_tecrube", {}))
		dron_govde = str(cfg.get_value("gorunum", "dron_govde", "gv_gozcu"))
		dron_renk = str(cfg.get_value("gorunum", "dron", "dr_asil"))
		if not Kayit.guvenli(cfg):      # elle değiştirilmiş: ilerleme kalır, mağazadan alınanlar sıfırlanır
			kredi = 0
			yetenek_alinan = []
			yetenek_takili = []
			sezon = {}
			etkinlik = {}
			gorunum_acik = gorunum_acik.filter(func(id): return not Gorunum.satilik(id))
		# v5.3: 8. sıraya tekne bölümü girdi; eski kayıtta 8 ve sonrası bir kayar
		if int(cfg.get_value("oyun", "bolum_duzeni", 1)) < 2 and acik_bolum >= 8:
			acik_bolum += 1
			kaydet.call_deferred()
		# 12.51: 2. perdeyi bitirmiş kayıtta 3. perdenin ilk bölümü açılır (notu, sonu ya da başarımı var)
		if acik_bolum == Hikaye.perde_son(2) and (dereceler.has(acik_bolum) or finaller != 0 or "mor" in gorunum_acik):
			acik_bolum += 1
			kaydet.call_deferred()
	var k := ConfigFile.new()
	for path in [OS.get_executable_path().get_base_dir().path_join("kontroller.cfg"), "res://kontroller.cfg"]:
		if k.load(path) == OK:
			ekstra_can_ayar = maxi(0, int(k.get_value("oyun", "ekstra_can", 0)))
			asagi_zipla_atil = str(k.get_value("oyun", "asagi_zipla_atil", "evet")).to_lower() in ["evet", "true", "1", "e"]
			ses_muzik = _adim(float(k.get_value("ses", "muzik", -8)))
			ses_efekt = _adim(float(k.get_value("ses", "efekt", -4)))
			mermi_parlak = str(k.get_value("ekran", "mermiler", "parlak")).to_lower() != "klasik"
			olcek_tam = str(k.get_value("ekran", "olcek", "keskin")).to_lower() == "tam"
			grafik_hd = str(k.get_value("ekran", "grafik", "hd")).to_lower() != "klasik"
			break
	if cfg.has_section("ayar"):
		ses_muzik = clampi(int(cfg.get_value("ayar", "muzik", ses_muzik)), 0, 10)
		telsiz_sesi = bool(cfg.get_value("ayar","telsiz_sesi",false))
		telsiz_swap = bool(cfg.get_value("ayar","telsiz_swap",false))
		ses_efekt = clampi(int(cfg.get_value("ayar", "efekt", ses_efekt)), 0, 10)
		mermi_parlak = bool(cfg.get_value("ayar", "mermi_parlak", mermi_parlak))
		olcek_tam = bool(cfg.get_value("ayar", "olcek_tam", olcek_tam))
		tam_ekran = bool(cfg.get_value("ayar", "tam_ekran", tam_ekran))
		cozunurluk = clampi(int(cfg.get_value("ayar", "cozunurluk", 0)), 0, COZUNURLUK.size() - 1)
		oran_1610 = bool(cfg.get_value("ayar", "oran_1610", false))
		solak = bool(cfg.get_value("ayar", "solak", false))
		var konumlar = cfg.get_value("ayar", "dugme_yerleri", {})
		dugme_yerleri = konumlar if konumlar is Dictionary else {}
		dokunmatik_boyut = clampi(int(cfg.get_value("ayar", "dokunmatik_boyut", dokunmatik_boyut)), 60, 130)
		dokunmatik_alfa = clampi(int(cfg.get_value("ayar", "dokunmatik_alfa", dokunmatik_alfa)), 15, 80)
		seri_kosu = bool(cfg.get_value("ayar", "seri_kosu", true))
		sabit_kol = bool(cfg.get_value("ayar", "kol_sabit", true))      # eski "sabit_kol" kaydı okunmaz: herkes sabit kolla başlar
		dokunma_titresim = clampi(int(cfg.get_value("ayar", "dokunma_titresim", 1)), 0, 2)
		hassasiyet = clampi(int(cfg.get_value("ayar", "hassasiyet", 1)), 0, 2)
		oto_kos = bool(cfg.get_value("ayar","oto_kos",false))
		yardim = clampi(int(cfg.get_value("ayar","yardim",1)),0,2)
		for i in 3:
			yari_cap[i] = clampi(int(cfg.get_value("ayar","cap%d"%i,100)),75,105)
		hedef_ates = bool(cfg.get_value("ayar","hedef_ates",false))
		uyarlanir = bool(cfg.get_value("ayar","uyarlanir",uyarlanir))
		pil = bool(cfg.get_value("ayar","pil",false))
		hedefleme = clampi(int(cfg.get_value("ayar","hedefleme",1)),0,2)
		kaydir_ates = bool(cfg.get_value("ayar", "kaydir_ates", true))
		if cfg.has_section_key("ayar", "kalite"):
			kalite = clampi(int(cfg.get_value("ayar", "kalite", kalite)), 0, 2)
		elif cfg.has_section_key("ayar", "mobil_dusuk"):
			# v5.60 ve öncesi: yalnız mobilde varsayılan "düşük" idi; onu ORTA'ya yükselt
			var eski_dusuk := bool(cfg.get_value("ayar", "mobil_dusuk", false))
			if not OS.has_feature("mobile"):
				kalite = 0 if eski_dusuk else 2
			else:
				kalite = 1 if eski_dusuk else 2
		var k_eski := int(cfg.get_value("ayar", "karakter", karakter))
		if not cfg.has_section_key("ayar", "karakter_v40"):
			k_eski = 0 if k_eski == 0 else 1          # old: 0 classic, 1 red, 2 blue, 3 commando
		karakter = clampi(k_eski, 0, KARAKTER_ADLARI.size() - 1)
		oyuncu_sayisi = clampi(int(cfg.get_value("ayar", "oyuncu_sayisi", 1)), 1, 2)
		egitim = bool(cfg.get_value("ayar", "egitim", true))
		egitim_bitti = bool(cfg.get_value("ayar", "egitim_bitti", false))
		isi_sistemi = bool(cfg.get_value("ayar", "isi_sistemi", true))
		telsiz = bool(cfg.get_value("ayar", "telsiz", true))
		var d := str(cfg.get_value("ayar", "dil", dil))
		dil = d if Dil.ADLAR.has(d) else dil
		# v3.6: everyone meets the new commando once (the choice stays in AYARLAR)
		if not cfg.has_section_key("ayar", "komando_v36"):
			karakter = 1
		mermi_hizi = clampi(int(cfg.get_value("ayar", "mermi_hizi", mermi_hizi)), 0, 2)
		# 12.83: her yerde açık gelir. Anahtar değişti ki eski kayıtta kalmış "kapalı" bir kez açılsın; sonra oyuncunun seçimi kalır.
		otomatik_ates = bool(cfg.get_value("ayar", "seri_atis", true))
		evren_modu = evren_tercihi(cfg)
		grafik_hd = bool(cfg.get_value("ayar", "grafik_hd", grafik_hd))
		sarsinti = clampi(int(cfg.get_value("ayar", "sarsinti", sarsinti)), 0, 100)
		# v5.32: eski kayıtta bool (true = AZALTILMIŞ), yenisinde 0-2
		var fa = cfg.get_value("ayar", "flas_azalt", flas_azalt)
		flas_azalt = (1 if fa else 0) if fa is bool else clampi(int(fa), 0, 2)
		yanip_yumusak = bool(cfg.get_value("ayar", "yanip_yumusak", yanip_yumusak))
		parlak_kisik = bool(cfg.get_value("ayar", "parlak_kisik", parlak_kisik))
		arka_sakin = bool(cfg.get_value("ayar", "arka_sakin", arka_sakin))
		isik_uyarisi_goruldu = bool(cfg.get_value("ayar", "isik_uyarisi_goruldu", isik_uyarisi_goruldu))
		titresim = bool(cfg.get_value("ayar", "titresim", titresim))
		donma = bool(cfg.get_value("ayar", "donma", donma))
		ekran_hizi = clampi(int(cfg.get_value("ayar", "ekran_hizi", ekran_hizi)), 0, 3)
		fps_goster = bool(cfg.get_value("ayar", "fps_goster", fps_goster))
		renk_gorusu = clampi(int(cfg.get_value("ayar", "renk_gorusu", 0)), 0, 3)
		mermi_cerceve = bool(cfg.get_value("ayar", "mermi_cerceve", false))
	Tuslar.yukle(cfg.get_value("ayar", "tuslar", {}), cfg.get_value("ayar", "kol", {}))
	# test options: --zorluk kolay|normal|zor, --karakter 0|1|2 (not saved)
	var a := Kayit.arglar()      # v5.53: release'te hile bayrakları ayıklanır
	if a.has("--klasik-tempo"):
		seri_kosu = false
	var ki := a.find("--karakter")
	if ki >= 0 and ki + 1 < a.size():
		if a[ki + 1].is_valid_int():
			karakter = clampi(int(a[ki + 1]), 0, KARAKTER_ADLARI.size() - 1)
		else:
			# v5.41: --karakter mavi|kamuflaj|mor|oncu07|kizil (1. oyuncunun görünümü; kaydedilmez)
			karakter = 1
			gorunum[0] = a[ki + 1]
			Gorunum.zorla.append(a[ki + 1])      # kilitli olsa da test için gösterilir
	var k2 := a.find("--karakter2")
	if k2 >= 0 and k2 + 1 < a.size():
		gorunum[1] = a[k2 + 1]
		Gorunum.zorla.append(a[k2 + 1])
	# v5.41: --tum-kilitler-acik: bütün görünümler seçilebilir (kaydedilmez)
	if a.has("--tum-kilitler-acik"):
		Gorunum.tum_acik = true
	# --dil tr|en (test, not saved)
	var di := a.find("--dil")
	if di >= 0 and di + 1 < a.size():
		dil = a[di + 1] if Dil.ADLAR.has(a[di + 1]) else dil
	# --epilepsi-guvenli: güvenli mod açık (test, kaydedilmez)
	if a.has("--epilepsi-guvenli"):
		Erisim.mod_ayarla(true)
	# --epilepsi-normal: ışık hassasiyeti ayarları varsayılan (test, kaydedilmez)
	if a.has("--epilepsi-normal"):
		Erisim.mod_ayarla(false)
	# --isi-kapali: no heat (test, not saved)
	if a.has("--isi-kapali"):
		isi_sistemi = false
	# --kalite dusuk|orta|yuksek (test, kaydedilmez)
	var qi := a.find("--kalite")
	if qi >= 0 and qi + 1 < a.size():
		pil = a[qi + 1] == "pil"
		uyarlanir = a[qi + 1] == "oto"
		var qa: String = a[qi + 1].to_lower().replace("ü", "u").replace("ö", "o")
		kalite = {"dusuk": 0, "orta": 1, "yuksek": 2}.get(qa, kalite)
	# --cozunurluk 720p|1080p|2k|4k (test, kaydedilmez)
	var ci := a.find("--cozunurluk")
	if ci >= 0 and ci + 1 < a.size():
		cozunurluk = maxi(0, COZUNURLUK_ADLARI.find(a[ci + 1].to_upper()))
	# --grafik hd|klasik (test, not saved)
	var gi := a.find("--grafik")
	if gi >= 0 and gi + 1 < a.size():
		grafik_hd = a[gi + 1].to_lower() != "klasik"
	var i := a.find("--zorluk")
	if i >= 0 and i + 1 < a.size():
		var z := ADLAR.find(a[i + 1].to_upper())
		if z >= 0:
			zorluk = z

	var ei := a.find("--evren")      # test: görünüm seç
	if OS.has_feature("editor") and ei >= 0 and int(a[ei + 1]) in EVRENLER:
		evren_modu = int(a[ei + 1])

## Sprite key prefix of the chosen look.
func karakter_onek() -> String:
	return KARAKTER_ONEK[karakter]


func d(key: String):
	return oda_deger[key] if oda_deger.has(key) else DEGER[zorluk][key]


## Enemy bullet speed multiplier: the difficulty's and the menu's.
func mermi_carpani() -> float:
	return float(d("mermi_hiz")) * MERMI_CARPAN[mermi_hizi]


## Only the menu's part (rockets and other projectiles with their own speed).
func mermi_ayari() -> float:
	return MERMI_CARPAN[mermi_hizi] / MERMI_CARPAN[1]


## Points needed for each extra life.
func ekstra_can() -> int:
	return ekstra_can_ayar if ekstra_can_ayar > 0 else int(d("ekstra_can"))


func ad() -> String:
	return ADLAR[zorluk]


func kaydet() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("oyun", "zorluk", zorluk if zorluk_kayit < 0 else zorluk_kayit)
	cfg.set_value("oyun", "acik_bolum", acik_bolum)
	cfg.set_value("oyun", "bolum_duzeni", 2)
	for n in dereceler:
		cfg.set_value("derece", str(n), dereceler[n])
	for k in madalyalar:
		cfg.set_value("meydan", k, madalyalar[k])
	cfg.set_value("kosu", "en", kosu_en)
	for n in bolum_rekorlari:
		cfg.set_value("bolum_rekor", str(n), bolum_rekorlari[n])
	cfg.set_value("magaza", "kredi", kredi)
	cfg.set_value("magaza", "islemler", kredi_islemleri)
	cfg.set_value("ayar", "tek_vurus", tek_vurus)
	cfg.set_value("oyun", "parcalar", parcalar)
	cfg.set_value("oyun","finaller",finaller)
	cfg.set_value("magaza", "alinan", yetenek_alinan)
	cfg.set_value("magaza", "takili", yetenek_takili)
	cfg.set_value("ayar", "muzik", ses_muzik)
	cfg.set_value("ayar","telsiz_sesi",telsiz_sesi)
	cfg.set_value("ayar","telsiz_swap",telsiz_swap)
	cfg.set_value("ayar", "efekt", ses_efekt)
	cfg.set_value("ayar", "mermi_parlak", mermi_parlak)
	cfg.set_value("ayar", "olcek_tam", olcek_tam)
	cfg.set_value("ayar", "tam_ekran", tam_ekran)
	cfg.set_value("ayar", "cozunurluk", cozunurluk)
	cfg.set_value("ayar", "oran_1610", oran_1610)
	cfg.set_value("ayar", "solak", solak)
	cfg.set_value("ayar", "dugme_yerleri", dugme_yerleri)
	cfg.set_value("ayar", "dokunmatik_boyut", dokunmatik_boyut)
	cfg.set_value("ayar", "dokunmatik_alfa", dokunmatik_alfa)
	cfg.set_value("ayar", "seri_kosu", seri_kosu)
	cfg.set_value("ayar", "kol_sabit", sabit_kol)
	cfg.set_value("ayar", "hassasiyet", hassasiyet)
	cfg.set_value("ayar", "dokunma_titresim", dokunma_titresim)
	cfg.set_value("ayar","oto_kos",oto_kos)
	cfg.set_value("ayar","yardim",yardim)
	for i in 3:
		cfg.set_value("ayar","cap%d"%i,yari_cap[i])
	cfg.set_value("ayar","hedef_ates",hedef_ates)
	cfg.set_value("ayar","uyarlanir",uyarlanir)
	cfg.set_value("ayar","pil",pil)
	cfg.set_value("ayar","hedefleme",hedefleme)
	cfg.set_value("ayar", "kaydir_ates", kaydir_ates)
	cfg.set_value("ayar", "kalite", kalite)
	cfg.set_value("ayar", "karakter", karakter)
	cfg.set_value("ayar", "oyuncu_sayisi", oyuncu_sayisi)
	cfg.set_value("ayar", "egitim", egitim)
	cfg.set_value("ayar", "egitim_bitti", egitim_bitti)
	cfg.set_value("ayar", "komando_v36", true)
	cfg.set_value("ayar", "karakter_v40", true)
	cfg.set_value("ayar", "isi_sistemi", isi_sistemi)
	cfg.set_value("ayar", "telsiz", telsiz)
	cfg.set_value("ayar", "dil", dil)
	cfg.set_value("ayar", "mermi_hizi", mermi_hizi)
	cfg.set_value("ayar", "seri_atis", otomatik_ates)
	cfg.set_value("ayar", "evren", evren_modu)
	cfg.set_value("ayar", "grafik_hd", grafik_hd)
	cfg.set_value("ayar", "sarsinti", sarsinti)
	cfg.set_value("ayar", "flas_azalt", flas_azalt)
	cfg.set_value("ayar", "yanip_yumusak", yanip_yumusak)
	cfg.set_value("ayar", "parlak_kisik", parlak_kisik)
	cfg.set_value("ayar", "arka_sakin", arka_sakin)
	cfg.set_value("ayar", "isik_uyarisi_goruldu", isik_uyarisi_goruldu)
	cfg.set_value("ayar", "titresim", titresim)
	if Tuslar.degisti_mi():
		cfg.set_value("ayar", "tuslar", Tuslar.klavye)
		cfg.set_value("ayar", "kol", Tuslar.kol)
	cfg.set_value("ayar", "donma", donma)
	cfg.set_value("ayar", "ekran_hizi", ekran_hizi)
	cfg.set_value("ayar", "fps_goster", fps_goster)
	cfg.set_value("ayar", "renk_gorusu", renk_gorusu)
	cfg.set_value("ayar", "mermi_cerceve", mermi_cerceve)
	cfg.set_value("gorunum", "secim1", gorunum_kayit[0])
	cfg.set_value("gorunum", "secim2", gorunum_kayit[1])
	cfg.set_value("gorunum", "acik", gorunum_acik)
	cfg.set_value("gorunum", "renk", renk)
	cfg.set_value("gorunum", "mermi", mermi_renk)
	cfg.set_value("ayar", "puan_istendi", puan_istendi)
	cfg.set_value("gorunum", "koleksiyon", koleksiyon_odul)
	cfg.set_value("gorunum", "iz", iz_renk)
	cfg.set_value("gorunum", "dron", dron_renk)
	cfg.set_value("gorunum", "silah", silah_renk)
	cfg.set_value("gorunum", "dron_tecrube", dron_tecrube)
	cfg.set_value("gorunum", "sezon", sezon)
	cfg.set_value("gorunum", "etkinlik", etkinlik)
	cfg.set_value("gorunum", "dron_govde", dron_govde)
	return Kayit.cfg_kaydet(cfg, PATH)


## v5.53: eski kayit_surumu -> güncel. v1 (sürüm alanı yok) biçimi aynen okunur; yeni biçim
## değişince burada `if s < 3:` adımı eklenir. (v5.3 bolum_duzeni kayması _ready'de.)
func _goc(_cfg: ConfigFile, _s: int) -> void:
	pass


## Uygulama arka plana gidince / kapanırken / odak kaybolunca kaydet (iOS, Android, Windows).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if not Kayit.yazma_kapali():
			kaydet()
			Skor.kapanista_kaydet()


## v5.52: HD-2D resmi (ışık, bloom, yüksek iç çözünürlük) gerçekten açık mı?
func etkin_kalite() -> int:
	if pil:
		return 0
	if uyarlanir and anlik_kalite >= 0:
		return anlik_kalite
	return kalite

func hd_etkin() -> bool:
	return grafik_hd and etkin_kalite() >= 1


## v5.61: ağır parlama (bloom, 25 örnekli) yalnız YÜKSEK'te.
func bloom_etkin() -> bool:
	return hd_etkin() and etkin_kalite() >= 2


## v5.61: iç çözünürlüğün en büyük katı (Ekran.ic üst sınırı).
func ic_azami() -> int:
	return mini(KALITE_IC_AZAMI[clampi(etkin_kalite(), 0, 2)], 6 if OS.has_feature("mobile") else 9)


## A setting was changed in the menu: apply it and save.
func ayar_degisti() -> void:
	Ses.ayarla()
	kaydet()
	degisti.emit()


## v5.4: a level was cleared with this grade; keeps the best one.
func derece_kaydet(n: int, harf: String) -> void:
	var sira := "CBAS"
	if not dereceler.has(n) or sira.find(harf) > sira.find(str(dereceler[n])):
		dereceler[n] = harf
		kaydet()

## v5.33: bölümde toplanan puan o bölümün eski rekorundan yüksekse kaydeder, true döner.
func bolum_rekoru_kaydet(n: int, puan: int) -> bool:
	if puan <= int(bolum_rekorlari.get(n, 0)):
		return false
	bolum_rekorlari[n] = puan
	kaydet()
	return true


## v5.21: meydan okuma bitti; daha iyi madalya ya da aynı madalyada daha kısa
## süre ise kaydeder ve true döner (yeni rekor: Main bunun için kredi verir).
func madalya_kaydet(id: String, harf: String, kare: int) -> bool:
	var sira := "BGA"
	var e: Dictionary = madalyalar.get(id, { })
	var eski := sira.find(str(e.get("m", "")))
	if eski > sira.find(harf) or (eski == sira.find(harf) and int(e.get("sure", 1 << 30)) <= kare):
		return false
	madalyalar[id] = { "m": harf, "sure": kare }
	kaydet()
	return true


func bolum_acildi(n: int) -> void:
	if n > acik_bolum:
		acik_bolum = n
		kaydet()
