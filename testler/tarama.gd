## Bütün bölümlerin fotoğrafı: her bölümde ADIM yer, görsel kusur aramak için.
##   DISPLAY=:99 godot --path . --resolution 960x540 --fixed-fps 60 res://testler/tarama.tscn -- --windowed --menu --sessiz --sahnesiz --kalite orta --bas 1 --son 27 --adet 4 --cikti KLASOR
extends Node

var ana


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var al := func(ad: String, v: String) -> String: return a[a.find(ad) + 1] if a.has(ad) else v
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await _bekle(30)
	ana = ekran.vp.get_child(0)
	Ayar.telsiz = false
	Ayar.acik_bolum = Hikaye.SON
	Ayar.egitim_bitti = true
	var adet := int(al.call("--adet", "4"))
	for n in range(int(al.call("--bas", "1")), int(al.call("--son", "27")) + 1):
		for i in adet:
			ana.oyun_modu = "hikaye"
			ana.level_i = n - 1
			ana.carry = {}
			ana.continues = 3
			ana.resume = {"level": n - 1, "x": 200.0 + (float(al.call("--kay", "0")) + i) / adet * 3600.0}
			ana._clear_screen()
			ana._start_level()
			for k in 600:
				await get_tree().physics_frame
				if is_instance_valid(ana.dunya) and ana.dunya.bolum_no == n and ana.dunya.frame > 3:
					break
			ana.dunya.god_mode = true
			await _bekle(75)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(str(al.call("--cikti", "/tmp")).path_join("%02d_%d.jpg" % [n, i]), 0.9)
			ana._bolumu_kapat()
	get_tree().quit()


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
