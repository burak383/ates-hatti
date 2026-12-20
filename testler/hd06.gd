extends Node2D

var hata := 0
var say := 0

func dene(uygun: bool, ne: String) -> void:
	say += 1
	if not uygun:
		hata += 1
		print("BASARISIZ ",ne," evren ",Ayar.evren)

func _draw() -> void:
	draw_rect(Rect2(0,0,480,270),Color("142334"))
	for i in SilahIkon.SILAH.size():
		var alan := Rect2(8+i*52,12,46,32)
		draw_rect(alan,Color("24374b"))
		SilahIkon.hd_ciz(self,SilahIkon.SILAH[i],alan)

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	scale = get_viewport_rect().size / Vector2(480,270)
	Ayar.evren = 64
	var tekne := Tekne.new()
	add_child(tekne)
	tekne.kur(null,"dur:10",28,100)
	tekne.process_mode = PROCESS_MODE_DISABLED
	var tank := ZirhliArac.new()
	tank.position = Vector2(240,102)
	add_child(tank)
	tank.process_mode = PROCESS_MODE_DISABLED
	for enkaz in [false,true]:
		tank._olu = enkaz
		tank._enkaz = 15 if enkaz else -1
		for mod in [64,8,64,16,64,32,64]:
			Ayar.evren = mod
			tekne.adim(1)
			tank._yerlestir_cizim()
			var hd: bool = mod == 64
			dene(tekne._resim.region_enabled == hd and tekne._resim.visible,"tekne")
			dene(tekne._sekil.shape.size == Vector2(132,6),"güverte")
			dene(tank._govde.visible and (tank._govde.texture == ZirhliArac._atlas06()) == hd,"tank")
			dene(not hd or not (tank._kule.visible or tank._namlu_s.visible or tank._alev_s.visible),"eski katman")
	tekne.position = Vector2(28,86)
	tank._olu = false
	tank._enkaz = -1
	tank._alev_t = 10
	tank._yerlestir_cizim()
	var yikim := ZirhliArac.new()
	yikim.position = Vector2(385,102)
	add_child(yikim)
	yikim.process_mode = PROCESS_MODE_DISABLED
	yikim._olu = true
	yikim._enkaz = 14
	yikim._yerlestir_cizim()
	for i in 4:
		var p := Patlama.new()
		p.kucuk = i==0
		p.buyuk = i>=2
		p.arac = i==2
		add_child(p)
		p.process_mode = PROCESS_MODE_DISABLED
		p.position = Vector2(60+i*120,155)
		for mod in [64,8,16,32,64]:
			Ayar.evren = mod
			p._physics_process(1.0/60)
			dene(p._sprite.visible and (p._sprite.texture==Patlama._atlas06())==(mod==64),"efekt")
			dene(p._sprite.centered==(mod==64),"efekt çapa")
	for i in 8:
		var p := Patlama.new()
		p.buyuk = true
		add_child(p)
		p.process_mode = PROCESS_MODE_DISABLED
		p.position = Vector2(30+i*60,226)
		p._t = [1,5,8,11,17,22,30,35][i]
		p._hd_adim()
		dene(Rect2(Vector2.ZERO,p._sprite.texture.get_size()).encloses(p._sprite.region_rect),"atlas")
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size()>1:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	print("HD06 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
