extends Node2D

class Denek extends Dusman:
	func davran(_dt: float) -> void:
		pass
	func _ciz() -> void:
		sprite.show()
	func _hd_goster() -> void:
		_hd_poz(false,11,Vector2(0,15))

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var hata := 0
	var sayi := 0
	var denek := Denek.new()
	denek.sprite = Sprites.make_sprite()
	denek.add_child(denek.sprite)
	denek.add_child(denek.can)
	denek.ekrandan_cikinca_git = false
	for mod in [64,8,64,16,64,32,64]:
		Ayar.evren = mod
		denek._physics_process(1.0/60)
		if denek._hd_birim.visible != (mod == 64) or denek.sprite.visible == (mod == 64):
			hata += 1
	denek.olu = true
	denek._physics_process(1.0/60)
	if denek._hd_birim.visible:
		hata += 1
	denek.free()
	scale = get_viewport_rect().size / Vector2(426,240)
	var arka := ColorRect.new()
	arka.color = Color("172436")
	arka.size = Vector2(426,240)
	add_child(arka)
	for m in [false,true]:
		var atlas: Texture2D = load("res://assets/hd/mekanik.png" if m else "res://assets/hd/nobet.png")
		for i in 16:
			var fig := preload("res://oyun/dusman/hd_birim.gd").new()
			fig.texture = atlas
			add_child(fig)
			var y := (2 if m else 0) + i / 8
			var yer := Vector2(24 + 53 * (i%8), y*60 + (29 if m else 50))
			for sol in [true,false]:
				fig.poz(m,i,yer,sol,INF)
				var r := fig.region_rect
				if not Rect2(Vector2.ZERO,atlas.get_size()).encloses(r) or not fig.visible or (fig.scale.x < 0) != sol:
					hata += 1
				sayi += 1
	var siper := preload("res://oyun/dusman/hd_birim.gd").new()
	siper.texture = load("res://assets/hd/nobet.png")
	for y in 30:
		siper.poz(false,11,Vector2(0,15+y),false,-2.0)
		if siper.visible and siper.position.y + (siper.offset.y+siper.region_rect.size.y)*siper.scale.y > -1.7:
			hata += 1
	siper.free()
	print("HD BIRIM yonlu poz=",sayi," siper=30 gecis=7 hata=",hata)
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 1:
		await RenderingServer.frame_post_draw
		var hedef := OS.get_cmdline_user_args()[-1]
		if hedef.ends_with(".png"):
			get_viewport().get_texture().get_image().save_png(hedef)
	get_tree().quit(int(hata>0))
