## 12.34: MODLAR sayfasının resimli kartı: üstte sahne, altta ad, köşede kısa not (kilit ya da ilerleme).
## 12.35: resimler assets/hd/kart/<kimlik>.webp (araclar/grafik/hd_oto/kart.py).
class_name MenuKart
extends Node2D

var secili := false:
	set(yeni):
		secili = yeni
		queue_redraw()
var boy := Vector2.ZERO
var kilitli := false
var tur := ""                       # mağazada renk rafı: b mermi, s tüfek, z atılma izi, d dron; p paket
var govde := Gorunum.takili("v")    # dron kartında gösterilen gövde
var resimler := []                  # yetenek paketinin ürünleri: kart dilimlere bölünür
var indirim := 0                    # köşedeki yüzde rozeti
var ton := Color.TRANSPARENT        # o rafın rengi (saydam: standart)
var _resim: Texture2D
var _not: Yazi


## `kahraman`: mağazada kartın önünde duran kahraman resmi (başlık ekranının askeri).
func kur(id: String, ad: String, r: Rect2, kisa: String, kahraman: Sprite2D = null) -> void:
	position = r.position
	boy = r.size
	kilitli = kisa == "KİLİTLİ"
	_resim = load("res://assets/hd/kart/%s.webp" % ("kahraman" if kahraman or tur != "" else id))
	resimler = resimler.map(func(u: String) -> Texture2D: return load("res://assets/hd/kart/%s.webp" % u))
	if kahraman:
		if tur == "s":      # tüfeği görünecek kadar yakından
			kahraman.region_enabled = true
			var h := boy.y * 560.0 / boy.x      # kartı doldurur, tüfek ortada
			kahraman.region_rect = Rect2(0, maxf(0.0, 215.0 - h * 0.5), 560, h)
			kahraman.offset = Vector2.ZERO
			kahraman.scale = Vector2.ONE * boy.x / 560.0
			kahraman.position = Vector2.ZERO
			add_child(kahraman)
	if kahraman and tur != "s":
		kahraman.scale *= (boy.y - 16.0) / (kahraman.texture.get_height() * kahraman.scale.y)
		kahraman.position = Vector2(3.0, boy.y - 13.0)      # sağı fiyata kalır
		add_child(kahraman)
	if tur == "z":      # en öndeki kahraman, arkadakiler rafın renginde gölge
		for i in 4:
			var kosan := Tanitim.golge(self, Vector2(boy.x * (0.2 + i * 0.18), boy.y - 15.0), boy.y - 24.0, i, ton, i * 2)
			kosan.modulate.a = 1.0 if i == 3 else 0.35 + i * 0.2
	elif tur == "d" or tur == "p" and kahraman:
		Tanitim.dron(self, Vector2(boy.x * (0.3 if tur == "d" else 0.72), boy.y * 0.46), (boy.y - 14.0) / (22.0 if tur == "d" else 32.0), ton, govde)
	if indirim > 0:
		var rozet := Rozet.new()
		rozet.yuzde = indirim
		rozet.position = Vector2(3, 3 if boy.x > 95.0 else 16)      # dar kartta fiyatın altında
		add_child(rozet)
	var y := Yazi.new()
	y.text = ad
	y.position = Vector2(boy.x * 0.5, boy.y - 14.0)
	y.hiza = Yazi.Hiza.ORTA
	y.golge = true
	y.scale = Vector2.ONE * minf(1.0, (boy.x - 12.0) / maxf(1.0, Yazi.width_of(ad)))
	add_child(y)
	if kisa != "":
		_not = Yazi.new()
		_not.text = kisa
		_not.position = Vector2(boy.x - 7.0, 5.0)
		_not.hiza = Yazi.Hiza.SAG
		_not.color = Color("ff9a7a") if kilitli else Color("ffe6a6")
		_not.golge = true
		add_child(_not)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, boy)
	CizHD.levha(self, r.grow(2.0), Color("ffc868") if secili else Color("5b6f8f"), Color("c8641e") if secili else Color("2a3850"), 4.0, Color("0a0f1c"), 0.8)
	# resim kartı doldurur, taşanı ortadan kesilir
	var parca: Array = [_resim] if resimler.is_empty() else resimler
	var b := Vector2(boy.x / parca.size(), boy.y)
	for i in parca.size():
		var t: Vector2 = parca[i].get_size()
		var kes := b / maxf(b.x / t.x, b.y / t.y)
		draw_texture_rect_region(parca[i], Rect2(Vector2(b.x * i, 0), b), Rect2((t - kes) * 0.5, kes), Color(0.45, 0.47, 0.55) if kilitli else (Color.WHITE if secili else Color(0.8, 0.82, 0.88)))
		if i > 0:
			HudHD.cizgi(self, PackedVector2Array([Vector2(b.x * i, 0), Vector2(b.x * i, b.y)]), Color("5b6f8f"), 1.0)
	if tur == "b":
		var c := ton if ton.a > 0.0 else Color("ffe9a8")
		for i in 3:
			var u := Vector2(boy.x * [0.62, 0.8, 0.5][i], boy.y * [0.3, 0.46, 0.6][i])
			CizHD.isik(self, u - Vector2(boy.x * 0.34, 0), u, Color(c, 0.9), 3.2)
			CizHD.pul(self, u, 4.0, c.lightened(0.55))
	if _not:
		var en := Yazi.width_of(_not.text) + 8.0
		CizHD.levha(self, Rect2(boy.x - en - 3.0, 3.0, en, 13.0), Color(0.04, 0.06, 0.12, 0.8), Color(0.04, 0.06, 0.12, 0.8), 3.0, Color.TRANSPARENT, 0.0)
	var alt := PackedVector2Array([Vector2(0, boy.y - 30), Vector2(boy.x, boy.y - 30), Vector2(boy.x, boy.y), Vector2(0, boy.y)])
	draw_polygon(alt, PackedColorArray([Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0.92), Color(0.02, 0.03, 0.08, 0.92)]))


## İndirim rozeti.
class Rozet extends Node2D:
	var yuzde := 0

	func _ready() -> void:
		var y := Yazi.new()
		y.text = ("-%%%d" if Ayar.dil == "tr" else "-%d%%") % yuzde
		y.scale = Vector2.ONE * 0.85
		y.position = Vector2(18, 3)
		y.hiza = Yazi.Hiza.ORTA
		y.golge = true
		add_child(y)

	func _draw() -> void:
		CizHD.levha(self, Rect2(0, 0, 36, 14), Color("e2562a"), Color("a82a14"), 3.0, Color("2a0c08"), 0.8)
