extends Node

var say := 0
var hata := 0
func dene(ok:bool, ne:String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ne)

func tus(k: Key) -> void:
	for bas in [true,false]:
		var e := InputEventKey.new()
		e.keycode=k
		e.pressed=bas
		Input.parse_input_event(e)
		await get_tree().physics_frame
	await get_tree().physics_frame

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var siper := preload("res://oyun/dusman/siper.gd")
	dene(siper.salvo_uygun(70,false,true,false),"normal")
	dene(not siper.salvo_uygun(70,false,true,true),"kolay")
	dene(siper.salvo_uygun(-100,true,true,true),"sol")
	dene(not siper.salvo_uygun(100,true,false,false),"arka")
	var eski := Ayar.zorluk
	for z in [Ayar.KOLAY,Ayar.NORMAL,Ayar.ZOR]:
		Ayar.zorluk=z
		var p := VeriPatronu.new()
		p.hp=100
		p.max_hp=100
		p.zincir={"bomba":"lazer"}
		p.queue=["bomba","fuze","lazer"]
		p._next_act()
		p._end_act()
		dene(p.queue[0]==("fuze" if z==Ayar.KOLAY else "lazer"),"sıra")
		p._next_act()
		dene(z==Ayar.KOLAY or p.varyant==0,"varyant")
		p.add_child(p.can) # Birim testinde _ready çağrılmaz.
		p.free()
	Ayar.zorluk=eski
	var ekran=preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana=ekran.vp.get_child(0)
	for i in 190:
		await get_tree().physics_frame
		if is_instance_valid(ana.dunya) and ana.dunya.frame>60:
			break
	ana.ilk_baslik=false # Doğrudan bölüm açan test, giriş ekranını atladı.
	var d=ana.dunya
	dene(is_instance_valid(d),"dünya")
	await tus(KEY_ESCAPE)
	dene(d.duraklatildi and d.hud.durak.visible,"Esc aç")
	var kare:int=d.frame
	for i in 8:
		await get_tree().physics_frame
	dene(kare==d.frame,"zaman durdu")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("Esc.png"))
	await tus(KEY_ESCAPE)
	dene(not d.duraklatildi and not d.hud.durak.visible,"Esc devam")
	await tus(KEY_ESCAPE)
	await tus(KEY_ENTER)
	dene(not d.duraklatildi,"Enter devam")
	await tus(KEY_ESCAPE)
	await tus(KEY_DOWN)
	await tus(KEY_DOWN)
	dene(d.hud.durak.satir==2,"ana menü seç")
	await tus(KEY_ENTER)
	for i in 125:
		await get_tree().physics_frame
		if ana.screen is BaslikEkrani:
			break
	dene(ana.screen is BaslikEkrani,"başlık")
	for i in 50:
		await get_tree().physics_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("Donus.png"))
	dene(ana.screen.sayfa=="ana","ana menü sayfası")
	ekran.queue_free()
	for i in 4:
		await get_tree().process_frame
	print("HD12 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
