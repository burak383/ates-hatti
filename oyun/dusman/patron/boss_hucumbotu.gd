## v5.3 Boss of level 8 (NEHİR GEÇİDİ), "ZIRHLI HÜCUMBOTU": General Demirtaş's
## armoured hovercraft, waiting above the waterfall (art: araclar/grafik/
## nehir_v53.py). It floats on the river at the right of the arena while the
## players stand on the rocky landing on the left. Fans of shells from its
## twin TURRET, lobbed bombs, homing rockets from its ROCKET POD, aimed bursts
## from the BRIDGE and charges at the landing (hovercraft: it rides up to the
## shore - get back or dash). Drones come to help. The bridge's armour holds
## until the turret is gone. 12.26: TORPİDO (wakes run through the water, then
## torpedoes leap out at the marks on the landing).
extends VeriPatronu

const SU_ALT := 2.0                 # waterline under the skirt


func _kur() -> void:
	boss_adi = "ZIRHLI HÜCUMBOTU"
	son = true
	puan = 16000
	# v5.7: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd/sd_isle.py);
	serit = IskeletSerit.olustur("res://assets/v57/patron/hucumbotu",
		200, 1.0, Vector2(100, 150))
	add_child(serit)
	# the hull above the water stops bullets; shots over it fly on to the weapons
	govde = Rect2(-96, -58, 192, 58)
	gorunur_kutu = Rect2(-95, -108, 191, 116)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "sur"
	sabit_yon = true
	geri_sicra = 0.0
	hiz = 1.3
	lock_screen_x = Dunya.VIEW.x - 118.0
	# boxes and muzzles in the (right-facing) picture
	var top: PatronParcasi
	var fuze: PatronParcasi
	var kopru: PatronParcasi
	top = parca("TARET", 34, Rect2(57, 39, 35, 30), Vector2(82, 43))
	fuze = parca("FÜZE", 26, Rect2(20, 74, 45, 15), Vector2(40, 78))
	kopru = parca("KÖPRÜ", 38, Rect2(85, 76, 53, 16), Vector2(196, 124))
	kilit = {kopru: [top]}
	gerek = {"yelpaze": top, "bomba": top, "fuze": fuze, "ates": kopru}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.2, "tekrar": 3}, "bomba": {"sayi": 3},
		"fuze": {"sayi": 3}, "ates": {"sayi": 6, "ara": 8}}
	yardimci = "drone"
	zincir = {"yelpaze": "hucum"}
	sesi = "warning"
	saldiri_1 = ["torpido", "yelpaze", "fuze", "bomba", "hucum"]
	saldiri_2 = ["yelpaze", "torpido", "hucum", "ates", "cagir", "torpido"]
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


func _torpido() -> void:
	match adim:
		0:
			_hazirlan(38, sesi)
			_kalan = 4 if phase2() else 3
			_tekrar = _kalan
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			dunya.ses("dive")
			var hedef := ekranda_x(oyuncu_x() + (_kalan - (_tekrar + 1) / 2.0) * 44.0)
			var h := hamle(Vector2(pos.x - 92.0, pos.y - 3.0), {"resim": Hamle.TORPIDO, "boy": 30.0, "r": 6.0, "gecer": true, "uyari": 9999, "omur": 400,
				"v": Vector2(-2.2, 0), "ters": true, "adim": _torpido_adim.bind(_kiyi() + 12.0, hedef), "ciz": _torpido_ciz.bind(hedef), "bitis": _torpido_patla})
			h.set_meta("hedef", hedef)
			_kalan -= 1
			t = 26 if _kalan > 0 else 120


## Kıyının suya indiği yer.
func _kiyi() -> float:
	var x: float = dunya.cam.x + 90.0
	while x < pos.x - 100.0 and dunya.fizik.zemin_y(x, dunya.cam.y + 60.0) < pos.y - 6.0:
		x += 8.0
	return x


func _torpido_adim(h: Hamle, kiyi: float, hedef: float) -> void:
	if h.dokunus == 0:
		if h.yas % 3 == 0:
			Parcacik.kivilcim(h.global_position + Vector2(6, 0), Vector2(1, -1), 2, Color(0.85, 1.0, 1.0))
		if h.global_position.x <= kiyi:      # sudan fırlar
			h.dokunus = 1
			var yer: float = dunya.fizik.zemin_y(hedef, dunya.cam.y + 60.0)
			h.g = 0.15
			h.v = Vector2((hedef - h.global_position.x) / 58.0, (yer - 6.0 - h.global_position.y) / 58.0 - 0.075 * 58.0)
			h.gecer = false
			h.acik(true)
			h.set_meta("yer", yer)
			dunya.yonlu_ses("su_fiskirma", h.global_position.x)
	else:
		h.aci = h.v.angle()


func _torpido_ciz(h: Hamle, hedef: float) -> void:
	if h._son > 0:
		return
	if h.dokunus == 0:
		for i in 5:
			h.draw_line(Vector2(i * 9.0, 0), Vector2(i * 9.0 + 6.0, sin(h.yas * 0.4 + i) * 2.0), Color(0.9, 1.0, 1.0, 0.85 - i * 0.15), 2.4 - i * 0.3, true)
		return
	Hamle.iz(h, Vector2(hedef, float(h.get_meta("yer"))) - h.global_position, 24.0, clampf(h.yas / 90.0, 0.2, 1.0), Color(1.0, 0.5, 0.3))
	Hamle.goster(h, h.resim, Vector2.ZERO, h.boy, h.aci)


func _torpido_patla(h: Hamle) -> void:
	dunya.patlama(h.global_position + Vector2(0, -4))
	dunya.ses("explosion")
	dunya.salla(6 / 60.0)
	darbe(h.global_position, Rect2(-14, -18, 28, 24))
