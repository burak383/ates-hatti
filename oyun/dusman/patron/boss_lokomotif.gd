## Boss of level 8, "LOKOMOTİF" (art: araclar/grafik/patronlar_v2.py): the
## armoured engine hauling the rocket to the launch base, fought from the
## flatcar behind it. Its roof TURRET fires bursts and fans, the SMOKESTACK
## lobs burning shells, the SEARCHLIGHT sweeps a beam (jump it) and hot coal
## rains from the tender. 12.25: RAY (it whistles, backs off and rams half the
## flatcar: get to the far end) and KÖMÜR (burning coal rolls out of the stack). With the turret and the light gone, the EYE on its
## boiler is open to fire.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "LOKOMOTİF"
	son = true
	puan = 22000
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = IskeletSerit.olustur("res://assets/v57/patron/lokomotif", 220, 1.0, Vector2(110, 210))
	add_child(serit)
	govde = Rect2(-100, -48, 200, 48)
	gorunur_kutu = Rect2(-102, -118, 203, 113)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "sur"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	# 12.30: HD çizimde atışlar çatıdaki taretin namlusundan çıkar
	var taret:= parca("TARET", 34, Rect2(138, 154, 32, 34), Vector2(170, 106))
	var baca:= parca("BACA", 28, Rect2(72, 89, 28, 40), Vector2(86, 91))
	var far:= parca("FAR", 26, Rect2(178, 161, 20, 18), Vector2(198, 170))
	var goz:= parca("GÖZ", 44, Rect2(34, 129, 30, 20), Vector2(56, 137))
	kilit = {goz: [taret, far]}
	gerek = {"ates": taret, "yelpaze": taret, "bomba": baca, "lazer": far}
	ayar = {"ates": {"sayi": 6, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.2, "tekrar": 2},
		"bomba": {"sayi": 3}, "lazer": {"alcak": true}}
	yagmur_attrs = 2
	gerek["komur"] = baca
	temas = {"ray": [2]}
	sesi = "buhar_duduk"
	saldiri_1 = ["ray", "ates", "komur", "lazer"]
	saldiri_2 = ["komur", "ray", "ates", "lazer", "ray"]


const HAMLE_BOYU := 116.0
var _durak := 0.0      # lokomotifin raydaki yeri


func _ray() -> void:
	match adim:
		0:
			_hazirlan(64, sesi)
			_durak = pos.x
			_tekrar = 1 if varyant == 2 else 0
			# Ezilecek bölüm yanar; solu güvenlidir.
			var bas := _durak - HAMLE_BOYU - 104.0
			for i in 4:
				hamle(Vector2(bas + 14.0 + i * 30.0, floor_y), {"gecer": true, "uyari": 9999, "omur": t + 16, "ciz": _ray_iz.bind(float(t))})
		1:
			t -= 1
			_play("Walk", 3)
			pos.x = move_toward(pos.x, _durak + 26.0, 0.6)
			if t % 9 == 0:
				Parcacik.duman(nokta(Vector2(86, 88)), 3)
				dunya.salla(2 / 60.0)
			if t <= 0:
				_vurus()
				dunya.ses("jet_gecis")
				adim = 2
		2:
			_play("Attack", 6)
			pos.x = move_toward(pos.x, _durak - HAMLE_BOYU, 3.6)
			if dunya.frame % 3 == 0:
				Parcacik.kivilcim(Vector2(pos.x - 60.0 + 40.0 * (dunya.frame % 4), floor_y - 2.0), Vector2(1, -0.4), 3, Color(1.0, 0.75, 0.3))
			if pos.x <= _durak - HAMLE_BOYU:
				dunya.salla(14 / 60.0)
				dunya.ses("slam")
				adim = 3
				t = 26
		3:
			t -= 1
			if t <= 0:
				_play("Walk", 5)
				pos.x = move_toward(pos.x, _durak, 1.5)
				if absf(pos.x - _durak) < 1.0:
					pos.x = _durak
					if _tekrar > 0:       # biçim 2: geri çekilir, bir daha gelir
						_tekrar = 0
						_hazirlan(40, sesi)
						return
					_end_act()


func _ray_iz(h: Hamle, sure: float) -> void:
	Hamle.iz(h, Vector2.ZERO, 26.0, clampf(h.yas / sure, 0.0, 1.0), Color(1.0, 0.35, 0.2))


func _komur() -> void:
	var baca: PatronParcasi = gerek["komur"]
	match adim:
		0:
			_hazirlan(34)
			_kalan = 5 if phase2() else 4
		1:
			t -= 1
			if t > 0:
				return
			if not baca.canli() or _kalan <= 0:
				_end_act()
				return
			_vurus()
			dunya.ses("cannon")
			Parcacik.duman(_namlu(baca), 3)
			hamle(_namlu(baca), {"resim": Hamle.KOMUR, "boy": 21.0, "r": 7.0, "g": 0.13, "don": -0.16, "omur": 420,
				"v": Vector2(-2.3 - 0.35 * (_kalan % 3), -3.0), "sek": 1.5, "adim": _komur_adim.bind(1.3 + 0.35 * ((_kalan + varyant) % 3))})
			_kalan -= 1
			t = 34


## Kömür düşünce yavaşlar, küçük sekmelerle yuvarlanır.
func _komur_adim(h: Hamle, yer_hizi: float) -> void:
	if h.dokunus >= 1:
		h.v.x = -yer_hizi * Ayar.mermi_ayari()
	if h.yas % 5 == 0:
		Parcacik.kor(h.global_position, 1)
