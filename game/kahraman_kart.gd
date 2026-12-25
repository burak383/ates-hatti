## 12.39: HAZIRLIK sayfasında seçilen kahramanın kartı: silahı, yeteneği ve üç çubuk (can, hız, güç).
class_name KahramanKart
extends Node2D

const BOY := Vector2(233, 27)
const RENK := [Color("ff5a5e"), Color("5cc8ff"), Color("ffb347")]
var _kim := ""


func goster(kim: String, acik: bool) -> void:
	visible = acik
	if kim != _kim:
		_kim = kim
		queue_redraw()


## Yazıyı ayrılan ene sığdırır.
static func _yaz(ci: CanvasItem, s: String, p: Vector2, en: float, renk: Color, boy := 10) -> void:
	while boy > 5 and HudHD.en(s, boy) > en:
		boy -= 1
	HudHD.yaz(ci, s, p, boy, renk)


func _enter_tree() -> void:
	Dil.izle(queue_redraw)


func _draw() -> void:
	var k := Kahraman.bilgi(_kim)
	CizHD.levha(self, Rect2(Vector2.ZERO, BOY), Color("1b2a45"), Color("0b1120"), 4.0, Color("4d6488"), 0.7)
	for i in 2:
		var y := 11.0 + i * 11.5
		_yaz(self, Dil.cevir(["SİLAH", "YETENEK"][i]), Vector2(7, y), 35, Color("8fa6c4"), 8)
		_yaz(self, Dil.cevir([k.silah, k.get("yetenek", "SOĞUTMA")][i]), Vector2(44, y), 84, Color("ffe6a6"))
	for i in 3:
		var y := 4.6 + i * 6.4
		_yaz(self, Dil.cevir(["CAN", "HIZ", "GÜÇ"][i]), Vector2(134, y + 4.6), 24, Color("c9d6e8"), 7)
		for j in 5:
			var g := PackedVector2Array([Vector2(160 + j * 13.4, y), Vector2(172 + j * 13.4, y), Vector2(170.2 + j * 13.4, y + 4.4), Vector2(158.2 + j * 13.4, y + 4.4)])
			if j < k.cubuk[i]:
				HudHD.goz(self, g, RENK[i])
			else:
				draw_colored_polygon(g, HudHD.CUKUR)
