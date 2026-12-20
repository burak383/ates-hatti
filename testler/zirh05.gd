extends Node2D

class Hedef extends Node2D:
	var parcalar := []

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	scale = get_viewport_rect().size / Vector2(600,338)
	var zemin := ColorRect.new()
	zemin.color = Color("18293a")
	zemin.size = Vector2(600,338)
	add_child(zemin)
	var hata := 0
	var say := 0
	var yeni := "--zirh06" in OS.get_cmdline_user_args()
	for i in 4:
		var p := Hedef.new()
		add_child(p)
		for j in (3 if yeni and i==3 else 2):
			var a := PatronParcasi.new("a",100)
			p.parcalar.append(a)
			p.add_child(a)
		p.position = Vector2(67+i*150,158)
		var k := 128 if i < 2 else 146
		var klasor: String = "res://assets/v57/patron/" + ["komiser","komiser","kar_mekanigi","son_muhafiz"][i]
		if yeni:
			p.position = Vector2([42,156,319,493][i],158 if i!=3 else 97)
			k = [96,200,146,176][i]
			klasor = "res://assets/v57/patron/" + ["iki_ayakli","muhafiz","kovan_muhafizi","avci_gemisi"][i]
		var s = IskeletSerit.olustur(klasor,k,1.0,Vector2(k/2,88 if yeni and i==3 else k-1))
		p.add_child(s)
		s.sola = false
		if i == 1 and not yeni:
			s.klasor += "/hasar_t"
			p.parcalar[0].hp = 0
		for mod in [64,8,64,16,64,32,64]:
			Ayar.evren = mod
			for durum in ["Idle","Walk","Attack","Jump","Death","Idle"]:
				s.goster(durum,0)
				if s._zirh_no != ((i+4 if yeni else i) if mod == 64 else -1) or not s.visible or s._poli.texture == null:
					hata += 1
				say += 1
		s.parlat_bolge(p.parcalar[0],Rect2(60,34,25,18),0.1)
		s.parlat_bolge(p.parcalar[0],Rect2(),0)
		s._zirh.once = Vector2(1,0) if i == 1 and not yeni else Vector2.ZERO
	for i in 16:
		var fig = preload("res://oyun/oyuncu/hd_komando.gd").new()
		add_child(fig)
		fig.material.set_shader_parameter("ozgun",true)
		fig._ek_poz(i,false)
		if i >= 8 and i < 12:
			for dal in [true,false]:
				for sol in [true,false]:
					fig._ek_poz(i,sol)
					fig.su(-8,-13 if dal else -27,dal)
					if absf(fig.position.y + (fig.offset.y+fig.region_rect.size.y)*fig.scale.y + 8) > 0.1:
						hata += 1
			fig._ek_poz(i,false)
		fig.position += Vector2(40+74*(i%8),238+floori(i/8.0)*82)
		if not Rect2(Vector2.ZERO,fig.texture.get_size()).encloses(fig.region_rect):
			hata += 1
	for i in 16:
		var dus = preload("res://oyun/dusman/hd_birim.gd").new()
		add_child(dus)
		dus.dus(["soldier","soldier","grenade_thrower","sniper"][i/4],(i%4)*3,(i%4)*3 if i/4==1 else -1,0.0,false)
		if not Rect2(Vector2.ZERO,dus.texture.get_size()).encloses(dus.region_rect):
			hata += 1
		dus.hide()
	print("ZIRH ",say," EK 32 hata=",hata)
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 1:
		for i in 15:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
		for i in 4:
			var p = get_child(i+1)
			p.parcalar[0].hp = 0
			p.parcalar[1].hp = 30
			if yeni and i==3:
				p.parcalar[2].hp = 0
		for i in 10:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].replace("Zirh.png","Hasar.png"))
	get_tree().quit(int(hata>0))
