extends "res://testler/ortak.gd"
## 12.85: ölümcül çukurlar düğmeye kısa dokunan oyuncuyla da geçilir: sağa koşar, engel görünce 8 kare zıplama basar.
## Çalıştır: res://testler/kisa_zipla.tscn -- --bolum 6 --sessiz --dokunmatik-test --dusmansiz --zorluk normal

const YER := {6: [[95, 120], [166, 192], [62, 82]], 11: [[12, 31], [52, 72], [73, 107], [160, 179], [200, 216]]}

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	await bekle(100)
	Dil.dokunmatik = true
	for i in ana.levels.size():
		if not YER.has(int(ana.levels[i].n)):
			continue
		for y in YER[int(ana.levels[i].n)]:
			ana.level_i = i
			ana.oyun_modu = "hikaye"
			ana.resume = {"level": i, "x": y[0] * 16.0 + 8.0}
			ana.script_steps = [[999999, 0]]
			ana._start_level()
			var gecti := false
			for k in 1200:
				await bekle(1)
				if not is_instance_valid(ana.dunya) or ana.dunya.frame < 20:
					continue
				var o = ana.dunya.oyuncular[0]
				if k == 1199 or ana.dunya.olum > 0:
					print("DUR ", o.global_position / 16.0, " ", ana.dunya._sebepler)
					break
				if o.global_position.x > y[1] * 16.0 and o.is_on_floor():
					gecti = true
					break
				ana.script_held = Girdi.SAG | (Girdi.ZIPLA if k % 24 < 8 else 0)
			dene(gecti, "bölüm %d, sütun %d-%d kısa zıplamayla geçilir" % [ana.levels[i].n, y[0], y[1]])
	print("KISA ZIPLA ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
