extends Node2D

class Hedef extends Node2D:
	var parcalar := []

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	scale = get_viewport_rect().size / Vector2(720,540)
	var zemin := ColorRect.new()
	zemin.color = Color("18293a")
	zemin.size = Vector2(720,540)
	add_child(zemin)
	var hata := 0
	var say := 0
	for i in 9:
		var p := Hedef.new()
		add_child(p)
		for j in (3 if i >= 3 and i <= 7 else 2):
			var a := PatronParcasi.new("a",100)
			p.parcalar.append(a)
			p.add_child(a)
		p.position = Vector2(120+(i%3)*240,170+(i/3)*180)
		p.scale = Vector2.ONE * 0.78
		var k: int = [136,110,120,192,208,192,154,176,120][i]
		var klasor: String = "res://assets/v57/patron/" + ["dev_salyangoz","kurbaga_kral","bataklik_yaratigi","ana_yengec","derin_kraken","biyo_cekirdek","yuruyen_kovan","tohum_kovani","albasti"][i]
		var s = IskeletSerit.olustur(klasor,k,1.0,Vector2(k/2,190 if i in [3,5] else k-1))
		p.add_child(s)
		s.sola = false
		for mod in [64,8,64,16,64,32,64]:
			Ayar.evren = mod
			for durum in ["Idle","Walk","Attack","Jump","Death","Idle"]:
				s.goster(durum,0)
				if s._zirh_no != ((i+8) if mod == 64 else -1) or not s.visible or s._poli.texture == null:
					hata += 1
				say += 1
		s.parlat_bolge(p.parcalar[0],Rect2(60,34,25,18),0.1)
		s.parlat_bolge(p.parcalar[0],Rect2(),0)
	print("HD07 ",say," hata=",hata)
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 1:
		for i in 15:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
		for i in 9:
			var p = get_child(i+1)
			p.parcalar[0].hp = 0
			p.parcalar[1].hp = 30
			if p.parcalar.size()==3:
				p.parcalar[2].hp = 0
		for i in 10:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].replace("Organik.png","Hasar.png"))
	get_tree().quit(int(hata>0))
