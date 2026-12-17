extends Node2D
## Çizimleri oyun tarafından kullanılan gerçek çapa ve ölçekte göster.
const SERI := ["pg_kos_n_%d_0", "km_kos_n_%d", "pg_takla_%d", "pg_atil_%d",
	"uzayli_yuru_%d", "yengec_yuru_%d", "o7_kos_n_%d", "kurbaga_hareket_%d", "km_atil_%d", "km_tirman_%d"]
const ADET := [8,8,14,5,6,8,8,6,5,4]

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var atlas := Sprites.atlas.get_image()
	get_window().size = Vector2i(14 * 64, SERI.size() * 60)
	get_window().content_scale_size = Vector2i.ZERO
	for i in SERI.size():
		var altlar := []
		for j in ADET[i]:
			var key: String = SERI[i] % j
			if not Sprites.has(key):
				altlar.append("eksik")
				continue
			var s := Sprites.make_sprite()
			add_child(s)
			Sprites.show(s, key)
			if key == "pg_atil_2":
				var m := ShaderMaterial.new()
				m.shader = preload("res://oyun/oyuncu/silah_boya.gdshader")
				m.set_shader_parameter("atil_izi",true)
				s.material = m
			var img := atlas.get_region(Rect2i(s.region_rect)) if s.region_enabled else s.texture.get_image()
			var alt := s.offset.y + img.get_used_rect().end.y
			altlar.append(alt)
			s.position = Vector2(32 + j * 64, 52 + i * 60 - (18 if i < 4 or i == 6 or i >= 8 else 15))
		print(SERI[i], " taban ", altlar)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	get_tree().quit()

func _draw() -> void:
	for i in SERI.size():
		for j in ADET[i]:
			var pos := Vector2(64*j,60*i)
			draw_rect(Rect2(pos,Vector2(64,60)),Color("27334c") if j%2 else Color("1d2941"))
			draw_rect(Rect2(pos + Vector2(0,52),Vector2(64,1)), Color("4d9c9f"))
