extends Node2D
const SETLER := ["e","f","m","n","k","c","o","t","u","z","x"]

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	get_window().size = Vector2i(832, SETLER.size()*55)
	get_window().content_scale_size = Vector2i.ZERO
	var asker = preload("res://oyun/dusman/asker.gd").new()
	var d := Dunya.new()
	asker.dunya = d
	var sorun := 0
	var atlas := Sprites.atlas.get_image()
	for i in SETLER.size():
		var ds: String = SETLER[i]
		d.dusman_seti = ds
		var boylar := []
		var ayak := []
		var anahtarlar := []
		for j in 13:
			asker.velocity.y = (j-10)*86.0
			var k := "%s_kosu_%d" % [ds,j] if j<8 else str(asker.kare_anahtari(0x20,3))
			var s := Sprites.make_sprite()
			add_child(s)
			Sprites.show(s,k)
			s.position = Vector2(32+j*64,34+i*55)
			var img := atlas.get_region(Rect2i(s.region_rect)) if s.region_enabled else s.texture.get_image()
			var r := img.get_used_rect()
			boylar.append(r.size.y)
			ayak.append(int(s.offset.y)+r.end.y)
			if j>=8:
				anahtarlar.append(k)
				if k != "%s_sicra_%d" % [ds,j-8] or absf(ayak[j]-15)>1 or absi(boylar[j]-boylar[0])>3:
					sorun += 1
		print(ds," boy ",boylar," ayak ",ayak," hava ",anahtarlar)
		# Hız değişse de kısa sekme ve engel atlaması beş ayrı poz kullanmalı.
		for hiz in [48.0, 126.0, 198.0, 216.0]:
			asker._zipla(-hiz)
			for j in 5:
				asker.velocity.y = (j-2)*hiz*0.4
				if asker.kare_anahtari(0x20,3) != anahtarlar[j]:
					sorun += 1
		asker._inis = 4
		if asker.kare_anahtari(0x1c,3) != anahtarlar[4]:
			sorun += 1
		asker._inis = 0
		asker._ilk_hiz = 216.0
		if asker.kare_anahtari(0x1c,3).begins_with(ds+"_sicra_"):
			sorun += 1
	asker.can.free()
	asker.free()
	d.free()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	print("KARE HATASI ",sorun)
	get_tree().quit(1 if sorun else 0)

func _draw() -> void:
	for i in SETLER.size():
		for j in 13:
			var p := Vector2(j*64,i*55)
			draw_rect(Rect2(p,Vector2(64,55)),Color("263143") if j<8 else Color("183d4a"))
			draw_rect(Rect2(p+Vector2(0,49),Vector2(64,1)),Color("429996"))
