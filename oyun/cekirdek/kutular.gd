## v5 motoru: vuruş ve hasar kutuları.
##   HasarKutusu - "beni burası vurulur": sahibinin Can bileşenine bağlı.
##   VurusKutusu - "bu değdiğini vurur": mermi, düşman gövdesi, lav.
## İkisi de Area2D; hangi katmanda olup neyi taradıkları Katman'dan gelir,
## çarpışmayı Godot bulur. Vuran, değdiği HasarKutusu'nun `al()`ını çağırır.
class_name Kutular
extends RefCounted


## Bir dikdörtgen şekilli Area2D yapar (merkez `kutu` dikdörtgeninin ortası).
static func alan(kutu: Rect2, katman: int, tarama: Array) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = Katman.bit(katman) if katman > 0 else 0
	a.collision_mask = Katman.maske(tarama)
	a.monitorable = katman > 0
	a.monitoring = not tarama.is_empty()
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = kutu.size
	s.shape = r
	s.position = kutu.get_center()
	a.add_child(s)
	return a


## Bir alanın dikdörtgenini değiştirir (çömelme, yüzme...).
static func boyutla(a: Area2D, kutu: Rect2) -> void:
	var s := a.get_child(0) as CollisionShape2D
	(s.shape as RectangleShape2D).size = kutu.size
	s.position = kutu.get_center()
