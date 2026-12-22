extends RefCounted

const HD = preload("res://oyun/oyuncu/hd_komando.gd")

# Eski sahnenin ayak çapasını ve taşıyıcı düğümün hareketini koru.
static func goster(sp: Sprite2D, kim: String, n: int, sol := false, boy := 36.0, kilit := false, nefes := 0.0) -> bool:
	var hd := sp.get_node_or_null("VitrinHD") as HD
	if Ayar.evren != 64:
		sp.self_modulate = Color.WHITE
		if hd:
			hd.hide()
		return false
	if not hd:
		hd = HD.new()
		hd.name = "VitrinHD"
		sp.add_child(hd)
	sp.self_modulate = Color.TRANSPARENT
	if hd.kim != kim:
		hd.kim = kim
		hd.material.set_shader_parameter("ton", Color(HD.COLOURS.get(kim,"ff392b")))
		hd.material.set_shader_parameter("ozgun",kim=="kizil")
	hd.modulate = Color(0.14,0.14,0.18) if kilit else Color.WHITE
	var once := hd.texture
	if n >= 16:
		hd._ek_poz(n-16, sol)
		hd.scale *= boy / 48.0
	else:
		hd._kare(n, sol)
		hd.scale = Vector2.ONE * boy / (584.0 if n < 8 else 616.0)
		hd.scale.y *= 1.0 + nefes
	hd.position = Vector2(0,18)
	if not hd.visible or once != hd.texture:
		hd.reset_physics_interpolation()
	hd.show()
	return true
