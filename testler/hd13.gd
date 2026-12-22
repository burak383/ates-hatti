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
	for n in [64,16,64,8,64,32,64]:
		Ayar.evren=n
		dene(vitrin.goster(sp,"mavi",8)==(n==64),"vitrin")
		dene(sp.get_node("VitrinHD").visible==(n==64),"eski kare")
	o.global_position.x=d.cam.x+20
	d.bolum_bitti()
	for i in 12:
		await get_tree().physics_frame
	dene(Ayar.evren==64,"zafer seçili HD görünümünü korur")
	dene(o.global_position.x>=d.cam.x+35,"sol")
	o.global_position.x=d.cam.x+Dunya.VIEW.x-20
	for i in 12:
		await get_tree().physics_frame
	dene(o.global_position.x<=d.cam.x+Dunya.VIEW.x-35,"sağ")
	dene(get_tree().get_node_count_in_group("ucan_yazi")==0,"temizle")
	ekran.queue_free()
	for i in 4:
		await get_tree().process_frame
	print("HD13 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
