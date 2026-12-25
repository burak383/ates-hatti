extends Node
## Patron pozu ekran hızından bağımsız mı (12.28)? Aynı tohumla iki farklı --fixed-fps değerinde çalıştır, ÖZET aynı çıkmalı:
##   for f in 60 144; do godot --headless --path . --fixed-fps $f res://testler/iskelet_esit.tscn -- --bolum 13 --sessiz --god | grep ÖZET; done


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	while not is_instance_valid(ana.dunya) or ana.dunya.frame < 2:
		await get_tree().physics_frame
	var d = ana.dunya
	var o = d.oyuncular[0]
	while d.frame < 60:
		await get_tree().physics_frame
	seed(7)
	o.koruma = 9999.0
	for y in d._yerler:
		if y.tur.begins_with("ara_"):
			d.isinla(Vector2(y.pos.x - 260.0, y.pos.y - 2.0), o)
			y.oldu = false
		else:
			y.oldu = true
	for e in get_tree().get_nodes_in_group("dusman"):
		e.queue_free()
	var ozet := 0
	var kare := 0
	var gorulen := 0
	while kare < 1500:
		await get_tree().physics_frame
		kare += 1
		if not d.patron:
			o.global_position.x += 1.5
		for b in get_tree().get_nodes_in_group("dusman"):
			if b is PatronTemel and b.serit is IskeletSerit:
				gorulen += 1
				ozet = hash([ozet, d.frame, b.pos, b.act, b._govde_tehlike(), b.serit._poz_simdi])
	print("ÖZET ", ozet, " patron karesi ", gorulen)
	get_tree().quit()
