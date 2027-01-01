## v5 motoru: bir bölümün oynandığı dünya. Eski bölüm sahnesini (levels/
## bolumN.tscn) açar ama Level betiğini çalıştırmaz: görsel katmanları
## alır, karoların çarpışma kodlarından Godot fizik dünyasını kurar
## (FizikKurucu), işaretlerden düşmanları ve kontrol noktalarını toplar.
##
## Aktörler (oyuncular, düşmanlar, mermiler) kendi _physics_process'lerinde
## yaşar; Dunya yalnızca sırayı tutar: girdiyi okur, kamerayı kaydırır,
## ekrana giren düşmanları doğurur, bölüm sonunu ve duraklatmayı yönetir.
##
## Eski yardımcılar (ArkaPlan, HDIsik, Merdivenler, Hava, Destek) Level'in
## birkaç alanını okur: cam, frame, level_size, tema, tiles, tirmanma, gw,
## gh, col_at(). Dunya bunları da sunar.
##
## v5.19-v5.30'da eklenenler (ayrıntı DEGISIKLIKLER.txt): düşman betiklerini
## önceden yükleme ve kalabalık sınırı (v5.19); ARCADE puan çarpanı (v5.21)
## ve MEYDAN OKUMA görev adımı (_meydan_adim); bölüm dosyalarını değiştirmeden
## oyunun kendi seçtiği yerleşimler: kırılır siperler (v5.24), zihin parçası
## (v5.26), zırhlı araç (v5.28), arka plan topçu kuleleri (v5.29); ikinci
## silah yuvasının bölümler arası taşınması; bölüm sonunda düşman mermilerinin
## sönmesi (v5.20).
class_name Dunya
extends Node2D

signal bitti(sonuc: String)
signal kontrol_noktasi(x: float)

const VIEW := Vector2(426, 240)
const DUSMAN_SINIRI := 24
## Bölümün parçası olan mekanikler: düşman değiller, her zaman gelirler.
const MEKANIK := ["asansor", "yatay_platform", "bant", "pres"]
## v5.4: derecenin "öldürülen / doğan" oranına girmeyenler (mermiler, süsler, engeller)
const SAYILMAZ := ["grenade", "shockwave", "tank_mermisi", "akbaba_fuze", "kaya_tasi", "kutuk", "dal",
	"kulube", "weapon_item", "flying_capsule", "zehir_gazi", "gaz_bacasi", "alev_jeti", "elektrik_zemin",
	"kiris", "soldier_generator", "grenade_generator", "patron_hamle"]

# v5.19: bölüm açılırken betikleri henüz sahnede olmasa da önceden yüklenen
# türler (ilk doğuşta yükleme takılması olmasın; ayrıca bkz. OnYukleyici).
const ON_YUKLE := ["soldier", "drone", "yaratik", "grenade", "shockwave", "tank_mermisi", "akbaba_fuze",
	"kaya_tasi", "weapon_item", "zehir_gazi", "dusen", "flying_capsule"]
# v5.19: bir anda çok düşman çıkmasın. Bu türlerden ekranda en çok
# KALABALIK_SINIRI tane bulunur; hareketli düşmanlar en az KALABALIK_ARA
# karede bir doğar (bkz. kalabalik_izni).
const KALABALIK_TURLER := ["soldier", "yaratik", "uzayli", "orumcek_bot", "drone", "grenade_thrower"]
const KALABALIK_SINIRI := 5
const KALABALIK_ARA := 9

static var aktif: Dunya

# -------------------------------------------------- bölüm özellikleri ----
var bolum_adi := ""
var alt_baslik := ""
var muzik := ""
var boss_muzik := "boss"
var tema := ""
var dusman_seti := ""
var end_x := 0.0
var allow_scroll_down := true
var asit := false
var hava := ""
var kaygan := false
var yercekimi := ""
var start_lives := 3
var camera_autoscroll := PackedVector2Array()
var camera_stops := PackedVector2Array()
var bolum_no := 0
var ustalik := 0
var gecit_sayisi := 0

# Aynı bölümde iki oyuncu da katkı verir. Yeni dünyada sayaç sıfırdan başlar.
func sogutma_basardi(o) -> void:
	if not Ayar.isi_sistemi or tamam:
		return
	ustalik += 1
	if gucler:
		gucler.sogudu(o)
	if ustalik % 3 != 0:
		yazi("SOĞUTMA %d/3" % (ustalik % 3), o.global_position + Vector2(0,-56), Color("8ae0ff"))
		return
	o.koruma = maxf(2.0, o.koruma)
	puan_ekle(300)
	if ustalik == 3 and meydan.is_empty():
		gecit_sayisi = preload("res://oyun/dunya/ust_gecit.gd").kur(self)
	if hud != null:
		hud.not_goster("ÜST GEÇİT AÇILDI  +300" if ustalik == 3 and gecit_sayisi > 0 else "USTALIK KALKANI  +300")


var coken := ""                     # 12.51 başlıkları (perde3.gd)
var kapi := ""
var karanlik := ""
var tekne_tanim := ""               # v5.3: "tekne: 42 120:54 dur:262" (nehir bölümü)
var tekne: Tekne = null             # nehirde binilen tekne
var nehir: Nehir = null             # nehrin suyu (çizim + düşme sınırı)

# --------------------------------------------- eski yardımcılarla uyum ----
var cam := Vector2()
var frame := 0
var level_size := Vector2()
var tiles: TileMapLayer
var tirmanma := {}
var gw := 0
var gh := 0

# ------------------------------------------------------------- durum ----
var fizik := FizikKurucu.new()
var cevre_izleri
var kamera: Kamera
var aktorler: Node2D
var efektler: Node2D
var hud
var oyuncular: Array = []
var paylasim
var girdiler: Array = []            # Girdi, oyuncu sırasıyla
var patron = null
var puan := 0
var bas_puan := 0
var atis := 0
var isabet := 0
var oldurulen := 0
var olum := 0
var duraklatildi := false
var ayarda := false                 # mola menüsünden AYARLAR açık: tuşlar oraya gider
signal ayar_istendi
var tamam := false
var zafer_kadraji := false
var god_mode := false
var dusmansiz := false
var tasinan := {}                   # önceki bölümden: can, silah, puan
var _test_ust := 0.0                # test_x zemini bu yükseklikten aşağı aranır (katlı bölümlerde patronun katı)
var test_x := -1.0                  # --x: kameranın sol kenarı buradan başlar
var egitim := false                 # eğitim görevleri gösterilsin mi (main karar verir)
var ipucu := ""                     # bölüm başlayınca bir kez gösterilen ipucu
var _merdiven_ipucu := false
var _yerler: Array = []             # {tur, attrs, pos, oldu}
var _bayraklar: Array = []          # {x, sprite, gecildi}
var _g_k := 1.0
var _g_x0 := -1.0
var _g_x1 := -1.0
var _baslangic := Vector2(72, 0)
var _bilinmeyen := {}
var denetci = null                  # test botunun denetçisi (Denetci5), çalışıyorsa
var son_kare_usec := 0              # son fizik karesinin süresi (test botu için)
var vurulma := 0                    # oyuncu kaç kez vuruldu
# v5.33: oyuncu başına sayaçlar (geçiş sinematiğinin 2 oyunculu sütunları):
# oyuncu no -> {atis, isabet, oldurulen, vurulma, olum}
var oyuncu_ist := {}
var _son_kalabalik_dogum := -999    # kalabalık türünden son doğumun karesi
var _kalabalik_kare := -1           # ekrandaki sayımın yapıldığı kare (kare başına bir kez sayılır)
var _kalabalik := 0                 # o karedeki ekranda bulunan kalabalık türü sayısı
var dogan := 0                      # v5.4: doğan (öldürülebilir) düşman sayısı (derece için)
var nehre_dusme := 0                # v5.5: başarımlar için
var _patron_vurulma := -1           # patron gelince kaç kez vurulmuştu
var _son_patron_vurulma := -1       # aynısı, yalnız bölüm sonu patronu için
var hit_log: FileAccess = null      # --vurulma-log


# v5.54 ZEMİN: kullanıcının çizdiği zemin ailesi (assets/v554/zemin/<aile>/).
# Bölüm no -> aile: "sanayi" | "organik" | "gemi". Listede olmayan bölüm = eski zemin
# (geri alma: girişi sil). Yalnız doku değişir: aynı atlas yerleşimi, fizik/çarpışma (tiles.tres)
# ve harita aynı kalır. Atlaslar her temanın kendi tiles.png'sinden üretilir
# (araclar/grafik/v554/zemin.py HEDEF); bkz. _zemin_v554_uygula.
const ZEMIN_V554 := {2: "sanayi", 9: "sanayi", 11: "sanayi", 13: "organik", 15: "gemi", 16: "organik", 17: "organik", 19: "gemi", 20: "gemi", 21: "organik"}


# v5.24: KIRILIR SİPER. Bu türlerin (sabit nişancılar) SIPER_UZAK px önüne,
# düz zemine, birbirinden en az SIPER_ARA px arayla bir KirilirSiper konur
# (_siperleri_yerlestir). Adaylar kur() sırasında toplanır.
const SIPER_ONUNE := ["turret", "lazer_taret", "sandbag_sniper", "sniper"]
const SIPER_UZAK := 76.0
const SIPER_ARA := 110.0
var _ayrilan := []
var _siper_adaylari: Array = []

# v5.26: ZİHİN PARÇASI. Bölüm no -> parçanın bölümün genişliğindeki konum
# oranı; oradan sağa doğru ilk uygun açıklıkta (_parca_yerlestir) yerden
# PARCA_YUKSEK px yukarıda süzülür. Alınmış parça yeniden konmaz.
const PARCA_BOLUM := { 2: 0.35, 6: 0.6, 10: 0.45, 14: 0.7, 18: 0.5 }
const PARCA_YUKSEK := 76.0

