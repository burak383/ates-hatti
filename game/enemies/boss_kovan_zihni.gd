## The last boss (level 20), "KOVAN ZİHNİ" (drawn in patronlar_v35.py): the
## mind of the hive - and grown into it, Demir Zihin's face: its backup, which
## uploaded itself into the hive with the last signal. Break the two LOBES; the
## face is torn away and the hive's EYE beneath it is bare.
extends GenelPatron


func _kur() -> void:
	boss_adi = "KOVAN ZİHNİ"
	son = true
	score = 50000
	serit = Serit.new("res://assets/v35/patron/kovan_zihni", 208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-80, -16, 160, 16)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	hasar_klasor = "res://assets/v35/patron/kovan_zihni_hasar"
	hasar_esik = 2
	var sol := parca("SOL LOB", 56, Rect2(24, 30, 62, 86), Vector2(56, 70))
	var sag := parca("SAĞ LOB", 56, Rect2(122, 30, 62, 86), Vector2(152, 70))
	var goz := parca("ZİHİN", 110, Rect2(76, 92, 56, 58), Vector2(104, 120))
	kilit = {goz: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": goz, "lazer": goz, "bomba": goz}
	ayar = {"ates": {"sayi": 6, "ara": 8, "hiz": 2}, "fuze": {"sayi": 4}, "bomba": {"sayi": 4},
		"yelpaze": {"adet": 9, "aci": 0.17, "v": 1.6, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "fuze", "yagmur", "cagir", "ates"]
	saldiri_2 = ["yelpaze", "lazer", "bomba", "yagmur", "fuze", "lazer", "cagir"]
