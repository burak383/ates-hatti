## 12.41: Kızıl Muhafız'ın kılıç savuruşu (yalnız çizim; vuruş Kahraman.kilic içinde). Oyuncunun çocuğudur, 12 karede söner.
class_name KilicSavur
extends Node2D

const SURE := 12
const EL := Vector2(5, -19)
const BOY := 6.4             # parça birimi -> oyun birimi
var t := 0
var sol := false
var dik := false              # zafer pozu: kılıç havada durur, savuruş izi yok


class Kilic extends Node2D:
	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		material = ShaderMaterial.new()
		material.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
		Gorunum.giydir(material, "kizil")

	func _draw() -> void:
		var s: KilicSavur = get_parent()
		KahramanParca.ciz(self, "kizil_kilic", s.ayna() * Transform2D(s.aci(s.t), Vector2.ONE * BOY, 0.0, EL))


static func yeni(sola: bool) -> KilicSavur:
	var n := KilicSavur.new()
	n.sol = sola
	n.z_index = 3
	n.add_child(Kilic.new())
	return n


func ayna() -> Transform2D:
	return Transform2D(Vector2(-1.0 if sol else 1.0, 0), Vector2(0, 1), Vector2.ZERO)


## Kılıç başın arkasından öne ve aşağı iner; başta hızlı, sonda yavaş.
func aci(k: float) -> float:
	var u := clampf(k / 8.0, 0.0, 1.0)
	return lerpf(-2.3, 0.75, 1.0 - (1.0 - u) * (1.0 - u))


func _physics_process(_delta: float) -> void:
	t += 1
	if t >= SURE:
		queue_free()
		return
	modulate.a = 1.0 if t < 8 else (SURE - t) / 5.0
	queue_redraw()
	get_child(0).queue_redraw()


func _draw() -> void:
	if dik:
		return
	var guc := 0.35 if Erisim.sakin() else 0.75
	var a0 := aci(maxf(0.0, t - 6.0))
	var a1 := aci(t)
	if a1 - a0 < 0.05:
		return
	var dis := PackedVector2Array()
	var ic := PackedVector2Array()
	var renk := PackedColorArray()
	for i in 17:
		var u := i / 16.0
		var d := Vector2.from_angle(lerpf(a0, a1, u))
		dis.append(ayna() * (EL + d * 40.0))
		ic.append(ayna() * (EL + d * lerpf(39.0, 15.0, u)))
	for i in 16:
		var c := Color("ff4a30", guc * i / 16.0)
		var e := Color("ff4a30", guc * (i + 1) / 16.0)
		draw_polygon(PackedVector2Array([dis[i], dis[i + 1], ic[i + 1], ic[i]]), PackedColorArray([c, e, Color(e, 0.0), Color(c, 0.0)]))
	HudHD.cizgi(self, dis, Color("ffd9a8", guc), 1.2)
