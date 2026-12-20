extends Node2D
var hata := 0
var say := 0
func dene(ok:bool, etiket:String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(etiket)

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	Ayar.evren = 64
	scale = get_viewport_rect().size/Vector2(720,405)
	var z := ColorRect.new()
	z.size = Vector2(720,405)
	z.color = Color("162435")
	add_child(z)
	var e := preload("res://oyun/efekt/temas_izi.gd").new()
	add_child(e)
	e.process_mode = PROCESS_MODE_DISABLED
	var silahlar := ["normal","hizli","yayilim","lazer","alev","gudumlu","roket","simsek","sekme","keskin","plazma"]
	for i in silahlar.size():
		var p := Vector2(40+i*64,215)
		for j in 2:
			e.ekle(p,Vector2.RIGHT,"hd_"+silahlar[i],Color("ffc85c"),0.17,100+j)
		dene(e.izler.size()==i+1,"temas")
	e._physics_process(0.06)
	var tipler := ["kaktus","kaktus_incir","depo","ekran"]
	for i in 8:
		var a := preload("res://oyun/dunya/cevre64.gd").Dekor09.new()
		a.tur = tipler[i/2]
		a.boy = Vector2(60,60)
		a.position = Vector2(54+i*88,360)
		add_child(a)
		dene(not a.vur(a.position+Vector2.UP*80,a.position+Vector2(45,-80)),"ıskalama")
		if i%2==1:
			var sol := a.position+Vector2(-70,-30)
			var sag := a.position+Vector2(70,-30)
			dene(a.vur(sol,sag) and a.kirik,"kırılma")
			dene(not a.vur(sol,sag),"tekrar")
			a.yas = 10
	var min_g := 1.0
	var max_g := 0.0
	for f in range(0,1200,5):
		var g := Hava.cephe(f,1.0)
		dene(g>=0.0 and g<=1.0 and g==Hava.cephe(f,1.0),"hava")
		min_g=minf(min_g,g)
		max_g=maxf(max_g,g)
	dene(max_g-min_g>0.85,"cephe")
	var atlas := preload("res://game/zirh05.gd")
	for i in 29:
		var efekt := atlas.new()
		add_child(efekt)
		var govde := Polygon2D.new()
		efekt.add_child(govde)
		efekt.kur(govde,i)
		efekt.hamle11("Attack",0.85,0.1,0.2)
		var kisik := Erisim.sakin() or Erisim.isik_kisik() or Erisim.yumusak()
		dene((efekt.kaplama.get_shader_parameter("hamle11").x>0)!=kisik,"atak")
		efekt.hamle11("Death",0.85,0.0,0.3)
		dene(efekt.kaplama.get_shader_parameter("hamle11").x==0,"bitiş")
	for i in 5:
		var n: String = ["demir_zihin","savas_gemisi","arcura","buzul_tanki","kovan_zihni"][i]
		var k: int = [208,200,176,240,208][i]
		var p := Node2D.new()
		p.position=Vector2(72+i*144,78)
		add_child(p)
		var s = IskeletSerit.olustur("res://assets/v57/patron/"+n,k,0.58,Vector2(k,k)*0.5)
		p.add_child(s)
		s.goster("Attack",0)
		dene(s._zirh.kaplama.get_shader_parameter("aile11")==i,"aile")
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size()>1:
		for t in 15:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	e._physics_process(0.2)
	dene(e.izler.is_empty(),"temizlik")
	print("HD11 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
