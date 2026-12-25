## Ana menüdeki harita levhası (12.30): tarama ışını ve ilerleme noktaları oyunda çizilir. Dokununca bölüm haritası açılır.
extends Node2D

const AC := Color("74edd7")
var saat := 0
var acik := 1
var satir: Array[Yazi] = []


func _ready() -> void:
	for s in [["HARİTA", 7, AC], ["%02d / %d" % [acik, Hikaye.SON], 68, Color("ffd38a")], ["PERDE " + "I".repeat(Hikaye.perde(acik)), 87, Color.WHITE]]:
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		y.text = s[0]
		y.position = Vector2(35, s[1])
		y.color = s[2]
		add_child(y)
		satir.append(y)
	yenile()


## Dil değişince yazılar levhaya yeniden sığdırılır.
func yenile() -> void:
	for y in satir:
		y.scale = Vector2.ONE * minf(1.0, 62.0 / maxf(1.0, Yazi.width_of(y.text)))


func _physics_process(_dt: float) -> void:
	if not Erisim.sakin():
		saat += 1
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(preload("res://assets/hd/menu/harita.webp"), Rect2(-0.4, -0.4, 70.8, 105.8), false)
	var p := Vector2(34.87, 42.72)
	var a := saat * 0.026
	var renk := PackedColorArray([Color(AC, 0.42)])
	var dilim := PackedVector2Array([p])
	for i in 13:
		dilim.append(p + Vector2.from_angle(a - i * 0.075) * 18.8)
		renk.append(Color(AC, 0.42 * (1.0 - i / 12.0)))
	draw_polygon(dilim, renk)
	HudHD.cizgi(self, PackedVector2Array([p, p + Vector2.from_angle(a) * 18.8]), Color("c4fff2"), 0.7)
	var adim := 63.0 / Hikaye.SON
	for i in Hikaye.SON:
		draw_rect(Rect2(4.0 + i * adim, 81.1, adim - 0.9, 1.8), AC if i < acik else Color("33566a"))
