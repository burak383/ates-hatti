## Boss of level 5, "BUZUL TANKI" (art: "Sideview Sci-Fi" tank-unit by
## ansimuz, CC0, frost-white): rolls in over the runway. Lobs shells at you,
## fires a freezing beam along the ground (jump it), launches homing rockets
## from its roof pods and calls ice drones. Its CANNON, ROCKET PODS and
## TURRET are destroyed one by one; the turret's armour holds until the
## cannon is gone.
extends GenelPatron


func _kur() -> void:
	boss_adi = "BUZUL TANKI"
	son = true
	score = 15000
	serit = Serit.new("res://assets/v2/patron/buzul_tanki", 128, 2.0, Vector2(62, 127))
	add_child(serit)
	# only the hull stops bullets; above it shots fly on to the weapons
	govde = Rect2(-104, -58, 216, 58)
	giris_tur = "sur"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 130.0
	var top := parca("TOP", 30, Rect2(78, 89, 32, 12), Vector2(108, 94))
	var fuze := parca("FÜZE", 26, Rect2(24, 68, 36, 12), Vector2(40, 70))
	var kule := parca("KULE", 32, Rect2(44, 78, 26, 20), Vector2(60, 86))
	kilit = {kule: [top]}
	gerek = {"bomba": top, "lazer": kule, "fuze": fuze}
	ayar = {"lazer": {"alcak": true}, "bomba": {"sayi": 3}, "fuze": {"sayi": 3}}
	yardimci = "drone"
	saldiri_1 = ["bomba", "fuze", "lazer", "bomba"]
	saldiri_2 = ["bomba", "fuze", "lazer", "cagir", "lazer"]