# v5.28: ZIRHLI ARAÇ. Bölüm no -> aracın konum oranı (_arac_yerlestir, düz bir
# zemin arar). arac_etkin test botu için kapatılır.
const ARAC_BOLUM := { 2: 0.14, 6: 0.1, 9: 0.22, 13: 0.12, 17: 0.08, 18: 0.1, 20: 0.18, 24: 0.1, 27: 0.16 }
static var arac_etkin := true

# v5.29: ARKA PLAN HEDEFİ (ArkaTopcu). Bölüm no -> kulelerin konum oranları.
const ARKA_HEDEF_BOLUM := { 6: [0.3, 0.68], 7: [0.4], 13: [0.45], 17: [0.35, 0.7], 18: [0.3, 0.72], 23: [0.3, 0.7], 25: [0.4] }

# v5.21: ARCADE puan çarpanı. carpan_acik iken puan_ekle puanı çarpanla
# büyütür; düşman öldükçe CARPAN_ADIM artar (en çok CARPAN_SINIR), oyuncu
# vurulunca 1'e döner.
var carpan_acik := false
var carpan := 1.0
const CARPAN_ADIM := 0.1
const CARPAN_SINIR := 5.0

# v5.21: MEYDAN OKUMA. Boş değilse Meydan.LISTE'den seçilmiş görev (Main
# koyar). meydan_neden: görev başarısız olunca ekranda yazan sebep.
var meydan := { }
var meydan_neden := ""
var yan_hat
var mevzi
var gucler: KosuGuc = null          # RASTGELE KOŞU: alınan güçler (öteki modlarda null)
var _maraton_iskele := INF


## v5.54: ZEMIN_V554'te adı geçen bölümde zemin atlasının dokusunu yeni aileyle değiştirir
## (TileSet kopyalanır; paylaşılan kaynak ve diğer bölümler eskisi gibi kalır).
## Atlas assets/v554/zemin/<aile>/tiles_<tema>.png: temanın kendi atlası (aynı hücre yerleşimi,
## yalnız zemin / platform / yokuş hücreleri yeni) + satır 12-15 "banka" (dolgu plakası
## varyantları). Dolgu hücreleri (toprak_a.., metal_blok, z2/z3/k2/k3) 32 px plaka olarak,
## plaka konumunun deterministik hash'iyle banka plakalarından seçilir: aynı harita her
## açılışta aynı görünür. Çarpışma kodu / fizik / harita değişmez (banka karoları col=2).
func _zemin_v554_uygula() -> void:
	if not ZEMIN_V554.has(bolum_no) or tiles == null or tiles.tile_set == null:
		return
	var aile: String = ZEMIN_V554[bolum_no]
	var kok := "res://assets/v554/zemin/%s/" % aile
	var yol := kok + "tiles_%s.png" % tema
	if not ResourceLoader.exists(yol) or not FileAccess.file_exists(kok + "banka.json"):
		return
	var tex := load(yol) as Texture2D
	if tex == null:
		return
	var ts := tiles.tile_set.duplicate(true) as TileSet
	var sid := ts.get_source_id(0)
	var kaynak := ts.get_source(sid) as TileSetAtlasSource
	if kaynak == null or kaynak.texture == null or kaynak.texture.get_size().x != tex.get_size().x:
		return
	kaynak.texture = tex
	var banka = JSON.parse_string(FileAccess.get_file_as_string(kok + "banka.json"))
	if not (banka is Dictionary):
		return
	for sinif in ["z", "k"]:
		for plaka in banka[sinif]:
			for hc in plaka:
				var v := Vector2i(int(hc[0]), int(hc[1]))
				if not kaynak.has_tile(v):
					kaynak.create_tile(v)
					var td := kaynak.get_tile_data(v, 0)
					td.set_custom_data("col", 2)
					td.set_custom_data("ad", "zemin_dolgu")
	var hucreler := tiles.get_used_cells()
	var adlar := {}
	for c in hucreler:
		var td2 := tiles.get_cell_tile_data(c)
		adlar[c] = str(td2.get_custom_data("ad")) if td2 else ""
	tiles.tile_set = ts
	_banka = banka
	_banka_sid = sid
	_banka_doldur(hucreler, adlar)


var _banka := {}      # v554 dolgu plakaları (boş: bölümün zemini eski atlasta)
var _banka_sid := 0


## `hucreler`in dolgu karolarını bankadan seçer; `adlar` o sütunlardaki bütün karoların adı.
func _banka_doldur(hucreler: Array, adlar: Dictionary) -> void:
	for c in hucreler:
		var bilgi := _zemin_sinif(adlar[c])
		if bilgi.is_empty():
			continue
		var satir: int = bilgi[2]
		if satir < 0:
			# derinlik: üstteki dolgu hücrelerinin sayısı (ilk dolgu satırı plakanın üst yarısı)
			var d := 1
			var yy: int = c.y - 1
			while adlar.has(Vector2i(c.x, yy)) and _zemin_dolgu_adi(adlar[Vector2i(c.x, yy)]):
				d += 1
				yy -= 1
			satir = (d - 1) & 1
		var liste: Array = _banka[bilgi[0]]
		var plaka: Array = liste[_zemin_hash(c.x >> 1, c.y - satir, 1 if bilgi[0] == "k" else 0) % liste.size()]
		var kol: int = (c.x & 1) if bilgi[1] == 2 else bilgi[1]
		var hc2: Array = plaka[satir * 2 + kol]
		tiles.set_cell(c, _banka_sid, Vector2i(int(hc2[0]), int(hc2[1])))


static func _zemin_dolgu_adi(ad: String) -> bool:
	return ad.begins_with("toprak_") or ad == "metal_blok"


## Dolgu hücresi adı -> [sınıf "z" (#) / "k" (%), sütun (0 sol kenar, 1 sağ kenar, 2 = x eşliği),
## satır (0 plaka üst yarısı, 1 alt yarısı, -1 = derinlikten hesapla)]; dolgu değilse boş.
static func _zemin_sinif(ad: String) -> Array:
	if ad.length() >= 4 and ad[0] in ["z", "k"] and ad[1] in ["2", "3"] and ad[2] == "_":
		var son := ad.substr(3)
		return [ad[0], 0 if son == "l" else (1 if son == "r" else 2), int(ad[1]) - 2]
	match ad:
		"toprak_a", "toprak_b", "toprak_c":
			return ["z", 2, -1]
		"toprak_sol":
			return ["z", 0, -1]
		"toprak_sag":
			return ["z", 1, -1]
		"metal_blok":
			return ["k", 2, -1]
	return []


static func _zemin_hash(a: int, b: int, tuz: int) -> int:
	var n := (a * 73856093) ^ (b * 19349663) ^ (tuz * 83492791)
	n = ((n >> 13) ^ n) * 1274126177
	return ((n >> 16) ^ n) & 0x7fffffff


