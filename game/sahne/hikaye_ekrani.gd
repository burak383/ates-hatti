## Story screen (v2.0): a scene from Hikaye.SAHNE told as comic panels.
## The panel picture slides in and pans slowly; under it a caption box with
## the speaker's portrait, name and the line typed out letter by letter.
## Jump / fire: finish the line, then the next line (or panel). START: skip
## the whole scene. Emits `bitti` at the end.
class_name HikayeEkrani
extends Node2D

signal bitti

const W := 426.0
const KARE := Rect2(10, 7, 406, 144)      # the panel on screen
const KUTU := Rect2(10, 157, 406, 77)     # the caption box
const YAZI_X := 92.0
const HIZ := 0.8                           # letters per frame

const Portre = preload("res://game/sahne/portre13.gd")
var iki := false
var input_source: Callable
var sahne: Array = []
var kare_i := -1
var satir_i := 0
var harf := 0.0
var metin := ""
var _onceki := 0
var _t := 0
var _gecis := 0                 # frames left of the slide-in
var _kare_t := 0                # frames the panel has been shown
var _bitti := false

var eski: Sprite2D               # the panel sliding out
var yeni: Sprite2D               # the panel shown
var portre: Sprite2D
var portre_arka: ColorRect
var ad: Yazi
var yazi: Yazi
var ok: Yazi
var cizim: Node2D


func _ready() -> void:
	var siyah := ColorRect.new()
	siyah.color = Color("0b0712")
	siyah.size = Level.VIEW
	add_child(siyah)
	eski = _kare_sprite()
	yeni = _kare_sprite()
	cizim = Cerceve.new()
	add_child(cizim)
	portre_arka = ColorRect.new()
	portre_arka.color = Color("05030a")
	portre_arka.position = KUTU.position + Vector2(2, 2)
	portre_arka.size = Vector2(73, 73)
	add_child(portre_arka)
	portre = Sprite2D.new()
	portre.centered = false
	portre.position = Vector2(KUTU.position.x + 3, KUTU.position.y + 3)
	portre.scale = Vector2.ONE * 71.0 / 72.0
	add_child(portre)
	if Ayar.evren in [8,32]:
		var ton := ShaderMaterial.new()
		ton.shader = preload("res://game/portre_evren.gdshader")
		ton.set_shader_parameter("arsiv", Ayar.evren == 8)
		for resim in [portre,eski,yeni]:
			resim.material = ton
	ad = _yazi(Vector2(YAZI_X, KUTU.position.y + 5))
	yazi = _yazi(Vector2(YAZI_X, KUTU.position.y + 19))
	ok = _yazi(Vector2(KUTU.end.x - 12, KUTU.end.y - 14))
	ok.text = ">"
	ok.color = Color("ffc868")
	var ipucu := _yazi(Vector2(KUTU.end.x - 22, KUTU.end.y - 14))  # v5.45: kayıp ipucu geri geldi
	ipucu.hiza = Yazi.Hiza.SAG
	ipucu.text = "A: İLERİ   START: ATLA"
	ipucu.color = Color(0.6, 0.55, 0.75, 0.85)
	Ses.song("hikaye")
	_sonraki_kare()


func _kare_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.region_enabled = true
	s.position = KARE.position
	add_child(s)
	return s


func _yazi(p: Vector2) -> Yazi:
	var y := Yazi.new()
	y.position = p
	add_child(y)
	return y


func _sonraki_kare() -> void:
	kare_i += 1
	if kare_i >= sahne.size():
		_bitir()
		return
	var k: Dictionary = sahne[kare_i]
	eski.texture = yeni.texture
	eski.material = yeni.material
	var onceki := eski.get_node_or_null("Ekran13")
	if onceki:
		onceki.free()
	var ekran := yeni.get_node_or_null("Ekran13")
	if ekran:
		ekran.reparent(eski,false)
	Portre.panel(yeni,k.resim,iki,str(k.satirlar[0][0]))
	if Ayar.evren == 64 and k.resim == "karargah":
		var albay := Sprite2D.new()
		albay.name = "Ekran13"
		yeni.add_child(albay)
		albay.position = Vector2(143,10)
		Portre.goster(albay,Portre.doku("ALBAY AKSOY"),"",Vector2(139,128))
	eski.region_rect = yeni.region_rect
	eski.position = yeni.position
	eski.visible = yeni.texture != null
	var yol := "res://assets/hikaye/k_%s.png" % k.resim
	# v5.37: resmin içine gömülü yazısı olan panellerin İngilizce sürümü (k_<ad>_en.png) varsa onu kullan
	if Dil.ingilizce() and ResourceLoader.exists("res://assets/hikaye/k_%s_en.png" % k.resim):
		yol = "res://assets/hikaye/k_%s_en.png" % k.resim
	yeni.texture = Portre.panel_doku(yol)
	eski.texture_filter = yeni.texture_filter
	yeni.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if yeni.texture is ImageTexture else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_gecis = 16 if kare_i > 0 else 0
	_kare_t = 0
	_bolge(0.0)
	satir_i = 0
	_satir_kur()


