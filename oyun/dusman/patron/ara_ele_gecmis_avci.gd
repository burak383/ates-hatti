## Mid-boss of level 18, "ELE GEÇMİŞ AVCI" ("Sideview Sci-Fi" spaceship by
## ansimuz, CC0, hive-violet): a fighter of the orbital fleet, its pilot taken
## by the spores. COCKPIT, GUN, ENGINE.
## 12.25: PERDE (crosses the deck dragging a beam that beats on and off: cross
## while it is off) and SPOR (spores sink, hang over the floor and burst; shoot them).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ELE GEÇMİŞ AVCI"
	puan = 11000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/ele_gecmis_avci", 212, 1.0, Vector2(106, 104))
	add_child(serit)
	govde = Rect2(-92, -40, 184, 80)
	gorunur_kutu = Rect2(-98, -51, 194, 104)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	ucan = true
	ucus_y = -112.0
	hiz = 1.6
	var kok: PatronParcasi
	var top: PatronParcasi
	var motor: PatronParcasi
	kok = parca("KOKPİT", 28, Rect2(117, 72, 38, 24), Vector2(137, 91))
	top = parca("TOP", 27, Rect2(105, 135, 30, 22), Vector2(180, 146))
	motor = parca("MOTOR", 29, Rect2(20, 80, 26, 30), Vector2(23, 95))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	sesi = "jet_gecis"
	suzul = Vector2(46, 15)
	saldiri_1 = ["perde", "spor", "yelpaze", "fuze"]
	saldiri_2 = ["spor", "perde", "dalis", "yelpaze", "perde"]
	if Ayar.zorluk == Ayar.ZOR:
		ayar.dalis.merge({"alt_sinir": 68.0, "uyari": 45}, true)
		ayar.fuze.merge({"bosluk": 78.0, "uyari": 46}, true)
	else:
		ayar.dalis.merge({"alt_sinir": 72.0, "uyari": 48}, true)
		ayar.bomba.sayi = 2
		ayar.fuze.merge({"sayi": 2, "bosluk": 84.0, "uyari": 52}, true)


const MOR := Color(0.75, 0.35, 1.0)
const PERDE_TUR := 78        # ışının vuruşu: 0-29 kapalı (son 16 kare ince çizgi), 30-77 açık


func _perde() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
			var sag: bool = pos.x > (x_min + x_max) / 2.0
			_giris_x = x_max if sag else x_min
			target_x = x_min if sag else x_max
			_tekrar = 1 if varyant == 2 else 0
		1:
			t -= 1
			pos.x = move_toward(pos.x, _giris_x, 2.6)
			pos.y = move_toward(pos.y, floor_y + ucus_y, 2.0)
			facing_left = target_x < _giris_x
			if t <= 0 and absf(pos.x - _giris_x) < 1.0:
				_vurus()
				hamle(pos, {"gecer": true, "uyari": 9999, "omur": 9999, "is_adi": "perde", "adim": _perde_adim})
				adim = 2
				t = 0
		2:
			t += 1
			pos.x = move_toward(pos.x, target_x, 1.25 if not phase2() else 1.5)
			if absf(pos.x - target_x) < 1.0:
				if _tekrar > 0:
					_tekrar = 0
					target_x = _giris_x
					facing_left = target_x < pos.x
					return
				_end_act()


func _perde_adim(h: Hamle) -> void:
	var k := t % PERDE_TUR
	var a := nokta(Vector2(118, 150))
	var acik_ := k >= 30
	h.isin(a, Vector2(a.x, floor_y), 9.0 + sin(t * 0.8) if acik_ else 1.0, MOR)
	h._isin.visible = acik_ or (k >= 14 and Erisim.bit(k, 2) == 0)
	if acik_ != h.has_meta("acik"):
		h.acik(acik_)
		if acik_:
			h.set_meta("acik", true)
			dunya.yonlu_ses("fire_3", a.x)
			_vurus()
		else:
			h.remove_meta("acik")
	if acik_ and k % 4 == 0:
		Parcacik.kivilcim(Vector2(a.x, floor_y), Vector2.UP, 3, Color(0.85, 0.6, 1.0))
		HDIsik.parla(Vector2(a.x, floor_y - 6.0), MOR, 1.5, 6, 1.0)


func _spor() -> void:
	match adim:
		0:
			_hazirlan(34 if Ayar.zorluk == Ayar.ZOR else 44, "gas")
			_kalan = (5 if phase2() else 4) - int(Ayar.zorluk != Ayar.ZOR)
			_tekrar = _kalan
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			var x := clampf(oyuncu_x() + (_kalan - (_tekrar + 1) / 2.0) * 56.0, dunya.cam.x + 14.0, dunya.cam.x + Dunya.VIEW.x - 14.0)
			var bas := nokta(Vector2(118, 150))
			hamle(bas, {"resim": Hamle.SPOR, "boy": 21.0, "r": 6.0, "gecer": true, "don": 0.03, "omur": 230, "dayanik": 2,
				"adim": _spor_adim.bind(bas, x), "bitis": _spor_patla})
			_kalan -= 1
			t = 14


## Salınarak iner, yere yakın asılı kalır, şişer ve patlar.
func _spor_adim(h: Hamle, bas: Vector2, x: float) -> void:
	var k := smoothstep(0.0, 90.0, h.yas)
	h.global_position = Vector2(lerpf(bas.x, x, k) + sin(h.yas * 0.06) * 10.0, minf(floor_y - 15.0, bas.y + h.yas * 0.62))
	if h.yas > h.omur - 40:
		h.boy = 21.0 + (h.yas - h.omur + 40) * 0.2 + (2.0 if Erisim.bit(h.yas, 2) == 1 else 0.0)


func _spor_patla(h: Hamle) -> void:
	Parcacik.kor(h.global_position, 12, Color(0.65, 1.0, 0.4))
	dunya.ses("acid")
	if h.dayanik <= 0:
		return
	for a in [0.0, -PI / 4.0, -PI * 0.75, PI]:
		dunya.dusman_mermisi(h.global_position, Vector2.from_angle(a) * 1.2 * Ayar.mermi_ayari() * 60.0, tur)
