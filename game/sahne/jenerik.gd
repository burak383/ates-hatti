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
	["Volkan Türkman", "beyaz"], ["Burak Tüfekçi", "beyaz"], ["", ""],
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
	["Factory Boss Enemies,", "soluk"],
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
	["Saira, Jersey, Tiny5, Changa,", "soluk"], ["Sofia Sans, Noto Sans CJK (OFL 1.1)", "soluk"], ["", ""],
	["MOTOR", "baslik2"],
	["Godot Engine (MIT), libdatachannel, libjuice,", "soluk"],
	["libsrtp, usrsctp, mbed TLS, plog", "soluk"], ["", ""],
	["Kaynakların tam listesi: KAYNAKLAR.txt", "soluk"], ["", ""], ["", ""],
	["TEŞEKKÜRLER, ASKER.", "sari"], ["", ""], ["SON", "baslik"],
]
const RENK := {"baslik": "ffc868", "baslik2": "ff8a6a", "beyaz": "ffffff", "soluk": "c8c0e0",
	"sari": "ffe070", "yesil": "9fd27a", "": "ffffff"}

## v5.43: arka plan kullanıcının bitiş sahnesi (araclar/grafik/hd_oto/bitis.py). Jenerik yazısı
## resmin boş alt-orta bölgesinde (PANEL, koyu yarı saydam bir şerit üstünde) kayar. Helikopter
## (bitis_heli.webp, kenarları yumuşak yama) çok yavaş ±1 px bobbing yapar; ERİŞİM > ARKA PLAN SAKİN
## (Erisim.sakin()) açıkken durur. Yanıp sönme / flaş yok.
const BITIS := "res://assets/hd/hikaye/bitis.webp"
const BITIS_HELI := "res://assets/hd/hikaye/bitis_heli.webp"
const PX := 8.0                   # resmin 1 oyun birimindeki piksel sayısı
const HELI_YER := Vector2(238, 12)
const PANEL := Rect2(128, 138, 190, 72)
const SARMA := 182                 # satır en çok bu kadar piksel (uzunlar sarılır)

var input_source: Callable
var puan := 0
var perde := 1                 # biten perde: son satırlar ona göre
const SONLAR := [["DEMİR ZİHİN SUSTU.", "SINIR HATTI GÜVENDE."], ["KOVAN ZİHNİ YOK EDİLDİ.", "DÜNYA GÜVENDE."], ["İLK ZİHİN SUSTU.", "İKİ DÜNYA DA GÜVENDE."]]
var _onceki := 0
var _t := 0
var _kok: Node2D
var _son_y := 0.0
var _bitti := false
var _heli: Sprite2D


func _resim(yol: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(yol)
	s.centered = false
	s.scale = Vector2.ONE / PX
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s


func _ready() -> void:
	add_child(_resim(BITIS))
	_heli = _resim(BITIS_HELI)
	_heli.position = HELI_YER
	add_child(_heli)
	# jenerik: boş alt-orta bölgede kırpılmış pencere
	var serit := ColorRect.new()
	serit.position = PANEL.position
	serit.size = PANEL.size
	serit.color = Color(0.04, 0.02, 0.08, 0.62)
	add_child(serit)
	var pencere := Control.new()
	pencere.position = PANEL.position
	pencere.size = PANEL.size
	pencere.clip_contents = true
	pencere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pencere)
	_kok = Node2D.new()
	_kok.position = Vector2(0, PANEL.size.y + 4.0)
	pencere.add_child(_kok)
	var y := 0.0
	for s in SATIRLAR:
		var metin: String = s[0]
		metin = metin.replace("%PUAN%", "TOPLAM PUAN %d" % puan)
		metin = metin.replace("%RUTBE%", "RÜTBE: %s" % ZaferEkrani.rutbe_adi(puan))
		metin = metin.replace("%SON1%", SONLAR[perde - 1][0])
		metin = metin.replace("%SON2%", SONLAR[perde - 1][1])
		var boyut: int = Yazi.BUYUK if s[1] == "baslik" else Yazi.KUCUK
		for satir in Yazi.sar(metin, SARMA, func(s: String) -> float: return Yazi.width_of(s, boyut)):
			var yz := Yazi.new()
			yz.text = satir
			yz.color = Color(RENK.get(s[1], "ffffff"))
			yz.boyut = boyut
			yz.hiza = Yazi.Hiza.ORTA
			yz.position = Vector2(PANEL.size.x / 2.0, y)
			_kok.add_child(yz)
			y += 22.0 if s[1] == "baslik" else (16.0 if s[1] == "baslik2" else 12.0)
	_son_y = y
	Ses.song("hikaye")


func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	# helikopter: 0, +1, 0, -1 ... yavaş (≈5 sn'de bir tur); SAKİN açıkken sabit
	if _heli != null:
		if not Erisim.sakin():
			var oran := smoothstep(0,240,_t)
			_heli.position.x = roundf(HELI_YER.x-(1-oran)*95)
			_heli.rotation = (1-oran)*0.055
		_heli.position.y = HELI_YER.y + (0.0 if Erisim.sakin() else roundf(sin(_t * 0.02)))
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	var hiz := HIZ * (4.0 if inp & (Girdi.ZIPLA | Girdi.ATES) else 1.0)
	# stop with the last line ("SON") in the middle of the screen
	var hedef := PANEL.size.y / 2.0 - _son_y + 10.0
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
