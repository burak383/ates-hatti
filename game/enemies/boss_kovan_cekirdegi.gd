## Boss of level 19, "KOVAN ÇEKİRDEĞİ" (drawn in patronlar_v35.py): the beating
## heart of the mothership, fed by two nodes. LEFT NODE, RIGHT NODE, then HEART.
extends GenelPatron


func _kur() -> void:
	boss_adi = "KOVAN ÇEKİRDEĞİ"
	son = true
	score = 24000
	serit = Serit.new("res://assets/v35/patron/kovan_cekirdegi", 208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-60, -16, 120, 16)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var sol := parca("SOL DÜĞÜM", 44, Rect2(18, 102, 36, 36), Vector2(36, 120))
	var sag := parca("SAĞ DÜĞÜM", 44, Rect2(154, 102, 36, 36), Vector2(172, 120))
	var kalp := parca("KALP", 70, Rect2(62, 62, 84, 96), Vector2(104, 104))
	kilit = {kalp: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": kalp, "lazer": kalp}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 2}, "fuze": {"sayi": 3},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "fuze", "yagmur", "cagir", "yelpaze"]
	saldiri_2 = ["yelpaze", "lazer", "fuze", "yagmur", "ates", "lazer", "cagir"]
