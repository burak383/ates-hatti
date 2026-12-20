extends Node2D

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var isimler := ["arcura","buzul_tanki","demir_zihin","ele_gecmis_avci","hucumbotu","kaf_kapisi","karakoncolos","kovan_zihni","lokomotif","savas_gemisi","tepegoz","yorunge_lazeri"]
	var hata := 0
	var say := 0
	scale = get_viewport_rect().size / Vector2(960,720)
	var z := ColorRect.new()
	z.size = Vector2(960,720)
	z.color = Color("19283b")
	add_child(z)
	for i in isimler.size():
		var k: int = [176,240,208,212,200,216,134,208,220,200,188,248][i]
		var p := Node2D.new()
		add_child(p)
		p.position = Vector2(120+240*(i%4),120+240*(i/4))
		var s = IskeletSerit.olustur("res://assets/v57/patron/"+isimler[i],k,0.9,Vector2(k,k)*0.5)
		p.add_child(s)
		for mod in [64,8,64,16,64,32,64]:
			Ayar.evren = mod
			for etiket in ["Idle","Walk","Aim","Attack","Death","Idle"]:
				s.goster(etiket,0)
				if not s.visible or not s._poli.texture or (s._poli.material != null) != (mod==64):
					hata += 1
				say += 1
		for mod in [16,64]:
			Ayar.evren = mod
			s._process(1.0/120)
			if s.anim != "Idle" or (s._poli.material != null) != (mod==64):
				hata += 1
			say += 1
	print("HD08 ",say," hata=",hata)
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size()>1:
		for i in 12:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	get_tree().quit(int(hata>0))
