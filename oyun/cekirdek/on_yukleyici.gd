## v5.19: ÖN YÜKLEYİCİ — bölüm başında düşman / patron betiklerini, sesleri
## ve resimleri arka planda önceden yükler; ilk karşılaşmadaki 13-40 ms'lik
## takılmalar gitsin diye. Yüklenecekler: DusmanKatalogu.YOLLAR + KLASORLER
## altındaki UZANTILAR dosyaları (_tara özyinelemeli gezer). Yükleme
## ResourceLoader.load_threaded_* ile ayrı iş parçacığında yürür; sonuçlar
## `tutulan`da tutulur ki önbellekten düşüp yeniden yüklenmesinler.
## Ayrıca ISIT gölgelendiricileri (ilk kullanımda derleme takılması yapanlar)
## birkaç kare görünmez bir dokuyla çizilerek ısıtılır (v5.20).
## `bitti` hepsi yüklenince true olur.
class_name OnYukleyici
extends Node

const KLASORLER := ["res://assets/v57/patron", "res://assets/v57/sprite", "res://assets/craftpix",
	"res://assets/sfx", "res://assets/mermi"]
const UZANTILAR := ["png", "wav", "ogg", "gd"]


# Patron parçası parlaması, gaz bulutu ve silah boyası: ilk görünüşte bir
# karelik derleme takılması yapıyorlardı (v5.20).
const ISIT := ["res://oyun/dusman/patron/parca_parlama.gdshader", "res://oyun/dusman/gaz.gdshader",
	"res://oyun/oyuncu/silah_boya.gdshader"]
var _isit: Node2D
var _isit_kare := 0

static var bitti := false
var _bekleyen: Array[String] = []    # yüklemesi süren yollar
var tutulan: Array = []              # yüklenmiş kaynaklar (bırakılırsa önbellekten düşer)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var yollar: Array[String] = []
	for y in DusmanKatalogu.YOLLAR.values():
		yollar.append(y)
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


# Klasörü ve alt klasörlerini gezip tanınan uzantılı dosyaları listeye ekler.
func _tara(klasor: String, liste: Array[String]) -> void:
	if not DirAccess.dir_exists_absolute(klasor):
		return
	for ad in ResourceLoader.list_directory(klasor):
		if ad.ends_with("/"):
			_tara(klasor.path_join(ad.trim_suffix("/")), liste)
		elif ad.get_extension() in UZANTILAR:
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
			tutulan.append(ResourceLoader.load_threaded_get(y))
		_bekleyen.remove_at(i)
	if _bekleyen.is_empty():
		bitti = true
		if _isit == null:
			set_process(false)