## `sahne`: bolumN.tscn'den açılmış ama ağaca eklenmemiş kök.
func kur(sahne: Node, iki_oyuncu: bool, kaynaklar: Array) -> void:
	aktif = self
	name = "Dunya"
	for ozellik in ["bolum_adi", "alt_baslik", "muzik", "boss_muzik", "tema", "dusman_seti", "end_x",
			"allow_scroll_down", "asit", "hava", "kaygan", "yercekimi", "start_lives",
			"camera_autoscroll", "camera_stops", "coken", "kapi", "karanlik"]:
		if ozellik in sahne:
			set(ozellik, sahne.get(ozellik))
	if "tekne" in sahne:
		tekne_tanim = str(sahne.get("tekne"))
	var tir: Array = sahne.get_meta("tirmanma", [])
	for c in tir:
		tirmanma[Vector2i(c.x, c.y)] = c.z
	# görsel katmanlar sahneden bu düğüme taşınır (sıraları korunur)
	var isaretler: Node = null
	for c in sahne.get_children():
		if c.name == "Enemies":
			isaretler = c
			continue
		if c.name == "PlayerStart":
			_baslangic = c.position
			continue
		sahne.remove_child(c)
		_sahipsiz(c)
		add_child(c)
	tiles = get_node("Tiles")
	# Çim ve yokuş kenarlarında komşu atlas hücresinden renk taşmasın.
	# Son ekran ölçeklemesinden önce her yüzeyi aynı örnekleme ile çiz.
	for yuzey in [tiles, get_node_or_null("Arka"), get_node_or_null("Lav")]:
		if yuzey is TileMapLayer:
			yuzey.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			yuzey.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	_zemin_v554_uygula()
	var arka := get_node_or_null("Arka") as CanvasItem
	if arka:
		arka.modulate = Color(0.72, 0.7, 0.78)
	fizik.oku(tiles, get_node_or_null("Lav") as TileMapLayer, tir)
	gw = fizik.gw
	gh = fizik.gh
	level_size = Vector2(gw * 16, gh * 16)
	var gp := yercekimi.split(" ", false)
	if gp.size() >= 1:
		_g_k = float(gp[0])
		if gp.size() >= 2 and gp[1].contains(":"):
			_g_x0 = float(gp[1].get_slice(":", 0)) * 16.0
			_g_x1 = float(gp[1].get_slice(":", 1)) * 16.0
	if isaretler:
		for m in isaretler.get_children():
			if not m is Node2D:
				continue
			var t := str(m.get("enemy_type"))
			if t == "kontrol":
				_bayrak_ekle(m.position)
			else:
				_yerler.append({"tur": t, "attrs": int(m.get("attrs")), "pos": m.position, "oldu": false})
	# İkmal kutusunun havadaki işareti yerine düşeceği zeminde yer ayır.
	var plan := preload("res://oyun/dunya/dusman_yerlesimi.gd").kur(fizik, _yerler)
	_ayrilan = plan.ayrilan
	# Siper adayları: sabit nişancıların yerleri (siperler _ready'de konur).
	_siper_adaylari = []
	for y in _yerler:
		if y.tur in SIPER_ONUNE:
			_siper_adaylari.append(y.pos)
	# v5.19: bölümde geçen ve sık doğan türlerin betikleri baştan yüklenir.
	for y in _yerler:
		DusmanKatalogu.betik(y.tur)
	for tur_ in ON_YUKLE:
		DusmanKatalogu.betik(tur_)
	# v5.53: bölümün patron / düşman dokuları (yalnız kullanılan türlerin klasörleri).
	var cins: Array = DusmanKatalogu.betik("yaratik").AD
	var turler := _yerler.map(func(y): return y.tur if y.tur != "yaratik" else cins[clampi(int(y.attrs) & 15, 0, 9)])
	if bolum_no >= Dusman.BULASIK_BOLUM and bolum_no < Hikaye.perde_bas(3):      # ele geçirilmiş makinelerden çıkacak yaratıklar da baştan yüklenir
		for t in Dusman.BULASIK:
			if t in turler:
				turler.append(cins[Dusman.BULASIK[t][0]])
	OnYukleyici.bolum_icin(turler, Ses.bolum_sarkilari(turler, muzik, boss_muzik))
	var patronlu := _yerler.any(func(y): return y.tur.begins_with("boss_"))
	if end_x <= 0.0 and not patronlu:
		end_x = level_size.x - 96.0
	# Meydan okuma başlangıcı: "patron" / "ara" ise kamera ilk patron (ara patron)
	# bir ekran genişliği kadar önünde başlar; sayıysa o sütunda.
	if not meydan.is_empty() and meydan.bas is String:
		var on_ek: String = "boss_" if meydan.bas == "patron" else "ara_"
		for y in _yerler:
			if y.tur.begins_with(on_ek):
				test_x = maxf(0.0, y.pos.x - VIEW.x - 24.0)
				if meydan.id in ["tur", "idman"]:
					test_x = maxf(0.0,y.pos.x-VIEW.x+50.)
					_test_ust = maxf(0.0, y.pos.y - 120.0)
					# Nehirde tekne iskelede bekler, iki oyuncu da kıyıda doğar.
					for kisim in tekne_tanim.split(" ",false):
						if kisim.begins_with("dur:"):
							_maraton_iskele = float(kisim.get_slice(":",1))*16.
							test_x = maxf(test_x,_maraton_iskele-32.)
					for diger in _yerler:
						if not diger.tur.begins_with(on_ek) and diger.tur not in MEKANIK:
							diger.oldu = true
				break
	elif not meydan.is_empty() and int(meydan.bas) > 0:
		test_x = int(meydan.bas) * 16.0
	elif test_x < 0.0 and (Kayit.arglar().has("--patron-basi") or Kayit.arglar().has("--ara-basi")):
		# v5.61 test (mağaza görüntüsü): --patron-basi / --ara-basi: kamera ilk patronun
		# (ara patronun) bir ekran önünde başlar
		var ek: String = "boss_" if Kayit.arglar().has("--patron-basi") else "ara_"
		for y in _yerler:
			if y.tur.begins_with(ek):
				test_x = maxf(0.0, y.pos.x - VIEW.x - 24.0)
				break
	sahne.free()
	var fiz := Node2D.new()
	fiz.name = "Fizik"
	add_child(fiz)
	fizik.kur(fiz, asit)
	for sira in Perde3.parcala(self, fizik.titrek_siralari()):
		var tp := TitrekPlatform.new()
		tp.kur(self, sira)
		fiz.add_child(tp)
	Perde3.kur(self, fiz)
	aktorler = Node2D.new()
	aktorler.name = "Aktorler"
	add_child(aktorler)
	efektler = Node2D.new()
	efektler.name = "Efektler"
	efektler.z_index = 5
	add_child(efektler)
	kamera = Kamera.new()
	kamera.kur(self)
	add_child(kamera)
	for i in (2 if iki_oyuncu else 1):
		var g := Girdi.new(i + 1, kaynaklar[i] if i < kaynaklar.size() else Callable())
		girdiler.append(g)


func _sahipsiz(n: Node) -> void:
	n.owner = null
	for c in n.get_children():
		_sahipsiz(c)


func _ready() -> void:
	god_mode = god_mode or Kayit.arglar().has("--god")
	dusmansiz = Kayit.arglar().has("--dusmansiz")
	# PlayerStart eski oyuncu kökünde (ayağın 18 px üstü)
	var bas := _baslangic
	if test_x >= 0.0:
		for f in _bayraklar:      # devam: bayrağın kendi katı (26. bölümün kuyusunda üstteki kaya bulunuyordu)
			if absf(f.x - test_x - 72.0) < 1.0:
				_test_ust = maxf(0.0, f.sprite.position.y - 24.0)
		bas = Vector2(test_x + 72.0, fizik.zemin_y(test_x + 72.0, _test_ust) - 18.0 - 2.0)
	if tekne_tanim != "":
		_nehir_kur(bas)
		bas.y = tekne.global_position.y - 18.0 - 2.0
		var sol:float = test_x if is_finite(_maraton_iskele) else tekne.global_position.x-Kamera.TEKNE_SOL
		kamera.baslat(Vector2(sol,bas.y-96.0))
	else:
		kamera.baslat(Vector2(bas.x - 72.0, bas.y - 96.0))
	kamera.make_current()
	puan = int(tasinan.get("score", 0))
	bas_puan = puan
	var ist: Dictionary = tasinan.get("ist", {})      # DEVAM ET: bölümün kontrol noktasına kadarki sayıları
	for a in SAYILAR:
		if ist.has(a):
			set(a, ist[a])
	_onceki_sure = ist.get("sure", 0)
	for i in girdiler.size():
		var o := Oyuncu.new()
		o.no = i + 1
		o.girdi = girdiler[i]
		o.dunya = self
		var ek := "" if i == 0 else "2"
		# YEDEK ASKER (mağaza) ilk bölümde bir can fazla verir.
		o.canlar = int(tasinan.get("lives" + ek, int(Ayar.d("can")) + (1 if Magaza.var_mi("yedek") else 0)))
		o.silah_no = int(tasinan.get("weapon" + ek, Silahlar.NORMAL))
		o.silah_seviye = int(tasinan.get("seviye" + ek, 1))
		# v5.22: yedek silah sonraki bölüme taşınır.
		o.yedek_silah = int(tasinan.get("yedek" + ek, -1))
		o.yedek_seviye = int(tasinan.get("yedek_sev" + ek, 1))
		o.hizli = bool(tasinan.get("rapid" + ek, false))
		aktorler.add_child(o)
		oyuncular.append(o)
	# Oyunun kendi seçtiği yerleşimler (bölüm dosyaları değişmedi).
	_siperleri_yerlestir()
	preload("res://oyun/dunya/cevre64.gd").new().kur(self)
	if DisplayServer.get_name()!="headless":
		cevre_izleri = preload("res://oyun/dunya/izler.gd").new()
		cevre_izleri.kur(self)
	_parca_yerlestir()
	if meydan.has("hat"):
		yan_hat = preload("res://oyun/dunya/yan_hat.gd").new()
		add_child(yan_hat)
		yan_hat.kur(self)
	elif meydan.get("id")=="savun":
		mevzi = preload("res://oyun/dunya/sefer.gd").new()
		add_child(mevzi)
		mevzi.kur(self)
	elif gucler:
		mevzi = KosuOda.new()
		add_child(mevzi)
		mevzi.kur(self)
	_arac_yerlestir()
	_arka_hedef_yerlestir()
	if meydan.is_empty() and bolum_no>=1 and bolum_no<=Hikaye.SON:
		var takip = preload("res://oyun/dunya/takip.gd").new()
		takip.d = self
		takip.name = "Takip"
		aktorler.add_child(takip)
		takip.planla(_yerler)
	# HD-2D ışıklar, parçacıklar, merdivenler, köprü direkleri, hava
	HDIsik.aktif = null
	Parcacik.aktif = null
	if HDIsik.hd():
		var isik := HDIsik.new()
		add_child(isik)
		isik.kur(self)
		add_child(Parcacik.new())
	Perde3.isik(self)
	if not tirmanma.is_empty():
		var md := Merdivenler.new()
		add_child(md)
		move_child(md, tiles.get_index() + 1)
		md.kur(self)
	var ds := Destek.new()
	add_child(ds)
	move_child(ds, tiles.get_index())
	ds.kur(self)
	if tema == "tren":
		var tv := TrenVagon.new()
		add_child(tv)
		move_child(tv, aktorler.get_index())      # HD zeminin de üstünde
		tv.kur(self)
	# hava: birden çok tür ";" ile ("yaprak 0:92; yagmur 92:168")
	for tanim in hava.split(";", false):
		if tanim.strip_edges() != "":
			if tanim.strip_edges().begins_with("tipi") or tanim.strip_edges().begins_with("firtina") or tanim.strip_edges().begins_with("bora"):
				_tipi_kur(tanim.strip_edges())
			var hv := Hava.new()
			add_child(hv)
			hv.kur(self, tanim.strip_edges())
	hud = Gosterge.new()
	hud.dunya = self
	if Ekran.arayuz_vp != null:
		hud.custom_viewport = Ekran.arayuz_vp
	add_child(hud)
	hud.baslik(bolum_adi, alt_baslik)
	if egitim:
		var eg := EgitimGorevleri.new()
		hud.add_child(eg)
		eg.kur(self)
	Ses.studyo.ortam(bolum_no,Ayar.evren_modu)
	Ses.song(muzik)
	Isitma.yap(self)       # v5.62: ilk kullanımda takılma yapan ses / doku / ışık yüklemeleri bölüm başında


func _exit_tree() -> void:
	Skor.oyunu_say(istatistik(), tasinan.get("ist", {}))
	if aktif == self:
		Ses.studyo.ortam(0,16)
	if donma_log:
		donma_log.store_line("#toplam,%d,%d" % [donma_sayisi, donma_toplam])
		donma_log.flush()
	if aktif == self:
		aktif = null


# ---------------------------------------------------------- kare -------

var _t0 := 0
var _pf := -1
var _bot_us := 0