## Which part of the panel picture shows: a slow pan by k.kaydir (a
## negative x starts at the right end and moves left...).
func _bolge(u: float) -> void:
	if yeni.texture == null:
		return
	var k: Dictionary = sahne[kare_i]
	var boy := yeni.texture.get_size()
	var bos := (boy - KARE.size).max(Vector2.ZERO)
	var kay: Vector2 = k.get("kaydir", Vector2.ZERO)
	var bas := Vector2(bos.x if kay.x < 0 else 0.0, bos.y if kay.y < 0 else 0.0)
	var p := bas + Vector2(clampf(kay.x * u, -bos.x, bos.x), clampf(kay.y * u, -bos.y, bos.y))
	yeni.region_rect = Rect2(p.floor(), KARE.size.min(boy))


func _exit_tree() -> void:
	Ses.studyo.kes(get_instance_id())

func _satir_kur() -> void:
	var s: Array = sahne[kare_i].satirlar[satir_i]
	var kisi: String = s[0]
	var cumle := Dil.cevir(s[1])
	if Ayar.evren == 64:
		if cumle.begins_with("Kızıl, Mavi..."):
			cumle = cumle.replace("Kızıl, Mavi...",Portre.ad("KIZIL",iki)+", "+Portre.ad("MAVİ",iki)+"...")
		elif cumle.begins_with("Telsiz kapalı,") or cumle.begins_with("The radio is off,"):
			cumle = cumle.replace("Kızıl.",Portre.ad("KIZIL",iki)+".").replace("Red.",Portre.ad("KIZIL",iki)+".")
	Ses.studyo.kes(get_instance_id())
	if not Ses.muted:
		Ses.studyo.oku(get_instance_id(),kisi,cumle)
	var bilgi: Array = Hikaye.KISI.get(kisi, ["", "ffffff"])
	ad.text = kisi
	ad.color = Color(bilgi[1])
	var p := "res://assets/hikaye/portre_%s.png" % bilgi[0]
	portre.texture = load(p) if bilgi[0] != "" and ResourceLoader.exists(p) else null
	if Ayar.evren == 64:
		var id := Portre.kim(kisi,iki)
		Portre.goster(portre,Portre.doku(kisi),id,Vector2(71,71))
		if not id.is_empty():
			ad.text = Portre.ad(kisi,iki)
			ad.color = Color(Portre.HD.COLOURS[id]).lightened(0.4)
	portre_arka.visible = portre.texture != null
	var x := YAZI_X if portre.texture else KUTU.position.x + 10.0
	ad.position.x = x
	yazi.position.x = x
	yazi.position.y = KUTU.position.y + (19.0 if kisi != "" else 12.0)
	metin = _sar(cumle, KUTU.end.x - 10.0 - x)   # v4.0: the chosen language
	harf = 0.0
	yazi.text = ""
	ok.visible = false


## Word wrap to the box's width.
func _sar(s: String, w: float) -> String:
	var out := []
	var satir := ""
	for kelime in s.split(" "):
		var dene := kelime if satir == "" else satir + " " + kelime
		if Yazi.width_of(dene) > w and satir != "":
			out.append(satir)
			satir = kelime
		else:
			satir = dene
	if satir != "":
		out.append(satir)
	return "\n".join(out)


func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	if basildi & Girdi.START:
		_bitir()
		return
	# the panel: slide in, then pan
	_kare_t += 1
	_bolge(minf(1.0, _kare_t / 600.0))
	if _gecis > 0:
		_gecis -= 1
		var u := 1.0 - _gecis / 16.0
		u = u * u * (3.0 - 2.0 * u)
		yeni.position.x = KARE.position.x + (1.0 - u) * W
		eski.position.x = KARE.position.x - u * W
		eski.visible = _gecis > 0
	# the text
	var tam := harf >= metin.length()
	if not tam:
		var once := int(harf)
		harf += HIZ
		var simdi := mini(int(harf), metin.length())
		if simdi != once and simdi % 3 == 0 and metin[simdi - 1] != " ":
			Ses.play("yazi")
		yazi.text = metin.substr(0, simdi)
	ok.visible = tam and (_t >> 4) & 1 == 0
	if basildi & (Girdi.ZIPLA | Girdi.ATES):
		if not tam:
			harf = metin.length()
			yazi.text = metin
		else:
			satir_i += 1
			if satir_i >= sahne[kare_i].satirlar.size():
				_sonraki_kare()
			else:
				_satir_kur()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()


## The panel's frame and the caption box.
class Cerceve extends Node2D:
	func _draw() -> void:
		var k := HikayeEkrani.KARE
		var b := HikayeEkrani.KUTU
		var koyu := Color("05030a")
		var acik := Color("f2ead8")
		# cover what slides outside the panel
		draw_rect(Rect2(0, 0, Level.VIEW.x, k.position.y), Color("0b0712"))
		draw_rect(Rect2(0, k.end.y, Level.VIEW.x, Level.VIEW.y - k.end.y), Color("0b0712"))
		draw_rect(Rect2(0, k.position.y, k.position.x, k.size.y), Color("0b0712"))
		draw_rect(Rect2(k.end.x, k.position.y, Level.VIEW.x - k.end.x, k.size.y), Color("0b0712"))
		for r in [k.grow(3), k.grow(2)]:
			draw_rect(r, koyu if r == k.grow(3) else acik, false, 1.0)
		draw_rect(k.grow(1), koyu, false, 1.0)
		# caption box
		draw_rect(b, Color(0.07, 0.04, 0.12))
		draw_rect(b.grow(2), koyu, false, 1.0)
		draw_rect(b.grow(1), acik, false, 1.0)
