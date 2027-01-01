extends Node

var say := 0
var hata := 0
func dene(ok:bool, ne:String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ne)

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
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
	var pos := Vector2(100,100)
	d.yazi("SOĞUTMA 1/3",pos)
	d.yazi("SOĞUTMA 2/3",pos)
	dene(get_tree().get_node_count_in_group("ucan_yazi")==1,"ısı")
	d.yazi("KALKAN",pos)
	d.yazi("SEKTİ!",pos)
	await get_tree().physics_frame
	dene(get_tree().get_node_count_in_group("ucan_yazi")==2,"sınır")
	var o = d.oyuncular[0]
	dene(not d.zafer_kadraji,"normal")
	var sp := Sprite2D.new()
	add_child(sp)
	var vitrin = preload("res://game/sahne/vitrin13.gd")
	dene(vitrin.goster(sp,"mavi",8),"vitrin")
	dene(sp.get_node("VitrinHD").visible,"vitrin karesi")
	o.global_position.x=d.cam.x+20
	Ayar.sezon = {}
	Skor.etkin = true
	d.bolum_bitti()
	await get_tree().physics_frame
	Skor.etkin = false
	dene(Ayar.sezon.get("puan") == 40, "bölüm sonu sezon puanı verir")      # 13.6
	for i in 12:
		await get_tree().physics_frame
	dene(o.global_position.x>=d.cam.x+35,"sol")
	# 13.5: zafer pozu oynar, oyuncunun yerini değiştirmez
	for i in 30:
		if o.gorunum._zafer:
			break
		await get_tree().physics_frame
	var z: ZaferPozu = o.gorunum._zafer
	dene(z != null and z.kim == Gorunum.secili(1), "zafer pozu başlar")
	if z:
		var yer: Vector2 = o.global_position
		for i in 38:
			await get_tree().physics_frame
		dene(z.t > 30 and o.global_position.distance_to(yer) < 3.0, "poz ilerler, oyuncu yerinde kalır")
		var a := OS.get_cmdline_user_args()
		if a.has("--cikti"):
			get_viewport().get_texture().get_image().save_png(a[a.find("--cikti") + 1])
	o.global_position.x=d.cam.x+Dunya.VIEW.x-20
	for i in 12:
		await get_tree().physics_frame
	dene(o.global_position.x<=d.cam.x+Dunya.VIEW.x-35,"sağ")
	dene(get_tree().get_node_count_in_group("ucan_yazi")==0,"temizle")
	var hd := preload("res://oyun/oyuncu/hd_komando.gd").new()
	var poz := ZaferPozu.new()
	add_child(hd)
	add_child(poz)
	poz.uygula(hd, "kizil", 60, false)
	poz.uygula(hd, "mavi", 60, false)
	dene(not poz._kilic.visible, "kahraman değişince kılıç kalmaz")
	for g in Gorunum.LISTE:
		hd.giy(g.id)
		for t in [0, 12, 40, 60, 100, 136, 400]:
			hd.position = Vector2.ZERO
			hd.modulate.a = 1.0
			poz.uygula(hd, g.id, t, false)
			await get_tree().process_frame
		dene(hd.modulate.a == 1.0 and hd.position.length() < 0.1, "poz ayakta biter " + g.id)
	ekran.queue_free()
	for i in 4:
		await get_tree().process_frame
	print("HD13 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