# ---------------------------------------------------------- donma ------
# v5.35: KISA DONMA (hit-stop). Dünya birkaç fizik karesi boyunca durur: aktörler
# ve efektler (process_mode), parçacıklar ve ışıklar; kare sayacı (frame) ve kamera
# da ilerlemez. `Engine.time_scale` KULLANILMAZ (bot hızlandırması ve sektirmenin
# yavaş çekimi onu kullanıyor). Donma süresi birikmez: en büyüğü kalır. Test
# botunda (denetci), time_scale 1 değilken, duraklatmada ve AYARLAR'da KISA DONMA
# kapalıyken hiç uygulanmaz. Donma sırasında basılan tuşlar Girdi'de tamponlanır.
const SIRADAN_ARA := 10        # sıradan ölümler arası en az fizik karesi (art arda ölümler hep dondurmasın)
var donma_kare := 0            # kalan donuk kare
var donuk := false             # şu an donuk mu
var donma_toplam := 0          # bölümde uygulanan donuk kare sayısı (ölçüm / test)
var donma_sayisi := 0          # bölümde başlayan donma sayısı
var donma_log: FileAccess = null   # --donma-log: "fizik_karesi,kare,neden"
var _siradan_son := -1000


## Dünyayı `kare` fizik karesi dondurur. `neden`: günlük için kısa ad. `siradan`: sıradan
## düşman ölümü (art arda gelenler SIRADAN_ARA ile seyreltilir).
func donma(kare: int, neden := "", siradan := false) -> void:
	if kare <= 0 or not Ayar.donma or denetci != null or duraklatildi or tamam:
		return
	if not is_equal_approx(Engine.time_scale, 1.0):
		return
	var pf := Engine.get_physics_frames()
	if siradan:
		# v5.62: telefonda sıradan ölüm donması yok: hızlı ardışık atışlarda (art arda ölümler) görüntü
		# her ~10 karede 2 kare donup kayma takılıyordu; ekran hızı yüksekken daha da belirgin.
		if (Kayit.ag_aktif or OS.has_feature("mobile") or Dokunmatik.kullanilabilir()) and not OS.has_environment("ATES_ESKI_DONMA"):
			return
		if pf - _siradan_son < SIRADAN_ARA or donma_kare > 0:
			return
		_siradan_son = pf
	if kare > donma_kare:
		donma_kare = kare
	donma_sayisi += 1
	if donma_log:
		donma_log.store_line("%d,%d,%s" % [pf, kare, neden])
		donma_log.flush()


## v5.35: tam ekran flaş. Saniyede en çok 2 (WCAG 3 sınırının altı): 0,5 sn içinde
## ikincisi yok sayılır.
var _flas: EkranFlas = null
var _flas_son := -10000


func flas(renk: Color, alfa: float, sure: float) -> void:
	var simdi := Time.get_ticks_msec()
	if simdi - _flas_son < 500:
		return
	_flas_son = simdi
	if _flas == null or not is_instance_valid(_flas):
		_flas = EkranFlas.new()
		add_child(_flas)
	_flas.vur(renk, alfa, sure)


func _donuk_ayarla(acik: bool) -> void:
	donuk = acik
	var mod := Node.PROCESS_MODE_DISABLED if acik else Node.PROCESS_MODE_INHERIT
	aktorler.process_mode = mod
	efektler.process_mode = mod
	if Parcacik.aktif != null and is_instance_valid(Parcacik.aktif):
		Parcacik.aktif.set_physics_process(not acik)
	if HDIsik.aktif != null and is_instance_valid(HDIsik.aktif):
		HDIsik.aktif.set_physics_process(not acik)


func _physics_process(delta: float) -> void:
	# v5.19: fizik ara değerlemesi için bu karenin başındaki kamera konumu
	# saklanır (ArkaPlan ve Kamera önceki-şimdiki arasını çizer).
	if not tamam and not duraklatildi and not Ses.muted:
		Ses.patron_evre = 0
		if is_instance_valid(patron) and patron is PatronTemel:
			var saglik := float(patron.hp) / maxf(1.0,float(patron.max_hp))
			Ses.patron_evre = 3 if saglik <= 0.30 else (2 if saglik <= 0.60 else 1)
		Ses.vurgu(is_instance_valid(patron) or get_tree().get_node_count_in_group("dusman_mermisi")>=4)
	if kamera:
		kamera.cam_onceki = cam
		kamera.onceki = kamera.position
	if tamam:
		return
	# v5.35: kısa donma (hit-stop): dünya bu karede ilerlemez, tuşlar tamponlanır
	if donma_kare > 0 and not duraklatildi:
		if not donuk:
			_donuk_ayarla(true)
		donma_kare -= 1
		donma_toplam += 1
		for g in girdiler:
			g.yakala()
		return
	if donuk:
		_donuk_ayarla(duraklatildi)
	# bir oyun karesinin süresi: bu kareden öncekine kadar geçen zaman, botun
	# düşünme süresi hariç (araya çizim karesi girdiyse ölçülmez)
	var simdi := Time.get_ticks_usec()
	var pf := Engine.get_process_frames()
	if _t0 > 0 and pf == _pf:
		son_kare_usec = simdi - _t0 - _bot_us
	_t0 = simdi
	_pf = pf
	for g in girdiler:
		g.guncelle()
	_bot_us = Time.get_ticks_usec() - simdi
	for i in oyuncular.size():
		var g: Girdi = girdiler[i]
		if FotoModu.aktif or ayarda:
			continue
		if g.yeni_basildi(Girdi.START):
			if oyuncular[i].canli():
				duraklat(not duraklatildi)
			elif not duraklatildi and not oyuncular[i].oyunda():
				_can_odunc(oyuncular[i])
		elif duraklatildi and g.yeni_basildi(Girdi.SELECT):
			mola_bitir("menu")
			return
	if duraklatildi:
		return
	frame += 1
	if paylasim!=null:
		paylasim.adim()
	if Olcum.bellek_dosya != "":
		_bellek_olc()
	if tekne:
		tekne.adim(frame)
	kamera.guncelle(delta)
	_dusmanlari_dogur()
	_bayraklari_isle()
	if frame == 320 and meydan.is_empty() and bolum_no == 1 and hud and Ayar.isi_sistemi and ustalik < 3 and not egitim:
		hud.not_goster("YEŞİLDE ATEŞ ET  •  3 SOĞUTMA İLE ÜST GEÇİT")
	if frame == 170 and ipucu != "" and hud:
		hud.not_goster(ipucu)
	if not _merdiven_ipucu and not tirmanma.is_empty() and frame % 10 == 0:
		var o0 = oyuncular[0]
		for c in tirmanma:
			if absf(c.x * 16 + 8 - o0.global_position.x) < 72 and absf(c.y * 16 - o0.global_position.y) < 80:
				_merdiven_ipucu = true
				if hud:
					hud.not_goster("MERDİVEN: YUKARI İLE TUTUN, ZIPLA İLE BIRAK")
				break
	if hud:
		hud.yenile()
	# Meydan okuma bittiyse (başarı / başarısızlık) bölüm sonu denetimi yapılmaz.
	if not meydan.is_empty() and _meydan_adim():
		return
	for o in oyuncular:
		if o.canli() and end_x > 0.0 and o.global_position.x >= end_x:
			bolum_bitti()
			break


# v5.29: ufuk topçu kuleleri. Konumlar ARKA_HEDEF_BOLUM'daki oranlardır; kule
# zemine oturur, sahnenin ilk çocuğu olur (her şeyin ardında çizilsin).
# Bot koşularında, meydan okumada ve araç kapalıyken konmaz.
func _arka_hedef_yerlestir() -> void:
	if not arac_etkin or not ARKA_HEDEF_BOLUM.has(bolum_no) or not meydan.is_empty():
		return
	for oran in ARKA_HEDEF_BOLUM[bolum_no]:
		var x: float = fizik.gw * 16.0 * float(oran)
		var y: float = fizik.zemin_y(x, 0.0)
		if y == INF:
			continue
		var t := ArkaTopcu.new()
		t.dunya = self
		t.tur = "arka_topcu"
		t.position = Vector2(x, y + 18.0)
		add_child(t)
		move_child(t, 0)


# v5.28: ARAC_BOLUM'daki orandan sağa doğru, beş karo genişliğinde katı ve
# üstünde üç karo boşluk olan ilk zemine zırhlı aracı koyar; bir kırılır siperin
# yakınına (56 px içine) koymaz.
func _arac_yerlestir() -> void:
	if not arac_etkin or not ARAC_BOLUM.has(bolum_no) or not meydan.is_empty():
		return
	var cx := int(fizik.gw * float(ARAC_BOLUM[bolum_no]))
	for dene in 120:
		cx += 1
		for cy in range(6, fizik.gh - 1):
			if not fizik.kati_mi(cx, cy):
				continue
			# İlk katı karo bulundu (zemin): yeterince geniş ve açık mı?
			var uygun := cy - 3 >= 0
			for dx in range(-2, 3):
				if not fizik.kati_mi(cx + dx, cy):
					uygun = false
				for k in range(1, 4):
					if fizik.kod(cx + dx, cy - k) != 0:
						uygun = false

			for c in aktorler.get_children():
				if c is KirilirSiper and absf(c.position.x - (cx * 16.0 + 8.0)) < 56.0:
					uygun = false
			if uygun:
				var a := ZirhliArac.new()
				a.dunya = self
				a.position = Vector2(cx * 16.0 + 8.0, cy * 16.0 + FizikKurucu.YUZEY - 2.0)
				aktorler.add_child(a)
				return
			break


# v5.26: PARCA_BOLUM'daki orandan sağa, üstünde altı karo boşluk olan ve yanları
# da katı bir zemin arar; parçayı PARCA_YUKSEK px yukarıda başlatır. Yerleşince
# bölüm başında "BU BÖLÜMDE BİR ZİHİN PARÇASI SAKLI" ipucu çıkar. Alınmış
# parça ve meydan okumada konmaz.
func _parca_yerlestir() -> void:
	if not PARCA_BOLUM.has(bolum_no) or bolum_no in Ayar.parcalar or not meydan.is_empty():
		return
	var cx := int(fizik.gw * float(PARCA_BOLUM[bolum_no]))
	for dene in 60:
		cx += 1
		for cy in range(8, fizik.gh - 1):
			if not fizik.kati_mi(cx, cy):
				continue
			var bos := true
			for k in range(1, 7):
				for dx in [-1, 0, 1]:
					if fizik.kod(cx + dx, cy - k) != 0:
						bos = false
			if bos and fizik.kati_mi(cx - 1, cy) and fizik.kati_mi(cx + 1, cy) and cy - 6 >= 0:
				var zp := ZihinParcasi.new()
				zp.dunya = self
				zp.position = Vector2(cx * 16.0 + 8.0, cy * 16.0 + FizikKurucu.YUZEY - PARCA_YUKSEK)
				zp.modulate.a = 0.0
				aktorler.add_child(zp)
				ipucu = "BU BÖLÜMDE BİR ZİHİN PARÇASI SAKLI" if ipucu == "" else ipucu
				return
			break


