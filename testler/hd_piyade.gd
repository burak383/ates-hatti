extends Node2D

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var d := Dunya.new()
	d.dusman_seti = "e"
	d.bolum_no = 1
	var asker = preload("res://oyun/dusman/asker.gd").new()
	asker.dunya = d
	asker.tur = "soldier"
	asker.sprite = Sprites.make_sprite()
	asker.add_child(asker.sprite)
	asker.add_child(asker.can)
	asker.kod = 27
	var hata := 0
	var poz := {}
	var ara := 0
	for yon in 2:
		asker.attrs = yon
		asker._yuz()
		for i in 50:
			d.frame = i
			asker._havada = i >= 44 and i < 49
			asker._inis = int(i == 49)
			asker.velocity = Vector2(60,(i-46)*95)
			asker._ciz()
			var p: Sprite2D = asker._piyade
			if p.texture == AraKare.atlas("piyade"):
				ara += 1
				if not is_equal_approx(absf(p.scale.x), 0.12) or not Rect2(Vector2.ZERO, p.texture.get_size()).grow(1.0).encloses(p.region_rect):
					hata += 1
				for k in 10:                  # ara kareler bitsin, asıl kare kalsın
					await get_tree().physics_frame
				asker._ciz()
			if not p or not p.visible or asker.sprite.visible or not is_equal_approx(absf(p.scale.x),0.12) or (p.scale.x > 0) != bool(yon) or p.texture.get_size() != Vector2(1254,1254) or p.region_rect.size != Vector2(313,313) or not Rect2(Vector2.ZERO,p.texture.get_size()).encloses(p.region_rect):
				hata += 1
			else:
				poz[p.region_rect] = true
	if poz.size() != 13 or ara < 20:
		hata += 1
	var hud := Gosterge.new()
	hud.dunya = d
	add_child(hud)
	var kontrol := 0
	var armalar := {}
	var b := Dusman.new()
	for tur in Dosya.PATRON:
		b.tur = tur
		hud.dosya_goster(b)
		var z = hud.kart.get_node("Zemin")
		if z.position.x < 0 or z.position.x + z.boyut.x > Dunya.VIEW.x:
			hata += 1
		if hud._arma and hud._arma.visible:
			armalar[hud._arma.region_rect] = true
			if not Rect2(Vector2.ZERO,hud._arma.texture.get_size()).encloses(hud._arma.region_rect):
				hata += 1
		kontrol += 1
	print("KART ",kontrol," ARMALAR ",armalar.size())
	if armalar.size() != 6:
		hata += 1
	hud.free()
	b.can.free()
	b.free()
	print("HD PIYADE poz=",poz.size()," ara=",ara," hata=",hata)
	asker.free()
	d.free()
	get_tree().quit(int(hata>0))
