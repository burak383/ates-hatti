## Boss of level 5, "BUZUL TANKI" (art: "Sideview Sci-Fi" tank-unit by
## ansimuz, CC0, frost-white): rolls in over the runway. Lobs shells at you,
## fires a freezing beam along the ground (jump it), launches homing rockets
## from its roof pods and calls ice drones. Its CANNON, ROCKET PODS and
## TURRET are destroyed one by one; the turret's armour holds until the
## cannon is gone.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "BUZUL TANKI"
	son = true
	puan = 15000
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = IskeletSerit.olustur("res://assets/v57/patron/buzul_tanki", 240, 1.0, Vector2(120, 220))
	add_child(serit)
	# only the hull stops bullets; above it shots fly on to the weapons
	govde = Rect2(-104, -44, 208, 44)
	gorunur_kutu = Rect2(-106, -134, 209, 131)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "sur"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 130.0
	var top:= parca("TOP", 30, Rect2(167, 138, 60, 14), Vector2(226, 145))
	var fuze:= parca("FÜZE", 26, Rect2(20, 155, 30, 30), Vector2(34, 155))
	var kule:= parca("KULE", 32, Rect2(82, 128, 75, 40), Vector2(112, 133))
	kilit = {kule: [top]}
	gerek = {"bomba": top, "lazer": kule, "fuze": fuze}
	ayar = {"lazer": {"alcak": true}, "bomba": {"sayi": 3}, "fuze": {"sayi": 3}}
	yardimci = "drone"
	zincir = {"bomba": "lazer"}
	saldiri_1 = ["bomba", "fuze", "lazer", "bomba"]
	saldiri_2 = ["bomba", "fuze", "lazer", "cagir", "lazer"]
