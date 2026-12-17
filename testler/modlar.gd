extends Node

func _ready() -> void:
	call_deferred("_test")

func _test() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	for j in 80:
		await get_tree().physics_frame
	var oyun = ekran.vp.get_child(0)
	var say := 0
	for i in range(Meydan.LISTE.size()-7,Meydan.LISTE.size()):
		oyun.oyun_modu = "meydan"
		oyun.meydan_g = Meydan.sec(i)
		oyun.seri_kare = 0
		oyun.level_i = oyun.meydan_g.bolum-1
		oyun._start_level()
		for j in 10:
			await get_tree().physics_frame
		if oyun.dunya.bolum_no==oyun.meydan_g.bolum and oyun.dunya.meydan.id==oyun.meydan_g.id:
			say += 1
		print("MOD ",oyun.meydan_g.id," ",oyun.dunya.bolum_no)
		if oyun.meydan_g.has("adet"):
			oyun.dunya.tamam = true
			var gecen: int = oyun.dunya.frame
			await oyun._on_finished("clear")
			await get_tree().physics_frame
			if oyun.dunya.bolum_no==2 and oyun.seri_kare==gecen and oyun.dunya.meydan.gecen==gecen and Meydan.LISTE[i].bolum==1:
				say += 1
	oyun._bolumu_kapat()
	await get_tree().physics_frame
	print("MODLAR ",say,"/9")
	get_tree().quit(0 if say==9 else 1)
