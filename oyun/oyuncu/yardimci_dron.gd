## v5 motoru: yardımcı dron (D kapsülü). Oyuncunun omzunun arkasında uçar,
## oyuncu her ateş ettiğinde aynı yöne kendi mermisini atar. Oyuncu can
## kaybedince uçup gider.
class_name YardimciDron
extends Node2D

var dunya
var oyuncu
var _t := 0
var _sprite: Sprite2D
var gidiyor := false


func kur(d, o) -> void:
	dunya = d
	oyuncu = o
	global_position = o.global_position + Vector2(0, -58)
	_sprite = Sprites.make_sprite()
	add_child(_sprite)
	d.aktorler.add_child(self)
	d.ses("power_up")


func _physics_process(_delta: float) -> void:
	_t += 1
	if gidiyor:
		position += Vector2(1.5, -2.5)
		modulate.a = maxf(0.0, modulate.a - 0.03)
		if modulate.a <= 0.0:
			queue_free()
	elif oyuncu and is_instance_valid(oyuncu):
		var arka := 1.0 if oyuncu.sola else -1.0
		var hedef: Vector2 = oyuncu.global_position + Vector2(arka * 18.0, -44.0 + sin(_t * 0.08) * 3.0)
		global_position = global_position.lerp(hedef, 0.12)
	Sprites.show(_sprite, "yardimci_%d" % ((_t >> 2) & 1), oyuncu != null and oyuncu.sola)


## Oyuncunun nişanı boyunca normal bir mermi.
func ates(yon: Vector2) -> void:
	if gidiyor or oyuncu == null:
		return
	if get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % oyuncu.no).size() > 12:
		return
	var m := Mermi.new()
	m.position = global_position + Vector2(0, 2)
	m.kur(dunya, oyuncu, Silahlar.al(Silahlar.NORMAL), yon, false)
	m.add_to_group("oyuncu_mermisi_%d" % oyuncu.no)
	dunya.aktorler.add_child(m)


func git() -> void:
	gidiyor = true