# v5.24: her sabit nişancının SIPER_UZAK px soluna (oyuncunun geldiği yöne),
# nişancı ile aynı yükseklikteki düz zemine bir KirilirSiper koyar. Çok yakın (SIPER_ARA),
# ekran başındaki (x < 120) ve eğimli / basamaklı yerler atlanır.
func _siperleri_yerlestir() -> void:
	var son_x := -1000000000.0
	_siper_adaylari.sort_custom(func(a, b): return a.x < b.x)
	for hp in _siper_adaylari:
		var x: float = floorf((hp.x - SIPER_UZAK) / 16.0) * 16.0 + 8.0
		if x - son_x < SIPER_ARA or x < 120.0:
			continue
		var kendi: float = fizik.zemin_y(hp.x, hp.y - 24.0)
		var y: float = fizik.zemin_y(x, hp.y - 24.0)
		if y == INF or absf(y - kendi) > 1.0:
			continue
		# Siperin durduğu karo katı, üstü iki karo boş ve yanları aynı yükseklikte olmalı.
		var cx := int(x) >> 4
		var cy := int(y) >> 4
		if not fizik.kati_mi(cx, cy) or fizik.kod(cx, cy - 1) != 0 or fizik.kod(cx, cy - 2) != 0:
			continue
		if fizik.zemin_y(x - 16.0, hp.y - 24.0) != y or fizik.zemin_y(x + 16.0, hp.y - 24.0) != y:
			continue
		var dolu := false
		for m in _ayrilan:
			var aralik := 80.0 if m.t in ["grenade_thrower","flying_capsule"] else 48.0
			if absf(m.p.x - x) < aralik and absf(m.p.y - y) < 40:
				dolu = true
				break
		if dolu:
			continue
		var sp := KirilirSiper.new()
		sp.dunya = self
		sp.position = Vector2(x, y)
		aktorler.add_child(sp)
		# v5.37: siper oyuncunun ARKASINDA çizilsin (z 0, aktörlerin en altı);
		# önceden z 1'deydi ve yanından geçen oyuncuyu gövdesinden örtüyordu.
		aktorler.move_child(sp, 0)
		son_x = x


# v5.21: meydan okuma kuralları her karede denetlenir. Kural çiğnendiyse ya da
# süre dolduysa (bronz sınırı) görev başarısız biter; sayı hedefine varıldıysa
# başarıyla. "patron" / "ara" hedefleri patron ölünce bölüm bitişinden gelir.
# true dönerse görev bitmiştir.
func _meydan_adim() -> bool:
	var neden := ""
	if meydan.get("hasarsiz", false) and vurulma > 0:
		neden = "VURULDUN"
	elif meydan.get("atessiz", false) and atis > 0:
		neden = "ATEŞ ETTİN"
	elif meydan.id=="diren" and frame>=2700:
		meydan_bitir(true)
		return true
	elif frame+int(meydan.get("gecen",0)) > int(meydan.sure[2]) * 60:
		neden = "SÜRE DOLDU"
	if neden != "":
		meydan_bitir(false, neden)
		return true
	if mevzi:
		return mevzi.adim()
	if yan_hat and yan_hat.adim():
		return true
	if not meydan.hedef is String:
		for o in oyuncular:
			if o.canli() and o.global_position.x >= int(meydan.hedef) * 16.0:
				meydan_bitir(true)
				return true
	return false


# Başarıda normal bölüm sonu akışı; başarısızlıkta "meydan_fail" sinyali.
func meydan_bitir(basari: bool, neden := "") -> void:
	if tamam:
		return
	meydan_neden = neden
	if basari:
		bolum_bitti()
	else:
		tamam = true
		Ses.song("oyun_bitti", false)
		bitti.emit("meydan_fail")


## Oyuncu vuruldu (test botu raporu).
## 12.64 YARDIM: hikâyede aynı yerde üç kez düşen oyuncu bir fazla kalp ve uzun korumayla doğar (KOLAY ve NORMAL). Dizi Main'indir:
## devam edince de sürer, bölüm değişince boşalır. null: bu oyunda yardım yok.
var olum_yerleri = null
var dusuren := []             # [ad, öğüt]: son ölümün sebebi (DusmanDosyasi)
var _sebepler := []

## Aynı düşmana arka arkaya iki kez düşene doğarken öğüt gösterilir.
func ogut() -> String:
	return dusuren[1] if not dusuren.is_empty() and _sebepler.size() > 1 and _sebepler[-1] == _sebepler[-2] else ""


func takildi() -> bool:
	return olum_yerleri != null and Ayar.zorluk != Ayar.ZOR and not Ayar.tek_vurus and not olum_yerleri.is_empty() \
		and olum_yerleri.filter(func(x): return absf(x - olum_yerleri.back()) < 200.0).size() >= 3


func oyuncu_vuruldu(o, sebep: String, olumcul: bool) -> void:
	vurulma += 1
	if olumcul:
		dusuren = DusmanDosyasi.bilgi(sebep, bolum_no)
		_sebepler.append(sebep.get_slice(":", 0))
		Skor.dustu(sebep, bolum_no)
	if olumcul and olum_yerleri != null:
		olum_yerleri.append(o.global_position.x)
	if is_instance_valid(patron) and patron is PatronTemel and patron.evre == 1:
		patron.isabet_etti()
	carpan = 1.0    # ARCADE: vurulunca çarpan x1'e döner
	GeriBildirim.oyuncu_vuruldu(self, o, olumcul)    # v5.32: sarsıntı + titreşim
	donma(4, "oyuncu_vuruldu")                       # v5.35: 4 karelik donma
	if sebep == "nehir":
		nehre_dusme += 1
	if hit_log:
		hit_log.store_line("%d,%d,%d,%s,%d" % [frame, int(o.global_position.x), int(o.global_position.y), sebep, int(olumcul)])
		hit_log.flush()
	if denetci:
		denetci.oyuncu_vuruldu(self, o, sebep, olumcul)


## Test botu (takıldığında) ve --konum: oyuncuyu bir noktaya taşır.
func isinla(nokta: Vector2, o = null) -> void:
	if o == null:
		o = oyuncular[0]
	o.global_position = nokta
	o.velocity = Vector2.ZERO
	o.reset_physics_interpolation()    # ışınlanmada eski konumdan süzülmesin (v5.19)
	if not o.canli():
		return
	o._konum_tazele()
	o.dm.gec("oyun")
	kamera.baslat(Vector2(nokta.x - Kamera.TAKIP_X, nokta.y - 18.0 - Kamera.UST))


## Mola menüsünün düğmesi: devam, yeniden, ayar, foto, menu
func mola_sec(id: String) -> void:
	if id == "foto":
		FotoModu.ac(get_viewport().get_parent(), self)
	elif id == "ayar":
		ayar_istendi.emit()
	else:
		mola_bitir("" if id == "devam" else id)


func mola_bitir(sonuc := "") -> void:
	if tamam or not duraklatildi:
		return
	duraklat(false)
	if sonuc != "":      # menu ya da yeniden
		tamam = true
		bitti.emit(sonuc)


func duraklat(acik: bool) -> void:
	duraklatildi = acik
	if acik:
		GeriBildirim.durdur()
	aktorler.process_mode = Node.PROCESS_MODE_DISABLED if acik else Node.PROCESS_MODE_INHERIT
	efektler.process_mode = aktorler.process_mode
	Ses.play("pause")
	Ses.pause_song(acik)
	if hud:
		hud.duraklama(acik)


func bolum_bitti() -> void:
	if tamam:
		return
	print("V5 BOLUM BITTI %d kare=%d" % [bolum_no, frame])
	tamam = true
	zafer_kadraji = true
	GeriBildirim.durdur()
	# v5.20: bölüm sonunda eskiden her şey donuyordu. Şimdi düşmanlar durur,
	# düşman mermileri kıvılcımla söner; oyuncu ve oyuncunun mermileri
	# çalışmaya devam eder (oyuncu yere iner, silahını kaldırır).
	for c in aktorler.get_children():
		if c is Oyuncu or c is Mermi:
			continue
		if c is DusmanMermisi:
			Parcacik.kivilcim(c.global_position, Vector2.UP, 3)
			c.queue_free()
			continue
		c.process_mode = Node.PROCESS_MODE_DISABLED
	# Basılı kalmış tuşlar sıfırlanır (yalnız YUKARI basılı sayılır: silah kalkık).
	for g in girdiler:
		g.simdi = Girdi.YUKARI
		g.onceki = Girdi.YUKARI
	Ses.song("bolum_sonu", false)
	for y in get_tree().get_nodes_in_group("ucan_yazi"):
		if y.get_parent() == efektler:
			y.hide()
			y.queue_free()
	if hud and meydan.is_empty():
		hud.bolum_tamam()
	bitti.emit("clear")


## Sonraki bölüme taşınanlar (eski Level.state_for_next ile aynı anahtarlar).
func sonraki_icin() -> Dictionary:
	var o = oyuncular[0]
	var out := {"lives": o.canlar + (1 if o.canli() else 0), "weapon": o.silah_no, "rapid": o.hizli, "score": puan,
		"seviye": o.silah_seviye, "yedek": o.yedek_silah, "yedek_sev": o.yedek_seviye }    # v5.22: yedek silah da taşınır
	if oyuncular.size() > 1:
		var o2 = oyuncular[1]
		out["yedek2"] = o2.yedek_silah
		out["yedek_sev2"] = o2.yedek_seviye
		out["lives2"] = maxi(1, o2.canlar + (1 if o2.canli() else 0))
		out["weapon2"] = o2.silah_no
		out["seviye2"] = o2.silah_seviye
		out["rapid2"] = o2.hizli
		if out["lives"] <= 0:
			out["lives"] = 1
	return out


