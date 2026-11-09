## v5.3 Boss of level 8 (NEHİR GEÇİDİ), "ZIRHLI HÜCUMBOTU": General Demirtaş's
## armoured hovercraft, waiting above the waterfall (art: araclar/grafik/
## nehir_v53.py). It floats on the river at the right of the arena while the
## players stand on the rocky landing on the left. Fans of shells from its
## twin TURRET, lobbed bombs, homing rockets from its ROCKET POD, aimed bursts
## from the BRIDGE and charges at the landing (hovercraft: it rides up to the
## shore - get back or dash). Drones come to help. The bridge's armour holds
## until the turret is gone.
extends VeriPatronu

const SU_ALT := 2.0                 # waterline under the skirt


func _kur() -> void:
	boss_adi = "ZIRHLI HÜCUMBOTU"
	son = true
	puan = 16000
	# v5.7: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd/sd_isle.py);
	# yoksa eski kodla çizilmiş hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/hucumbotu/Idle.png")
	serit = Serit.new("res://assets/v57/patron/hucumbotu" if yeni else "res://assets/v53/patron/hucumbotu",
		200, 1.0, Vector2(100, 150))
	add_child(serit)
	# the hull above the water stops bullets; shots over it fly on to the weapons
	govde = Rect2(-96, -58, 192, 58) if yeni else Rect2(-92, -30, 184, 30)
	giris_tur = "sur"
	sabit_yon = true
	geri_sicra = 0.0
	hiz = 1.3
	lock_screen_x = Dunya.VIEW.x - 118.0
	# boxes and muzzles in the (right-facing) picture
	var top: PatronParcasi
	var fuze: PatronParcasi
	var kopru: PatronParcasi
	if yeni:
		top = parca("TARET", 34, Rect2(57, 39, 35, 30), Vector2(74, 42))
		fuze = parca("FÜZE", 26, Rect2(20, 74, 45, 15), Vector2(40, 74))
		kopru = parca("KÖPRÜ", 38, Rect2(85, 76, 53, 16), Vector2(196, 124))
	else:
		top = parca("TARET", 34, Rect2(122, 98, 68, 22), Vector2(192, 110))
		fuze = parca("FÜZE", 26, Rect2(18, 104, 34, 16), Vector2(35, 104))
		kopru = parca("KÖPRÜ", 38, Rect2(54, 94, 58, 26), Vector2(178, 116))
	kilit = {kopru: [top]}
	gerek = {"yelpaze": top, "bomba": top, "fuze": fuze, "ates": kopru}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.2, "tekrar": 3}, "bomba": {"sayi": 3},
		"fuze": {"sayi": 3}, "ates": {"sayi": 6, "ara": 8}}
	yardimci = "drone"
	saldiri_1 = ["yelpaze", "fuze", "bomba", "ates", "hucum"]
	saldiri_2 = ["yelpaze", "hucum", "fuze", "cagir", "ates", "bomba"]
	# sit on the river, not on a floor below
	if dunya and dunya.nehir:
		global_position.y = dunya.nehir.y + SU_ALT


## The arena is the water right of the landing: at its leftmost (the end of
## a charge) the bow just rides over the edge of the landing.
func _arena(lock: float) -> void:
	x_min = lock + 258.0
	x_max = lock + 334.0


func _landed() -> void:
	super._landed()
	if dunya.nehir:
		pos.y = dunya.nehir.y + SU_ALT
		floor_y = pos.y
