extends Node

const Gecis = preload("res://game/sahne/gecis_sinematik.gd")
var say := 0
var hata := 0

func dene(ok: bool, ad: String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error("Kamyon %d: %s" % [Ayar.evren, ad])

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var onceki := Ayar.evren
	for bolum in [1,2,4,5,6,12,13,17]:
		dene(Gecis.arac_sec(bolum,bolum+1) == "kamyon", "rota %d" % bolum)
	for mod in [64,8,16,32,64]:
		Ayar.evren = mod
		var g := Gecis.new()
		g.iki = true
		g.ses_calsin = false
		add_child(g)
		g.set_physics_process(false)
		dene(g._arac == "kamyon", "araç")
		dene(g._arac_s.hframes == 4 and g._on_s.hframes == 4, "atlas")
		for asker in g._askerler:
			var s: Sprite2D = asker[0]
			dene(g._arac_s.get_index() < s.get_index() and s.get_index() < g._on_s.get_index(), "kasa katmanı")
		if mod == 64:
			dene(g._hd_govde != null and g._hd_on != null, "HD katmanlar")
			dene(g._arac_s.self_modulate.a == 0 and g._on_s.self_modulate.a == 0, "eski doku")
			dene(g._hd_doku.get_size() == g._arac_s.texture.get_size()*Gecis.KAMYON_HD_KAT, "HD gövde")
			dene(g._hd_on_doku.get_size() == g._on_s.texture.get_size()*Gecis.KAMYON_HD_KAT, "HD ön panel")
			dene(g._hd_govde.get_parent()==g._arac_s and g._hd_on.get_parent()==g._on_s, "taşıyıcılar")
		else:
			dene(g._hd_govde == null and g._hd_on == null, "retro katmanlar")
			dene(g._arac_s.self_modulate.a == 1 and g._on_s.self_modulate.a == 1, "retro doku")
		g._t = 300
		g._arac_guncelle()
		for yon in [-1.0,1.0]:
			g._yon = yon
			for i in 4:
				g._teker = float(i)
				g._arac_guncelle()
				dene(g._arac_s.frame == i and g._on_s.frame == i, "eşzamanlı kare %d" % i)
				dene(g._arac_s.position.is_equal_approx(g._on_s.position), "katman hizası")
				dene(g._arac_s.flip_h == (yon<0) and g._on_s.flip_h == (yon<0), "yön")
				if mod == 64:
					dene(g._hd_govde.scale.x == yon and g._hd_on.scale.x == yon, "HD yön")
				await get_tree().process_frame
		g.queue_free()
		await get_tree().process_frame
	Ayar.evren = onceki
	print("KAMYON14 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
