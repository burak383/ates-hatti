extends Node
## HD görünümde ekranda kalan piksel çizimleri bulur: bot oynarken görünen dokuların birim başına piksel sayısı ölçülür.
## CIZIM satırları kodla çizilenlerdir; onlara gözle bakılır.
##   godot --headless --path . --fixed-fps 60 res://testler/piksel_tara.tscn -- --test-botu --bolumler 1 --hiz 16 --sessiz --rapor /tmp/r --cikti F
const ESIK := 3.0
var _ekran: Node
var _cikti: String = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--cikti") + 1]
var _bulunan := {}
var _boy := {}


func _ready() -> void:
	process_physics_priority = 1000
	_ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(_ekran)


func _physics_process(_d: float) -> void:
	if Engine.get_physics_frames() % 40 == 0:
		_gez(_ekran.vp)


func _gez(n: Node) -> void:
	if n is CanvasItem and not n.visible:
		return
	if (n is Sprite2D or n is AnimatedSprite2D or n is TextureRect or n is NinePatchRect or n is TileMapLayer) and n.get_global_transform().get_scale().length() > 0.05 and n.modulate.a * n.self_modulate.a > 0.05:
		_olc(n)
	elif n is CanvasItem and n.get_script() != null and n.has_method("_draw"):
		var a := "CIZIM %s" % n.get_script().resource_path.trim_prefix("res://")
		_bulunan[a] = int(_bulunan.get(a, 0)) + 1
	for c in n.get_children():
		_gez(c)


func _olc(n: CanvasItem) -> void:
	var t: Texture2D
	var kat := absf(n.get_global_transform().get_scale().x)
	var bolge := Rect2()
	if n is Sprite2D:
		t = n.texture
		bolge = n.region_rect if n.region_enabled else Rect2()
	elif n is AnimatedSprite2D:
		t = n.sprite_frames.get_frame_texture(n.animation, n.frame) if n.sprite_frames else null
	elif n is TileMapLayer:
		if n.tile_set and n.tile_set.get_source_count() and n.get_used_cells().size():
			t = n.tile_set.get_source(n.tile_set.get_source_id(0)).get("texture")
	else:
		t = n.texture
	if t == null or t.get_width() <= 2 or t is GradientTexture1D or t is GradientTexture2D or t is ViewportTexture:
		return
	# set_size_override kullanan HD dokular boyunu küçük bildirir: gerçek pikseli resminden al
	var resim: Image = _boy.get(t.get_instance_id())
	if resim == null:
		resim = t.get_image() if not t is AtlasTexture else (t as AtlasTexture).atlas.get_image()
		_boy[t.get_instance_id()] = resim if resim else Image.create(t.get_width(), 1, false, Image.FORMAT_L8)
		resim = _boy[t.get_instance_id()]
	var gercek := resim.get_width() * (t.get_width() / float((t as AtlasTexture).atlas.get_width()) if t is AtlasTexture else 1.0)
	var yogun := gercek / maxf(1.0, t.get_width()) / maxf(kat, 0.001)
	if yogun >= ESIK:
		return
	var ust := n
	while ust.get_script() == null and ust.get_parent() is CanvasItem:
		ust = ust.get_parent()
	var betik: String = ust.get_script().resource_path.get_file() if ust.get_script() else "?"
	var ad := t.resource_path.trim_prefix("res://") if t.resource_path else "bellek %dx%d" % [t.get_width(), t.get_height()]
	if t == Sprites.atlas:
		for k in Sprites.index:
			var o = Sprites.index[k]
			if o[0] == int(bolge.position.x) and o[1] == int(bolge.position.y):
				ad = "atlas:" + k
				break
	var mat: String = n.material.shader.resource_path.get_file() if n.material is ShaderMaterial and n.material.shader else ""
	var a := "%s | %s | %s | %s" % [betik, n.name.rstrip("0123456789").left(24), ad, mat]
	if not _bulunan.has(a) and resim.get_height() > 1 and resim.get_width() <= 512:
		var r := resim.duplicate() as Image
		if r.is_compressed():
			r.decompress()
		if bolge.size.x > 0.0 and not t is AtlasTexture:
			r = r.get_region(Rect2i(Rect2(bolge.position * r.get_width() / t.get_width(), bolge.size * r.get_width() / t.get_width())))
		r.save_png("%s_%03d.png" % [_cikti, _bulunan.size()])
	_bulunan[a] = int(_bulunan.get(a, 0)) + 1


func _exit_tree() -> void:
	var f := FileAccess.open(_cikti, FileAccess.WRITE)
	var no := 0
	var hata := 0
	for a in _bulunan:
		f.store_line("%6d #%03d %s" % [_bulunan[a], no, a])
		no += 1
		# Karolar HD sayfaya, gaz kendi gölgelendiricisine bağlı: özgün doku yalnız maskedir.
		if not a.begins_with("CIZIM") and not "tiles" in a and not "gaz.gdshader" in a:
			hata += 1
			print("PIKSEL ", a)
	print("PIKSEL TARA hata=", hata)
