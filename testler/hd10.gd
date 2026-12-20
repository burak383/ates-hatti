extends Node2D

var say := 0
var hata := 0

func dene(ok: bool, ad: String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ad)

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("12202e"))
	for y in [64,116,166,216]:
		draw_line(Vector2(0,y),Vector2(640,y),Color("304156"),1.0)

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	scale = get_viewport_rect().size/Vector2(640,360)
	Ayar.evren = 64
	for i in 8:
		var h = preload("res://oyun/oyuncu/hd_komando.gd").new()
		add_child(h)
		h.material.set_shader_parameter("ozgun",true)
		h._ara_poz(i%4,i>=4)
		dene(h.flip_h==(i>=4) and h.visible,"komando yön")
		dene(h.texture.resource_path.ends_with("kosu10.png") and Rect2(Vector2.ZERO,h.texture.get_size()).encloses(h.region_rect),"koşu atlası")
		h.position += Vector2(40+80*i,63)
	for j in 3:
		var tur: String = ["soldier","grenade_thrower","sniper"][j]
		for sol in [false,true]:
			var kareler := []
			for i in 4:
				var b = preload("res://oyun/dusman/hd_birim.gd").new()
				add_child(b)
				b.dus(tur,18,[0,5,10,16][i],0.35,sol)
				dene(b.visible and b.texture.resource_path.ends_with("olum10.png"),tur)
				dene(Rect2(Vector2.ZERO,b.texture.get_size()).encloses(b.region_rect) and b.region_rect not in kareler,"ölüm karesi "+tur)
				kareler.append(b.region_rect)
				b.position += Vector2(40+80*i+(320 if sol else 0),99+50*j)
	for tip in 4:
		var p := Patlama.new()
		p.kucuk = tip==0
		p.buyuk = tip>=2
		p.arac = tip==2
		add_child(p)
		p.process_mode = PROCESS_MODE_DISABLED
		p.hide()
		var sure: int = [6,20,30,40][tip]
		for t in sure:
			Ayar.evren = [64,8,64,16,32,64][t%6]
			p._physics_process(1.0/60)
			dene((p._sprite.texture==Patlama._atlas06())==(Ayar.evren==64),"evren")
			dene(not p.is_queued_for_deletion(),"erken bitiş")
		Ayar.evren = 64
		p._physics_process(1.0/60)
		dene(p.is_queued_for_deletion(),"süre")
	for i in 6:
		var p := Patlama.new()
		p.buyuk = true
		p.position = Vector2(54+106*i,291)
		add_child(p)
		p.process_mode = PROCESS_MODE_DISABLED
		p._t = [2,6,10,15,22,31][i]
		p._hd_adim()
		p.queue_redraw()
	print("HD10 ",say," hata=",hata)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size()>1:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	get_tree().quit(int(hata>0))
