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
var _resim: Texture2D
var _not: Yazi


## `kahraman`: mağazada kartın önünde duran kahraman resmi (başlık ekranının askeri).
func kur(id: String, ad: String, r: Rect2, kisa: String, kahraman: Sprite2D = null) -> void:
	position = r.position
	boy = r.size
	kilitli = kisa == "KİLİTLİ"
	_resim = load("res://assets/hd/kart/%s.webp" % ("kahraman" if kahraman else id))
	if kahraman:
		kahraman.scale *= (boy.y - 16.0) / (kahraman.texture.get_height() * kahraman.scale.y)
		kahraman.position = Vector2(3.0, boy.y - 13.0)      # sağı fiyata kalır
		add_child(kahraman)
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
	var t := _resim.get_size()
	var k := maxf(boy.x / t.x, boy.y / t.y)
	var kes := boy / k
	draw_texture_rect_region(_resim, r, Rect2((t - kes) * 0.5, kes), Color(0.45, 0.47, 0.55) if kilitli else (Color.WHITE if secili else Color(0.8, 0.82, 0.88)))
	if _not:
		var en := Yazi.width_of(_not.text) + 8.0
		CizHD.levha(self, Rect2(boy.x - en - 3.0, 3.0, en, 13.0), Color(0.04, 0.06, 0.12, 0.8), Color(0.04, 0.06, 0.12, 0.8), 3.0, Color.TRANSPARENT, 0.0)
	var alt := PackedVector2Array([Vector2(0, boy.y - 30), Vector2(boy.x, boy.y - 30), Vector2(boy.x, boy.y), Vector2(0, boy.y)])
	draw_polygon(alt, PackedColorArray([Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0.92), Color(0.02, 0.03, 0.08, 0.92)]))
