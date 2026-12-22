extends SceneTree

func _initialize() -> void:
	call_deferred("_dene")


func _dene() -> void:
	var ayar = root.get_node("Ayar")
	var sprites = root.get_node("Sprites")
	var onceki_evren: int = ayar.evren
	var govde := Sprite2D.new()
	var duvar := Sprite2D.new()
	var kapak := Sprite2D.new()
	var n := Node2D.new()
	root.add_child(n)
	n.add_child(govde)
	n.add_child(duvar)
	n.add_child(kapak)
	var ozel := CanvasItemMaterial.new()
	govde.material = ozel
	duvar.material = ozel
	govde.scale = Vector2(1.7, 0.8)
	govde.rotation = 0.25
	govde.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	govde.self_modulate = Color(0.8, 0.9, 1.0, 0.7)
	ayar.evren = 32
	sprites.show(govde, "mech_yuru_0")
	sprites.show(duvar, "drake_duvar")
	sprites.show(kapak, "drake_kapak_ust")
	kapak.visible = false
	var eski_govde: Texture2D = govde.texture
	var eski_duvar: Texture2D = duvar.texture
	var eski_kapak: Texture2D = kapak.texture
	var eski_olcek := govde.scale
	var eski_donus := govde.rotation
	var eski_filtre := govde.texture_filter
	var eski_renk := govde.self_modulate
	ayar.evren = 64
	sprites.show(govde, "mech_yuru_0")
	assert(govde.texture != eski_govde, "Mech HD texture did not load")
	assert(duvar.texture != eski_duvar, "inactive Drake wall did not refresh to HD")
	assert(kapak.texture != eski_kapak and not kapak.visible, "hidden Drake shutter was exposed during HD refresh")
	assert(govde.material == ozel and duvar.material == ozel, "HD rendering overwrote a special material")
	var k: float = sprites._hd16["mech_yuru_0"][1]
	assert(govde.scale.is_equal_approx(eski_olcek * k), "HD scale was multiplied repeatedly")
	var parca = load("res://oyun/dusman/patron/parca.gd").new("TEST", 1)
	parca.kur(n)
	parca.flash = 2
	parca.parlat_atlas("mech_yuru_0", Rect2(-67, -15, 20, 12))
	assert(parca.parlama.texture == govde.texture, "HD hit flash used the old atlas")
	assert(parca.parlama.region_enabled and parca.parlama.scale.is_equal_approx(Vector2.ONE * k), "HD hit flash crop lost its scale")
	var hd_region: Array = sprites.hd16_bolge("mech_yuru_0", Rect2(-67, -15, 20, 12))
	assert(not hd_region.is_empty(), "HD hit-flash crop was empty")
	assert(is_equal_approx(sprites.hd16_rotation("akbaba_kuyruk_1"), deg_to_rad(30.0)), "Akbaba tail base rotation missing")
	assert(is_equal_approx(sprites.hd16_rotation("akbaba_kuyruk_1", true), deg_to_rad(-30.0)), "Akbaba tail rotation did not mirror with facing")
	ayar.evren = 8
	sprites.show(govde, "mech_yuru_0")
	assert(govde.texture == eski_govde and duvar.texture == eski_duvar and not kapak.visible, "HD-backed sprites did not refresh to 8-bit")
	ayar.evren = 32
	sprites.show(govde, "mech_yuru_0")
	assert(govde.texture == eski_govde and duvar.texture == eski_duvar, "HD-backed sprites did not refresh to 32-bit")
	assert(govde.material == ozel and duvar.material == ozel, "special material was not restored in 32-bit")
	ayar.evren = 64
	sprites.show(govde, "mech_yuru_0")
	assert(govde.texture != eski_govde and duvar.texture != eski_duvar, "inactive Drake wall did not refresh back to HD")
	ayar.evren = 16
	sprites.show(govde, "mech_yuru_0")
	assert(govde.texture == eski_govde, "Mech did not return to the original retro frame")
	assert(duvar.texture == eski_duvar, "inactive Drake wall did not return to the original retro frame")
	assert(kapak.texture == eski_kapak and not kapak.visible, "hidden Drake shutter was exposed during retro refresh")
	assert(govde.material == ozel and duvar.material == ozel, "special material was not restored")
	assert(govde.scale.is_equal_approx(eski_olcek), "original scale was not restored")
	assert(is_equal_approx(govde.rotation, eski_donus), "original rotation was not restored")
	assert(govde.texture_filter == eski_filtre, "original texture filter was not restored")
	assert(govde.self_modulate.is_equal_approx(eski_renk), "original self modulation was not restored")
	ayar.evren = onceki_evren
	n.free()
	print("HD16 GECIS OK")
	quit(0)
