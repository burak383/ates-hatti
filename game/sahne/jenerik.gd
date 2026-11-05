## The end (v2.0): after the last scene of the story, the final score and
## rank, then the credits rolling up over the dawn at the border.
## Jump / fire: faster; START: skip (after a moment). Emits `bitti`.
class_name Jenerik
extends Node2D

signal bitti

const HIZ := 0.32                  # pixels per frame
const SATIRLAR := [
	["ATEŞ HATTI", "baslik"], ["", ""],
	["%SON1%", "beyaz"], ["%SON2%", "beyaz"], ["", ""],
	["%PUAN%", "sari"], ["%RUTBE%", "yesil"], ["", ""], ["", ""],
	["YAPIM", "baslik2"],
	["Oyun tasarımı, kod, bölümler, hikâye,", "soluk"],
	["şarkıların ve çizimlerin çoğu", "soluk"],
	["bu oyun için Godot 4 ile yapıldı.", "soluk"], ["", ""],
	["GÖRSELLER", "baslik2"],
	["ansimuz (Luis Zuno)", "beyaz"],
	["Sideview Sci-Fi, Warped, Gothicvania,", "soluk"],
	["SunnyLand, MegaBot Areas, Cyberpunk City 2,", "soluk"],
	["Living Tissue Platform, Warped Caves,", "soluk"],
	["Underwater Diving, Bulkhead Walls, Space Background,", "soluk"],
	["Warped Zone 202, Industrial Parallax, Horror Tiles", "soluk"], ["", ""],
	["Redshrike (Stephen Challener), Balmer,", "beyaz"],
	["Calciumtrice, surt, Evert, Puffalotti,", "beyaz"],
	["William.Thompsonj, Emcee Flesher", "beyaz"],
	["Dark Fantasy Platformer Bestiary, Giant Jungle,", "soluk"],
	["Super Dead Gunner (CC-BY / OGA-BY)", "soluk"], ["", ""],
	["Emcee Flesher", "beyaz"],
	["Reaperbot, Spidbot, Cyber-Tooth (OGA-BY 3.0)", "soluk"], ["", ""],
	["CraftPix.net", "beyaz"],
	["Factory Boss Enemies, City Backgrounds,", "soluk"],
	["Industrial Zone Tileset (OGA-BY 3.0)", "soluk"], ["", ""],
	["Master484", "beyaz"], ["Open Gunner (CC-BY 3.0)", "soluk"], ["", ""],
	["dlsxjvb1", "beyaz"], ["Dark Winter Background (CC0)", "soluk"], ["", ""],
	["Wenrexa", "beyaz"], ["Laser Bullets Pack 2020 (CC0)", "soluk"], ["", ""],
	["Chasersgaming", "beyaz"], ["Brawler Tile Set Military Base (CC0)", "soluk"], ["", ""],
	["MÜZİK", "baslik2"],
	["ansimuz: Chiptune Exploration, Up and Right,", "soluk"],
	["Dark Happy World, Cyber Runner, Going Up,", "soluk"],
	["Boss Fight 2, Cyberpunk City 2 (CC0)", "soluk"],
	["Diğer şarkılar bu oyun için bestelendi.", "soluk"], ["", ""],
	["YAZI TİPİ", "baslik2"],
	["Jersey 10 / 15 - The Soft Type Project (OFL 1.1)", "soluk"], ["", ""],
	["Kaynakların tam listesi: KAYNAKLAR.txt", "soluk"], ["", ""], ["", ""],
	["TEŞEKKÜRLER, ASKER.", "sari"], ["", ""], ["SON", "baslik"],
]
const RENK := {"baslik": "ffc868", "baslik2": "ff8a6a", "beyaz": "ffffff", "soluk": "c8c0e0",
	"sari": "ffe070", "yesil": "9fd27a", "": "ffffff"}

var input_source: Callable
var puan := 0
var asama2 := false            # v3.5: the end of the 2nd stage
var _onceki := 0
var _t := 0
var _kok: Node2D
var _son_y := 0.0
var _bitti := false


func _ready() -> void:
	var gok := ColorRect.new()
	gok.size = Level.VIEW
	gok.color = Color("1a1030")
	add_child(gok)
	for l in [["gok", 0], ["daglar", 118], ["tepeler", 150]]:
		var path := "res://assets/bg/%s.png" % l[0]
		if ResourceLoader.exists(path):
			var s := Sprite2D.new()
			s.texture = load(path)
			s.centered = false
			s.region_enabled = true
			s.region_rect = Rect2(0, 0, Level.VIEW.x, s.texture.get_height())
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.position = Vector2(0, l[1])
			s.modulate = Color(0.55, 0.5, 0.7)
			add_child(s)
	var perde := ColorRect.new()
	perde.size = Level.VIEW
	perde.color = Color(0.03, 0.02, 0.06, 0.55)
	add_child(perde)
	_kok = Node2D.new()
	_kok.position = Vector2(0, Level.VIEW.y + 8)
	add_child(_kok)
	var y := 0.0
	for s in SATIRLAR:
		var metin: String = s[0]
		metin = metin.replace("%PUAN%", "TOPLAM PUAN %d" % puan)
		metin = metin.replace("%RUTBE%", "RÜTBE: %s" % ZaferEkrani.rutbe_adi(puan))
		metin = metin.replace("%SON1%", "KOVAN ZİHNİ YOK EDİLDİ." if asama2 else "DEMİR ZİHİN SUSTU.")
		metin = metin.replace("%SON2%", "DÜNYA GÜVENDE." if asama2 else "SINIR HATTI GÜVENDE.")
		var yz := Yazi.new()
		yz.text = metin
		yz.color = Color(RENK.get(s[1], "ffffff"))
		yz.boyut = Yazi.BUYUK if s[1] == "baslik" else Yazi.KUCUK
		yz.hiza = Yazi.Hiza.ORTA
		yz.position = Vector2(Level.VIEW.x / 2.0, y)
		_kok.add_child(yz)
		y += 22.0 if s[1] == "baslik" else (16.0 if s[1] == "baslik2" else 12.0)
	_son_y = y
	Ses.song("hikaye")


func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	var hiz := HIZ * (4.0 if inp & (Girdi.ZIPLA | Girdi.ATES) else 1.0)
	# stop with the last line ("SON") in the middle of the screen
	var hedef := Level.VIEW.y / 2.0 - _son_y + 10.0
	_kok.position.y = maxf(hedef, _kok.position.y - hiz)
	if basildi & Girdi.START and _t > 90:
		_bitir()
	if _kok.position.y <= hedef and _t > 600 and basildi & (Girdi.ZIPLA | Girdi.ATES | Girdi.START):
		_bitir()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()
