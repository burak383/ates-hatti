## v5.19: ÖN YÜKLEYİCİ — bölüm başında düşman / patron betiklerini, sesleri
## ve resimleri arka planda önceden yükler; ilk karşılaşmadaki 13-40 ms'lik
## takılmalar gitsin diye. Yüklenecekler: DusmanKatalogu.YOLLAR + KLASORLER
## altındaki UZANTILAR dosyaları (_tara özyinelemeli gezer). Yükleme
## ResourceLoader.load_threaded_* ile ayrı iş parçacığında yürür; sonuçlar
## `tutulan`da tutulur ki önbellekten düşüp yeniden yüklenmesinler.
## Ayrıca ISIT gölgelendiricileri (ilk kullanımda derleme takılması yapanlar)
## birkaç kare görünmez bir dokuyla çizilerek ısıtılır (v5.20).
## `bitti` hepsi yüklenince true olur.
## v5.53: BÖLÜM BAŞINA YÜKLEME (iOS bellek). Açılışta yalnız betikler, sesler,
## mermiler ve gölgelendirici ısıtması; patron / düşman dokuları ise Dunya.kur'un
## verdiği bölüm türlerinin betiklerinde geçen klasörlerle sınırlı yüklenir
## (bolum_icin). Bölüm kapanınca birak() `tutulan`ı ve Serit önbelleğini
## boşaltır; referans sayacı düşünce doku Godot önbelleğinden de gider.
class_name OnYukleyici
extends Node

# Açılışta yüklenenler (küçük). v57/sprite Sprites.ust'ta zaten kalıcı tutulur.
const KLASORLER := ["res://assets/sfx", "res://assets/mermi"]
# Bölüme göre yüklenen doku kökleri (klasör adı -> kök).
const DOKU_KOKLERI := ["res://assets/v57/patron/", "res://assets/craftpix/"]
const UZANTILAR := ["png", "wav", "ogg", "gd"]


# Patron parçası parlaması, gaz bulutu ve silah boyası: ilk görünüşte bir
# karelik derleme takılması yapıyorlardı (v5.20).
const ISIT := ["res://oyun/dusman/patron/parca_parlama.gdshader", "res://oyun/dusman/gaz.gdshader",
	"res://oyun/oyuncu/silah_boya.gdshader"]
var _isit: Node2D
var _isit_kare := 0

static var bitti := false
var _aktif_dokular := {}
static var ornek: OnYukleyici = null
var _bekleyen: Array[String] = []    # yüklemesi süren yollar
var tutulan: Array = []              # bölüme özgü yüklenmiş dokular (birak() boşaltır)
var kalici: Array = []               # açılışta yüklenen betik / ses (bölümler arası kalır)
var _kalici_yollar := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ornek = self
	var yollar: Array[String] = []
	# 4.8: birbirini preload eden GDScript'leri eşzamanlı ayrıştırma.
	# Sadece medya dosyaları arka planda yüklenir. Yinelenen yolları tekilleştir.
	var betikler := {}
	for y in DusmanKatalogu.YOLLAR.values():
		if not betikler.has(y):
			betikler[y] = true
			kalici.append(load(y))
	for k in KLASORLER:
		_tara(k, yollar)
	# Isıtma: her gölgelendiriciyle 2x2'lik, neredeyse saydam bir sprite çizilir.
	_isit = Node2D.new()
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0.02))
	var doku := ImageTexture.create_from_image(img)
	for yol in ISIT:
		var sp := Sprite2D.new()
		sp.texture = doku
		sp.centered = false
		sp.position = Vector2(_isit.get_child_count() * 2, 0)
		var m := ShaderMaterial.new()
		m.shader = load(yol)
		sp.material = m
		_isit.add_child(sp)
	add_child(_isit)
	for y in yollar:
		if ResourceLoader.has_cached(y) or not ResourceLoader.exists(y):
			continue
		if ResourceLoader.load_threaded_request(y, "", false) == OK:
			_bekleyen.append(y)
			_kalici_yollar[y] = true


# Klasörü ve alt klasörlerini gezip tanınan uzantılı dosyaları listeye ekler.
func _tara(klasor: String, liste: Array[String], uzantilar: Array = UZANTILAR) -> void:
	if not DirAccess.dir_exists_absolute(klasor):
		return
	for ad in ResourceLoader.list_directory(klasor):
		if ad.ends_with("/"):
			_tara(klasor.path_join(ad.trim_suffix("/")), liste, uzantilar)
		elif ad.get_extension() in uzantilar:
			liste.append(klasor.path_join(ad))


