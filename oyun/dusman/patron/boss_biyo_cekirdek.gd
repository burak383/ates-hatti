## Boss of level 7, "BİYO-ÇEKİRDEK" (art: araclar/grafik/patronlar_v2.py with
## the cloning tubes of "Warped Sci-Fi Lab" by ansimuz, CC0): the thing Demir
## Zihin grows in the lab, a heart of biomass in a vat between two cloning
## tubes. Drips acid from the pipes above (red marks), spits fans from its
## eye, calls wasps and sweeps a green beam (high: lie down; low: jump).
## 12.25: NEFES (cells breathed out, held in the air, sucked back into the heart)
## and HÜCRE (big cells bouncing out of the tubes; can be shot).
## Break the LEFT and RIGHT TUBES; then the HEART's glass gives way.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "BİYO-ÇEKİRDEK"
	son = true
	puan = 20000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/biyo_cekirdek",
		192, 1.0, Vector2(96, 190))
	add_child(serit)
	govde = Rect2(-88, -20, 176, 20)
	gorunur_kutu = Rect2(-85, -184, 170, 182)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 100.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var kalp: PatronParcasi
	sol = parca("SOL TÜP", 46, Rect2(33, 110, 28, 34), Vector2(47, 121))
	sag = parca("SAĞ TÜP", 46, Rect2(132, 110, 28, 34), Vector2(146, 121))
	kalp = parca("KALP", 64, Rect2(70, 66, 50, 48), Vector2(95, 91))
	kilit = {kalp: [sol, sag]}
	gerek = {"yelpaze": kalp}
	ayar = {"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	yardimci = "drone"
	sesi = "biyo_nabiz"
	saldiri_1 = ["nefes", "hucre", "yagmur", "cagir"]
	saldiri_2 = ["hucre", "nefes", "lazer", "yagmur", "nefes"]


func _nefes() -> void:
	match adim:
		0:
			_hazirlan(44, sesi)
			_kalan = 2 if phase2() else 1
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("biyo_nabiz")
			var kalp := nokta(Vector2(95, 91))
			var o = en_yakin_oyuncu()
			var ana: float = (op(o) - kalp).angle() if o else PI
			var n := 7
			for i in n:
				# Uzak ve yakın halka sırayla dizilir; ikinci nefes boşluklara gelir.
				var hiz0 := 8.6 if (i + varyant) % 2 == 0 else 5.6
				var yon := Vector2.from_angle(ana + (i - (n - 1) / 2.0 + 1.2 + 0.5 * (_kalan - 1)) * 0.22)
				hamle(kalp, {"resim": Hamle.HUCRE, "boy": 15.0, "gecer": true, "don": 0.07, "adim": _soluk.bind(yon * hiz0)})
			_kalan -= 1
			t = 70
			if _kalan <= 0:
				adim = 2
				t = 130
		2:
			t -= 1
			if t <= 0:
				_end_act()


## Hücre yavaşlayıp havada asılı kalır, titrer, sonra kalbe geri çekilir.
func _soluk(h: Hamle, v0: Vector2) -> void:
	if h.yas <= 60:
		h.v = v0 * (1.0 - h.yas / 60.0)
	elif h.yas <= 88:
		h.v = Vector2.ZERO
		h.boy = 15.0 + 2.5 * sin(h.yas * 0.8)
	else:
		var d := nokta(Vector2(95, 91)) - h.global_position
		h.v = d.normalized() * minf(3.0, (h.yas - 88) * 0.08) * Ayar.mermi_ayari()
		if d.length() < 14.0:
			h.bit()


func _hucre() -> void:
	match adim:
		0:
			_hazirlan(34)
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			dunya.ses("acid")
			var tup: PatronParcasi = parcalar[_kalan % 2]
			var yuksek := (_kalan + varyant) % 2 == 0      # yüksek seken altından geçilir, alçağın üstünden atlanır
			hamle(_namlu(tup), {"resim": Hamle.HUCRE, "boy": 27.0, "r": 9.0, "g": 0.13, "don": -0.05, "omur": 480,
				"v": Vector2(-1.2 if yuksek else -1.6, -2.4), "sek": 4.5 if yuksek else 2.6, "dayanik": 5, "bitis": _hucre_patla})
			_kalan -= 1
			t = 56 if _kalan > 0 else 100


func _hucre_patla(h: Hamle) -> void:
	dunya.ses("acid")
	Parcacik.kor(h.global_position, 12, Color(0.6, 1.0, 0.3))
