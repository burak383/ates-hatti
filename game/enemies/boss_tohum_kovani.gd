## Boss of level 11, "TOHUM KOVANI" (drawn in araclar/grafik/patronlar_v35.py):
## the first seed pod of the hive, crashed in the forest. Its shell has cracked
## open; the core grows wasps and pours spore rain. Break the LEFT and RIGHT
## SHELL; then the CORE lies bare.
extends GenelPatron


func _kur() -> void:
	boss_adi = "TOHUM KOVANI"
	son = true
	score = 20000
	serit = Serit.new("res://assets/v35/patron/tohum_kovani", 176, 1.0, Vector2(88, 175))
	add_child(serit)
	govde = Rect2(-80, -20, 160, 20)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 100.0
	var sol := parca("SOL KABUK", 44, Rect2(22, 70, 50, 86), Vector2(46, 90))
	var sag := parca("SAĞ KABUK", 44, Rect2(104, 70, 50, 86), Vector2(130, 90))
	var cek := parca("ÇEKİRDEK", 66, Rect2(64, 64, 48, 60), Vector2(88, 96))
	kilit = {cek: [sol, sag]}
	gerek = {"yelpaze": cek, "ates": sol, "bomba": sag}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.24, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 3, "ara": 12, "hiz": 1},
		"bomba": {"sayi": 2}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "yagmur", "bomba", "cagir", "yelpaze"]
	saldiri_2 = ["yelpaze", "yagmur", "ates", "cagir", "bomba"]
