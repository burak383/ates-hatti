extends Node
## Dokunuştan oyuncunun tepkisine kaç fizik karesi geçiyor: yürüme, zıplama, ateş, atılma.
##   godot --headless --path . --fixed-fps 60 res://testler/dokunus_hizi.tscn -- --bolum 1 --dokunmatik-test --god --dusmansiz --sessiz --pencere 1278x720
var hata := 0


func _ready() -> void:
	var e = preload("res://game/ekran.tscn").instantiate()
	add_child(e)
	var ana = e.vp.get_child(0)
	while not is_instance_valid(ana.dunya) or ana.dunya.frame < 330:
		await get_tree().physics_frame
	var o = ana.dunya.oyuncular[0]
	var pad = e.find_children("*", "", true, false).filter(func(n): return n is Dokunmatik)[0]
	var k: Dictionary = pad._kontrol
	var yurume: Vector2 = pad._dinlenme_merkezi() + Vector2.RIGHT * pad._stick_r * 0.6
	await _olc(pad, "yurume", yurume, func(): return o.velocity.x > 1.0, 1)
	await _olc(pad, "yurume tam hiz", yurume, func(): return o.velocity.x > 60.0, 4)
	await _olc(pad, "zipla", k.zipla[0], func(): return o.velocity.y < -1.0, 1)
	await _olc(pad, "ates", k.ates[0], func(): return get_tree().get_nodes_in_group("oyuncu_mermisi_1").size() > 0, 1)
	await _olc(pad, "atil", k.atil[0], func(): return absf(o.velocity.x) > 150.0, 2)
	print("DOKUNUS HIZI hata=", hata)
	get_tree().quit(mini(hata, 1))


func _olc(pad, ad: String, p: Vector2, oldu: Callable, en_cok: int) -> void:
	await get_tree().physics_frame
	var bas := Engine.get_physics_frames()
	pad._bas(0, p)
	var kare := -1
	for i in 30:
		await get_tree().physics_frame
		if oldu.call():
			kare = Engine.get_physics_frames() - bas
			break
	print("DOKUNUS ", ad, " kare=", kare)
	if kare < 0 or kare > en_cok:
		hata += 1
	pad._birak(0)
	for i in 70:
		await get_tree().physics_frame