const SAYILAR := ["bas_puan", "olum", "oldurulen", "atis", "isabet", "vurulma", "dogan", "nehre_dusme", "oyuncu_ist"]
var _onceki_sure := 0

## DEVAM ET için: taşınanlar ve bölümün buraya kadarki sayıları.
func burasi_icin() -> Dictionary:
	var out := sonraki_icin()
	out.ist = {"sure": _onceki_sure + frame}
	for a in SAYILAR:
		out.ist[a] = get(a).duplicate(true) if get(a) is Dictionary else get(a)
	return out


## v5.5: patronla dövüşüldü ve o sırada hiç vurulmadı mı?
func patron_hasarsiz() -> bool:
	return _patron_vurulma >= 0 and vurulma == _patron_vurulma


## 12.51: yalnız bölüm sonu patronunda (iki aşamalıysa ikisinde de).
func son_patron_hasarsiz() -> bool:
	return _son_patron_vurulma >= 0 and vurulma == _son_patron_vurulma


## v5.33: oyuncu `no`'nun sayacını artırır (atis, isabet, oldurulen, vurulma, olum).
func oyuncu_say(no: int, anahtar: String) -> void:
	if not oyuncu_ist.has(no):
		oyuncu_ist[no] = {"atis": 0, "isabet": 0, "oldurulen": 0, "vurulma": 0, "olum": 0}
	oyuncu_ist[no][anahtar] = int(oyuncu_ist[no][anahtar]) + 1
	if anahtar == "oldurulen":
		dron_tecrubesi(no, 1)


func dron_tecrubesi(no: int, n: int) -> void:
	for o in oyuncular:
		if o.no == no and is_instance_valid(o.dron):
			o.dron.tecrube(n)


## Bölüm sonu ekranının sayıları.
func istatistik() -> Dictionary:
	return {"oyuncular": oyuncu_ist.duplicate(true), "puan": puan - bas_puan, "sure": _onceki_sure + frame, "olum": olum, "oldurulen": oldurulen,
		"atis": atis, "isabet": isabet, "vurulma": vurulma, "dogan": dogan,
		# hedef süre: bölümün genişliğine göre (kare)
		"hedef": int((level_size.x / 16.0 * 0.5 + 60.0) * 60.0)}


func oyuncu_bitti(_o) -> void:
	for o in oyuncular:
		if o.canlar > 0 or o.canli():
			return
	tamam = true
	Ses.song("oyun_bitti", false)
	bitti.emit("game_over")


## İkili oyun: canı biten oyuncu START ile ortağından bir can alır (ortağa
## en az bir can kalır).
func _can_odunc(o) -> void:
	for d in oyuncular:
		if d != o and d.canlar >= 1:
			d.canlar -= 1
			o.canlar = 1
			o.dm.gec("dogus")
			ses("extra_life")
			return


# ------------------------------------------------------- düşmanlar ----

# Hareket sırasında da iniş alanları ve kara birimleri hesaba katılır.
# Grup dizisini her askerde yeniden oluşturma.
var _sira_kare := -1
var _sira := []

func _sirayi_guncelle() -> void:
	if frame != _sira_kare:
		_sira_kare = frame
		_sira.clear()
		for e in get_tree().get_nodes_in_group("dusman"):
			if e is Dusman and e.dunya == self and (e.tur == "flying_capsule" or preload("res://oyun/dunya/dusman_yerlesimi.gd").kara(e.tur,e.attrs)):
				_sira.append(e)


# Süzülen spor ikmal kutusunun çevresinden dolaşır.
func spor_rotasi(p: Vector2, hedef: Vector2) -> Vector2:
	_sirayi_guncelle()
	for e in _sira:
		if not is_instance_valid(e) or e.tur != "flying_capsule" or e.olu:
			continue
		var merkez: Vector2 = e.global_position - Vector2(0,10)
		var fark := p - merkez
		if absf(fark.x) >= 52 or absf(fark.y) >= 42:
			continue
		var yon := signf(hedef.x-p.x)
		if fark.x*yon < 22 and absf(fark.y) < 40:
			var yan := -1.0 if fark.y < 0.0 else 1.0
			return merkez + Vector2(yon * 18,yan * 65)
	return hedef


# Birbirine yakın askerler sırayla ateş eder. Aynı askerin seri atışını bölme.
var _salvo: Array = []
var _bomba_an := -120
var _kayip_an := -600
var _kayip_say := 0

# Müttefik ateşinin önünden geçen birliği tara. Atışı beklet, mermiyi dostun
# gövdesinin içinden geçirme. Geçiş bitince atış sırası yeniden istenir.
func cephe_kapali(kim, hedef: Vector2) -> bool:
	_sirayi_guncelle()
	var bas: Vector2 = kim.global_position-Vector2(0,10)
	for e in _sira:
		if not is_instance_valid(e) or e == kim or e.olu or e.tur not in Dusman.ASKER_TUR:
			continue
		var orta: Vector2 = e.global_position-Vector2(0,5)
		var kes := Geometry2D.get_closest_point_to_segment(orta,bas,hedef)
		if kes.distance_squared_to(orta)<144 and bas.distance_squared_to(kes)>100 and kes.distance_squared_to(hedef)>144:
			return true
	return false

func ates_sirasi(kim, bomba := false) -> bool:
	if not bomba and kim is Dusman:
		var rakip = kim.en_yakin_oyuncu()
		if rakip and rakip.dm.ad == "merdiven" and Ayar.zorluk != Ayar.ZOR:
			return false      # tırmanan oyuncu kendini savunamaz
		if rakip and cephe_kapali(kim,kim.hedef_noktasi(rakip)):
			return false
	if _kayip_say != olum:
		_kayip_say = olum
		_kayip_an = frame
	var nefes := frame-_kayip_an < 240 or (atis >= 25 and isabet*5 < atis)
	if bomba and frame - _bomba_an < (65 if nefes else 41):
		return false
	for i in range(_salvo.size()-1,-1,-1):
		var s: Dictionary = _salvo[i]
		var fark: int = frame-s.an
		if fark >= 36:
			_salvo.remove_at(i)
			continue
		if s.kim == kim.get_instance_id() or kim.global_position.distance_squared_to(s.yer) > 160*160:
			continue
		var ara := (21 if bomba or s.bomba else 10) + (7 if nefes else 0) + bolum_no%4*2
		if fark < ara:
			return false
	_salvo.append({"kim":kim.get_instance_id(),"an":frame,"yer":kim.global_position,"bomba":bomba})
	if bomba:
		_bomba_an = frame
	return true


func yol_dolu(kim, yon: float, uzaklik: float) -> bool:
	_sirayi_guncelle()
	var p: Vector2 = kim.global_position
	for e in _sira:
		if not is_instance_valid(e) or e == kim or e.olu or e.is_queued_for_deletion():
			continue
		var dx: float = (e.global_position.x - p.x) * yon
		if dx <= 0 or dx > uzaklik or (e.tur == "yaratik" and e.cins == 8):      # yumurtadan çıkan yengeç kabuğa takılmaz
			continue
		var y: float = e._y0 - 15.0 if e.tur == "flying_capsule" else e.global_position.y
		if absf(p.y-y) < 28.0:
			return true
	return false


func _dusmanlari_dogur() -> void:
	for s in _yerler:
		if s.oldu:
			continue
		var tur: String = s.tur
		if dusmansiz and not tur in MEKANIK:
			continue
		var p: Vector2 = s.pos
		var on := -48.0 if tur.begins_with("boss_") or tur.begins_with("ara_") else 8.0
		var dikey := 16.0
		if tur in MEKANIK:
			on = 64.0
			dikey = 240.0
		if p.x > cam.x + VIEW.x + on or p.y < cam.y - dikey or p.y > cam.y + VIEW.y + dikey:
			continue
		if patron != null and not (tur.begins_with("boss_") or tur.begins_with("ara_") \
				or tur == "flying_capsule" or tur in MEKANIK):
			continue
		# v5.19: kalabalık sınırı doluysa bu düşman şimdi doğmaz. Yeri ekranın
		# sağ kenarına henüz gelmemişse sonraki karede yeniden denenir; ekranın
		# içine girmişse ve hâlâ izin yoksa tümüyle atlanır (geriden gelmesin).
		if tur in KALABALIK_TURLER and not kalabalik_izni():
			if p.x < cam.x + VIEW.x - 8.0:
				s.oldu = true
			continue
		s.oldu = true
		if p.x < cam.x - 16:
			continue
		if dogur(tur, p, s.attrs) and tur in KALABALIK_TURLER:
			kalabalik_dogdu()


# Yeni bir kalabalık türü düşmanın doğmasına izin var mı? Son doğumdan beri en
# az KALABALIK_ARA kare geçmiş ve ekranda (kenarlardan biraz taşkın) en çok
# KALABALIK_SINIRI - 1 tane olmalı. Sayım kare başına bir kez yapılır.
func kalabalik_izni() -> bool:
	if frame - _son_kalabalik_dogum < KALABALIK_ARA:
		return false
	if _kalabalik_kare != frame:
		_kalabalik_kare = frame
		_kalabalik = 0
		for d in get_tree().get_nodes_in_group("dusman"):
			if not d.tur in KALABALIK_TURLER or d.olu:
				continue
			var e: Vector2 = d.global_position - cam
			if e.x > -16.0 and e.x < VIEW.x + 16.0 and e.y > -32.0 and e.y < VIEW.y + 32.0:
				_kalabalik += 1
	return _kalabalik < KALABALIK_SINIRI


# Doğuma izin verildiğinde çağrılır: aralığı başlatır, aynı kare içinde de saysın.
func kalabalik_dogdu() -> void:
	_son_kalabalik_dogum = frame
	_kalabalik += 1


