extends Node2D

class Hedef extends Node2D:
	var parcalar := []

const ISIMLER := ["arcura","kaf_kapisi","karakoncolos","tepegoz","buzul_tanki","hucumbotu","lokomotif","savas_gemisi","demir_zihin","ele_gecmis_avci","kovan_zihni","yorunge_lazeri"]
const BOYLAR := [176,216,134,188,240,200,220,200,208,212,208,248]
const SAYILAR := [3,3,2,2,3,3,4,3,3,3,3,3]
var hata := 0
var say := 0

func denet(s, i: int) -> void:
	say += 1
	var hd := Ayar.evren == 64
	var atlas := "res://assets/hd/%s09.png" % ["doga","arac","zihin"][i/4]
	if not s.visible or not s._poli.texture or s._zirh_no != (17+i if hd else -1) or (s._poli.texture.resource_path == atlas) != hd:
		hata += 1
		push_error("%s evren %d poz %s" % [s.klasor,Ayar.evren,s.anim])

func cek(yol: String) -> void:
	for j in 12:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(yol) != OK:
		hata += 1

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	scale = get_viewport_rect().size / Vector2(960,720)
	var z := ColorRect.new()
	z.size = Vector2(960,720)
	z.color = Color("19283b")
	add_child(z)
	var seritler := []
	for i in ISIMLER.size():
		var k: int = BOYLAR[i]
		var p := Hedef.new()
		add_child(p)
		p.position = Vector2(120+240*(i%4),120+240*(i/4))
		for j in SAYILAR[i]:
			var a := PatronParcasi.new("a",100)
			p.parcalar.append(a)
			p.add_child(a)
		var klasor: String = "res://assets/v57/patron/"+ISIMLER[i]
		var s = IskeletSerit.olustur(klasor,k,0.9,Vector2(k,k)*0.5)
		p.add_child(s)
		seritler.append(s)
		for mod in [64,8,64,16,64,32,64]:
			Ayar.evren = mod
			for etiket in ["Idle","Walk","Aim","Attack","Death","Idle"]:
				s.goster(etiket,0)
				denet(s,i)
			if i in [8,10]:
				for ek in ["_hasar",""]:
					s.klasor = klasor+ek
					s.goster("Idle",0)
					denet(s,i)
		for mod in [16,64]:
			Ayar.evren = mod
			s._process(1.0/120)
			denet(s,i)
		s.parlat_bolge(p.parcalar[0],Rect2(60,34,25,18),0.1)
		s.parlat_bolge(p.parcalar[0],Rect2(),0)
	var args := OS.get_cmdline_user_args()
	var kaydet := DisplayServer.get_name() != "headless" and not args.is_empty() and args[-1].ends_with(".png")
	if kaydet:
		await cek(args[-1])
	for i in seritler.size():
		var s = seritler[i]
		var p = s.get_parent()
		for j in p.parcalar.size():
			p.parcalar[j].hp = 30 if j == 1 else 0
		if i in [8,10]:
			s.klasor += "_hasar"
		s.goster("Idle",0)
		denet(s,i)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if kaydet:
		await cek(args[-1].get_base_dir().path_join("Hasar.png"))
	print("HD09 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