func _process(_delta: float) -> void:
	# Isıtma sprite'ları 8 kare sonra kaldırılır.
	if _isit != null:
		_isit_kare += 1
		if _isit_kare > 8:
			_isit.queue_free()
			_isit = null
	# Biten yüklemeleri topla (sürenler sonraki kareye kalır).
	var i := 0
	while i < _bekleyen.size():
		var y := _bekleyen[i]
		var d := ResourceLoader.load_threaded_get_status(y)
		if d == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			i += 1
			continue
		if d == ResourceLoader.THREAD_LOAD_LOADED:
			var r = ResourceLoader.load_threaded_get(y)
			if _kalici_yollar.has(y):
				kalici.append(r)
			elif _aktif_dokular.has(y):
				tutulan.append(r)
		_bekleyen.remove_at(i)
	if _bekleyen.is_empty():
		bitti = true
		if _isit == null:
			set_process(false)


# ------------------------------------------------- bölüm başına (v5.53) --

## Bölümün kullandığı türlerin (Dunya._yerler) betiklerinde adı geçen patron /
## craftpix doku klasörlerini arka planda yükler. Önce önceki bölümün kalıntısı
## bırakılır.
static func bolum_icin(turler: Array) -> void:
	if ornek == null:
		return
	ornek._bolum_yukle(turler)


## Bölüm kapanırken: tutulan dokular ve Serit önbelleği bırakılır.
static func birak() -> void:
	if ornek != null:
		ornek._birak()
	else:
		Serit._cache.clear()


func _exit_tree() -> void:
	for y in _bekleyen:
		ResourceLoader.load_threaded_get(y)
	_bekleyen.clear()
	ornek = null
	bitti = false


func _birak() -> void:
	_aktif_dokular.clear()
	tutulan.clear()
	Serit._cache.clear()


func _bolum_yukle(turler: Array) -> void:
	_birak()
	var klasorler := {}
	var gorulen := {}
	for t in turler:
		if gorulen.has(t):
			continue
		gorulen[t] = true
		if not DusmanKatalogu.YOLLAR.has(t):
			continue
		for k in _betik_klasorleri(DusmanKatalogu.YOLLAR[t]):
			klasorler[k] = true
	var yollar: Array[String] = []
	for k in klasorler:
		_tara(k, yollar, ["png"])
	for y in yollar:
		_aktif_dokular[y] = true
		if y in _bekleyen:
			continue
		if ResourceLoader.has_cached(y) or not ResourceLoader.exists(y):
			# önbellekte olan (başka yerden tutulan) kaynak yine de bu bölümde tutulsun
			if ResourceLoader.has_cached(y):
				tutulan.append(load(y))
			continue
		if ResourceLoader.load_threaded_request(y, "", false) == OK:
			_bekleyen.append(y)
	bitti = _bekleyen.is_empty()
	if not _bekleyen.is_empty():
		set_process(true)


static var _klasor_onbellek := {}
static var _bilinen_klasorler := {}    # "ad" -> tam klasör yolu (v57/patron ya da craftpix)


# Betik kaynağındaki tırnaklı dizgelerden, bilinen doku klasörü adı olanları (ve
# _hd / _hasar eşlerini) bulur. Birden çok klasör adı geçen betik fazladan yükler,
# eksik bırakmaz.
func _betik_klasorleri(yol: String) -> Array:
	if _klasor_onbellek.has(yol):
		return _klasor_onbellek[yol]
	if _bilinen_klasorler.is_empty():
		for kok in DOKU_KOKLERI:
			for ad in ResourceLoader.list_directory(kok):
				if ad.ends_with("/"):
					var a := ad.trim_suffix("/")
					if not _bilinen_klasorler.has(a):
						_bilinen_klasorler[a] = kok + a
	var bulunan := []
	var sc = load(yol)
	if sc is GDScript:
		var kaynak: String = sc.source_code
		var re := RegEx.new()
		re.compile("\"([A-Za-z0-9_/:.]+)\"")
		for m in re.search_all(kaynak):
			var d: String = m.get_string(1)
			for kok in DOKU_KOKLERI:
				if d.begins_with(kok):
					d = d.trim_prefix(kok)
			d = d.get_slice("/", 0)
			for ek in ["", "_hd"]:
				var ad: String = d.trim_suffix("_hd") + ek
				if _bilinen_klasorler.has(ad) and not bulunan.has(_bilinen_klasorler[ad]):
					bulunan.append(_bilinen_klasorler[ad])
	_klasor_onbellek[yol] = bulunan
	return bulunan