## Bir düşman yaratır (DusmanKatalogu'nda yoksa sessizce atlar).
func mermileri_sil() -> void:      # patron ölünce havadaki düşman mermileri
	for m in get_tree().get_nodes_in_group("dusman_mermisi"):
		m.queue_free()


func dogur(tur: String, p: Vector2, attrs := 0) -> Node:
	var betik = DusmanKatalogu.betik(tur)
	if betik == null:
		if not _bilinmeyen.has(tur):
			_bilinmeyen[tur] = true
			print("v5: henüz yazılmadı: ", tur)
		return null
	if get_tree().get_nodes_in_group("dusman").size() >= DUSMAN_SINIRI and not tur.begins_with("boss_"):
		return null
	var t := Olcum.basla()
	var e: Node2D = betik.new()
	Olcum.bitir("dogur new " + tur, t, 0.5)
	if not tur in MEKANIK and not tur in SAYILMAZ and not tur.begins_with("boss_") and not tur.begins_with("ara_"):
		dogan += 1
	e.dunya = self
	e.tur = tur
	e.attrs = attrs
	e.position = p
	# fizik sorguları sırasında (bir isabetin içinden) de çağrılabilir
	aktorler.add_child.call_deferred(e)
	return e


func dusman_mermisi(p: Vector2, hiz: Vector2, kaynak: String, gumus := false) -> DusmanMermisi:
	if get_tree().get_nodes_in_group("dusman_mermisi").size() >= 40:
		return null
	var m := DusmanMermisi.new()
	m.position = p
	m.kur(self, hiz * Ayar.mermi_carpani(), kaynak)
	m.gumus = gumus
	m.oz = Oz.YOK if gumus else m.gor[2]
	m.set_meta("oz", m.oz)
	m.add_to_group("dusman_mermisi")
	aktorler.add_child.call_deferred(m)
	return m


## v5.56: kurbağa asit tükürüğü (dusman_mermisi ile aynı sınır / zorluk çarpanı; yükleme için hiz çarpanı atılırken uygulanır).
func asit_mermisi(p: Vector2, kaynak: String) -> AsitTukuruk:
	if get_tree().get_nodes_in_group("dusman_mermisi").size() >= 40:
		return null
	var m := AsitTukuruk.new()
	m.position = p
	m.kur(self, Vector2.ZERO, kaynak)
	m.yukle_basla()
	m.add_to_group("dusman_mermisi")
	aktorler.add_child.call_deferred(m)
	return m


## Oyuncuya nişanlı hız: açı 15 derecelik adımlara oturur (eski oyunun
## hissi), hız sınıfı 0..4 (yaklaşık 30..90 px/s).
static func nisanli_hiz(from: Vector2, hedef: Vector2, sinif: int) -> Vector2:
	const KAT := [0.5, 0.75, 1.0, 1.25, 1.5]
	var d := hedef - from
	var aci := snappedf(rad_to_deg(atan2(absf(d.y), absf(d.x))), 15.0)
	var v := Vector2(cos(deg_to_rad(aci)), sin(deg_to_rad(aci))) * float(KAT[clampi(sinif, 0, 4)]) * 60.0
	return Vector2(v.x * signf(d.x if d.x != 0 else 1.0), v.y * signf(d.y if d.y != 0 else 1.0))


## `gorunen`: görünmez oyuncular (Hayalet) sayılmaz.
func en_yakin_oyuncu(p: Vector2, gorunen := false):
	var en = null
	var mesafe := INF
	for o in oyuncular:
		if not o.canli() or gorunen and o.gorunmez > 0.0:
			continue
		var d: float = o.global_position.distance_squared_to(p)
		if d < mesafe:
			mesafe = d
			en = o
	return en


## Kameranın izlediği oyuncu: en öndeki canlı (yoksa herhangi biri).
func ondeki_oyuncu():
	var en = null
	for o in oyuncular:
		if not o.canli():
			continue
		if en == null or o.global_position.x > en.global_position.x:
			en = o
	if en == null:
		for o in oyuncular:
			if o.oyunda():
				return o
		return oyuncular[0] if not oyuncular.is_empty() else null
	return en


## Güdümlü mermiler için: önde, menzil içindeki en yakın vurulabilir hedef.
func en_yakin_hedef(p: Vector2, yon: Vector2, menzil: float) -> Node2D:
	var en: Node2D = null
	var mesafe := menzil
	for e in get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir():
			continue
		var d: Vector2 = e.global_position - p
		if d.length() < mesafe and d.dot(yon) > -0.2 * d.length() * yon.length():
			mesafe = d.length()
			en = e
	return en


## Roket patlaması: yarıçap içindeki hasar kutuları.
func alan_icindeki_hedefler(p: Vector2, r: float) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("hedef"):
		if e.vurulabilir() and e.global_position.distance_to(p) <= r + 12.0:
			out.append(e)
	return out


# ----------------------------------------------------------- patronlar --

## Bir patron geldi: tek başına dövüşür (ekrandaki sıradan düşmanlar
## patlar), ekran olduğu yerde durur, patron müziği çalar.
func patron_geldi(b) -> void:
	patron = b
	Olcum.bellek(bolum_no, "patron", frame)
	if _patron_vurulma < 0:
		_patron_vurulma = vurulma
	if _son_patron_vurulma < 0 and b.tur.begins_with("boss_"):
		_son_patron_vurulma = vurulma
	for e in get_tree().get_nodes_in_group("dusman"):
		if e != b and not e.patron and not e.olu and not e.can.zirhli and not e.has_method("al"):
			e.patla()
	kamera.sinir_x = cam.x
	# v5.33: patronun kendi teması (giriş vuruşu + tema; öfkede yoğun sürüm), ara
	# patronun kendi kısa teması (bitince bölüm şarkısı kaldığı yerden döner)
	if b.tur.begins_with("ara_"):
		Ses.ara_baslat(b.tur)
	else:
		Ses.song(boss_muzik)
	ses("warning")
	if hud:
		hud.uyari(b)


# v5.53: --bellek-rapor ölçüm noktaları: başlangıç (90. kare), orta (bölümün yarısı), patron.
func _bellek_olc() -> void:
	if frame == 90:
		Olcum.bellek(bolum_no, "baslangic", frame)
	elif frame % 30 == 0 and cam.x + VIEW.x * 0.5 >= level_size.x * 0.5:
		Olcum.bellek(bolum_no, "orta", frame)
	elif patron != null and frame % 30 == 0:
		Olcum.bellek(bolum_no, "patron_30", frame)


## Ekranı patron dövüşüne kilitler: kameranın sol kenarı `istenen`de (ya da
## zaten olduğu yerde) durur. O sol kenarı verir.
func arena_kilitle(istenen: float) -> float:
	kamera.sinir_x = clampf(maxf(istenen, cam.x), 0.0, maxf(level_size.x - VIEW.x, 0.0))
	return kamera.sinir_x


## Ara patron yenildi: ekran yeniden kayar, bölümün şarkısı döner.
func ara_patron_bitti(b) -> void:
	print("V5 ARA PATRON YENILDI %s kare=%d" % [b.tur, frame])
	if patron == b:
		patron = null
	# Meydan okuma hedefi "ara" ise ara patronun ölümü görevi bitirir.
	if meydan.get("hedef", 0) is String and meydan.hedef == "ara":
		meydan_bitir(true)
		return
	kamera.sinir_x = INF
	if b.tur.begins_with("ara_"):
		Ses.ara_bitir(muzik)
	else:
		Ses.song(muzik)
	if hud:
		hud.not_goster("YOL AÇIK!")


# --------------------------------------------------------- efektler ----

## v5.54: `arac` true ise büyük patlama yeni kare dizisi (fx_bpat: araç / taret / robot ölümü); patronlar
## kullanıcının 16 karelik patlama_b'sini (v5.39) kullanır.
func patlama(p: Vector2, buyuk := false, arac := false) -> void:
	if cevre_izleri!=null:
		cevre_izleri.patla(p,buyuk)
	if buyuk:
		for yol in get_tree().get_nodes_in_group("ust_gecit"):
			yol.darbe(p)
	var e := Patlama.new()
	e.position = p
	e.buyuk = buyuk
	e.arac = arac
	efektler.add_child(e)
	# v5.32: büyük patlama ekranı sarsar, yakındaki oyuncunun padı titrer
	GeriBildirim.patlama(self, p, buyuk)


func kivilcim(p: Vector2, renk := Color(1.0, 0.55, 0.3)) -> void:
	Parcacik.kivilcim(p, Vector2.ZERO, 3, renk)
	_kivilcim_kare(p)


## v5.42: kullanıcının isabet kıvılcımı sprite'ı (isabet_k_0..5, kare başı 1 fizik karesi):
## her isabette değil; en az 3 kare arayla ve en çok EfektKare.EN_COK tane (makineli ateşte
## seyreltilir, Parçacık tavanı 600'e ek yük binmez); EKRAN FLAŞLARI kademesine uyar.
## Sprite yoksa eski tek karelik çarpma efekti.
func _kivilcim_kare(p: Vector2, mavi := false) -> void:
	# v5.54: kullanıcının yeni kıvılcımları: mavi enerji (kalkan sekmesi), turuncu (metal), toplamalı
	if mavi and Sprites.has("fx_mavi_0"):
		EfektKare.oynat(efektler, p, "fx_mavi", 6, 2, 3, true, Color.WHITE, 1.0, true, Parcacik.rng.randi() & 1 == 0)
		return
	if Sprites.has("fx_turuncu_0"):
		EfektKare.oynat(efektler, p, "fx_turuncu", 6, 2, 3, true, Color.WHITE, 1.0, true, Parcacik.rng.randi() & 1 == 0)
		return
	if Sprites.has("isabet_k_0"):
		EfektKare.oynat(efektler, p, "isabet_k", 6, 1, 3, true)
		return
	var e := Patlama.new()
	e.position = p
	e.kucuk = true
	efektler.add_child(e)


## v5.32: yüzeye göre yönlü isabet kıvılcımı (mermi.gd). `yon`: mermi yönünün
## tersi; `yuzey`: Isabet.METAL / ORGANIK / KALKAN. Küçük çarpma karesi
## (Patlama.kucuk) organikte yalnız klasik grafikte (parçacık yok) çizilir.
func isabet_efekti(p: Vector2, yon: Vector2, yuzey: int, n := 8, olcek := 1.0) -> void:
	Parcacik.vurus(p, yon, yuzey, n, olcek)
	if (yuzey != Isabet.ORGANIK or Parcacik.aktif == null) and olcek <= 1.6:
		_kivilcim_kare(p, yuzey == Isabet.KALKAN)


func yazi(metin: String, p: Vector2, renk := Color.WHITE) -> void:
	if tamam:
		return
	var aktif: Array[UcanYazi] = []
	var y: UcanYazi
	var isi := metin == "AŞIRI ISINDI!" or metin.begins_with("SOĞUTMA ")
	for eski in get_tree().get_nodes_in_group("ucan_yazi"):
		if eski.get_parent() != efektler or eski.is_queued_for_deletion():
			continue
		var yakin := absf(eski.position.x - p.x) < 80.0
		if yakin and (eski.metin == metin or (isi and (eski.metin == "AŞIRI ISINDI!" or eski.metin.begins_with("SOĞUTMA ")))):
			y = eski
		else:
			aktif.append(eski)
	if y:
		y.tazele(metin, renk)
	else:
		if aktif.size() >= 2:
			var sil: UcanYazi = aktif.pop_front()
			sil.hide()
			sil.queue_free()
		y = UcanYazi.new()
		y.kur(metin, renk)
		y.add_to_group("ucan_yazi")
		efektler.add_child(y)
	p.x = clampf(p.x, cam.x + y.yarim, cam.x + VIEW.x - y.yarim)
	p.y = maxf(cam.y + 56.0, p.y - 8.0)
	for eski in aktif:
		if absf(eski.position.y - p.y) < 13.0 and absf(eski.position.x - p.x) < y.yarim + eski.yarim:
			p.y = eski.position.y + (13.0 if eski.position.y < cam.y + 69.0 else -13.0)
	y.position = p


## Test botu: girilmemesi gereken sürpriz alanları (tuzak, yanlış yol).
## Hayalet bunu çok sık sorar; karede bir kez hesaplanır.
var _tuzak_kare := -1
var _tuzaklar: Array[Rect2] = []

func tuzak_kutulari() -> Array[Rect2]:
	if _tuzak_kare != frame:
		_tuzak_kare = frame
		_tuzaklar.clear()
		for a in get_tree().get_nodes_in_group("surpriz_alan"):
			var r: Rect2 = a.kacinilacak()
			if r.has_area():
				_tuzaklar.append(r.grow_individual(6.0, 0.0, 6.0, 0.0))
	return _tuzaklar


func ses(ad: String) -> void:
	Ses.play(ad)

func yonlu_ses(ad: String, x: float) -> void:
	var yon := (x - cam.x) / float(VIEW.x)
	Ses.play(ad,0.0,-1 if yon < 0.33 else (1 if yon > 0.67 else 0))


func salla(sure := 0.3) -> void:
	kamera.salla(sure)


func puan_ekle(n: int) -> void:
	# ARCADE: puan çarpanla büyür (v5.21).
	if carpan_acik:
		n = roundi(n * carpan)
	var once := puan
	puan += n
	if carpan_acik and carpan >= Dunya.CARPAN_SINIR:
		Skor.olay("carpan5")
	if gucler:
		return                          # koşuda tek can var, puan can vermez
	var adim := Ayar.ekstra_can()
	for i in puan / adim - once / adim:
		ses("extra_life")
		if hud:
			hud.canlar_parlasin()
		for o in oyuncular:
			if o.oyunda():
				o.canlar += 1
				o.can.kur(o.can.en_cok)
				yazi("+1 CAN", o.global_position + Vector2(0, -48), Color("7dff8a"))


# --------------------------------------------------------- sorgular ----

func ekranda(p: Vector2, pay := 0.0) -> bool:
	return Rect2(cam - Vector2(pay, pay), VIEW + Vector2(pay, pay) * 2.0).has_point(p)


func col_at(x: float, y: float) -> int:
	return fizik.kod_px(Vector2(x, y))


func yercekimi_k(x: float) -> float:
	if _g_x0 < 0:
		return _g_k
	return _g_k if x >= _g_x0 and x < _g_x1 else 1.0


# ------------------------------------------------- v5.3: nehir, tekne ----
# "tekne: 42 120:54 dur:262 selale:290 guverte:12": nehir bölümü. Tekne
# oyuncunun başlangıç yerinin altında kurulur; güverte 12. satırın zemin
# hizasında (iskele ve kıyı karolarıyla aynı), su yüzeyi 10 px altında.

func _nehir_kur(bas: Vector2) -> void:
	var satir := 12
	var selale := INF
	for p in tekne_tanim.split(" ", false):
		if p.begins_with("guverte:"):
			satir = int(p.get_slice(":", 1))
		elif p.begins_with("selale:"):
			selale = float(p.get_slice(":", 1)) * 16.0
	var guverte := satir * 16.0 + FizikKurucu.YUZEY
	tekne = Tekne.new()
	var sol := _maraton_iskele-Tekne.GENIS if is_finite(_maraton_iskele) else bas.x-50.
	tekne.kur(self,tekne_tanim,sol,guverte)
	aktorler.add_child(tekne)
	nehir = Nehir.new()
	nehir.kur(self, guverte + 10.0, selale, false)
	add_child(nehir)
	move_child(nehir, aktorler.get_index())
	var on := Nehir.new()
	on.kur(self, guverte + 10.0, selale, true)
	add_child(on)
	move_child(on, aktorler.get_index() + 1)


# ------------------------------------------------------ v5.2: tipi ----
# "hava: tipi 18:44 64:96": bu sütunlar arasında belli aralıklarla tipi
# eser. Sakin (4 s) -> kopar (1 s, kar yatay savrulmaya başlar: uyarı)
# -> eser (2 s) -> diner (0.5 s). Esince rüzgâr oyuncuyu SOLA (geri)
# iter (havada daha çok) ve kar perdesi görüşü kısar. Kareye bağlı olduğu
# için test botunun hayaleti de ileriyi aynen görür (Hayalet.adim).

const TIPI_HIZ := 22.0              # px/s: havadaki itiş (yerde TIPI_YER katı)
const TIPI_YER := 0.55
const TIPI_DONGU := 450             # kare
const TIPI_SAKIN := 240
const TIPI_KOPAR := 60
const TIPI_ESER := 120              # sonra kalan kareler: diner

var tipi_bolge: Array = []          # [x0, x1] piksel


func _tipi_kur(tanim: String) -> void:
	for p in tanim.split(" ", false):
		if p.contains(":"):
			tipi_bolge.append([float(p.get_slice(":", 0)) * 16.0, float(p.get_slice(":", 1)) * 16.0])


## Tipinin o karedeki gücü (0 sakin .. 1 tam).
func tipi_guc(kare: int) -> float:
	if tipi_bolge.is_empty():
		return 0.0
	var k := kare % TIPI_DONGU
	if k < TIPI_SAKIN:
		return 0.0
	k -= TIPI_SAKIN
	if k < TIPI_KOPAR:
		return smoothstep(0.0, 1.0, float(k) / TIPI_KOPAR)
	k -= TIPI_KOPAR
	if k < TIPI_ESER:
		return 1.0
	k -= TIPI_ESER
	return 1.0 - smoothstep(0.0, 1.0, float(k) / (TIPI_DONGU - TIPI_SAKIN - TIPI_KOPAR - TIPI_ESER))


## x tipi bölgesinde mi (uçlarda 2 karoda yumuşar).
func tipi_k(x: float) -> float:
	var g := 0.0
	for r in tipi_bolge:
		g = maxf(g, clampf(minf(x - r[0], r[1] - x) / 32.0, 0.0, 1.0))
	return g


var patron_itme := Callable()      # 12.26: patronun iten / çeken alanı (hamle.gd `itme`)


## Rüzgârın oyuncuya kattığı yatay hız (px/s, eksi = sola).
func ruzgar(x: float, kare: int, yerde: bool) -> float:
	if patron_itme.is_valid():
		return patron_itme.call(x)
	if tipi_bolge.is_empty():
		return 0.0
	var g := tipi_guc(kare)
	if g <= 0.0:
		return 0.0
	return -TIPI_HIZ * g * tipi_k(x) * (TIPI_YER if yerde else 1.0)


func buzda(ayak: Vector2) -> bool:
	if kaygan:
		return true
	var cx := floori(ayak.x) >> 4
	var cy := floori(ayak.y + 4.0 - FizikKurucu.YUZEY) >> 4
	if cx < 0 or cy < 0 or cx >= gw or cy >= gh:
		return false
	return fizik.buz[cy * gw + cx] == 1


# ------------------------------------------------- kontrol noktaları ----

func _bayrak_ekle(p: Vector2) -> void:
	var spr := Sprites.make_sprite()
	spr.position = p
	spr.z_index = -1
	add_child(spr)
	_bayraklar.append({"x": p.x, "sprite": spr, "gecildi": false})
	_bayraklar.sort_custom(func(a, b): return a.x < b.x)


func _bayraklari_isle() -> void:
	for f in _bayraklar:
		if not f.gecildi:
			if f.x <= test_x + 73.0:
				f.gecildi = true
			else:
				for o in oyuncular:
					if o.canli() and o.global_position.x >= f.x:
						f.gecildi = true
						ses("checkpoint")
						if hud:
							hud.not_goster("KONTROL NOKTASI")
						if Magaza.var_mi("canta"):
							for k in oyuncular:
								if k.canli():
									k.can.kalan = mini(k.can.kalan + 1, k.can.en_cok)
						kontrol_noktasi.emit(f.x)
						break
		Sprites.show(f.sprite, "bayrak_%d" % (1 + ((frame >> 3) & 1)) if f.gecildi else "bayrak_0")
