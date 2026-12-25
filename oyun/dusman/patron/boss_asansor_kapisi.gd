## Boss of level 19, "ASANSÖR KAPISI" (drawn in patronlar_v35.py): the gate at
## the top of the space elevator, overgrown by the hive. Two turrets guard it;
## 12.25: GEÇİT (walls of light come through the gate: jump the low one, lie
## under the high one) and HALKA (the four seals circle the iris, then fly at you).
## The iris in the middle is a living door. UPPER and LOWER TURRETS, then the IRIS.
extends VeriPatronu


func plaka_tutar(p:Vector2) -> bool:
	return _muhur!=null and _muhur.tutar(p)


func _kur() -> void:
	boss_adi = "KAF KAPISI"        # v4.0: Mount Kaf's gate, the Zümrüdüanka on it
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd; taretler
	# taret_ciz.py ile eklendi); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kaf_kapisi", 216, 1.0, Vector2(105, 215))
	add_child(serit)
	govde = Rect2(-92, -192, 170, 192)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 111.0
	var ust: PatronParcasi
	var alt: PatronParcasi
	var iris: PatronParcasi
	var zorlu := Ayar.zorluk == Ayar.ZOR      # 12.25: kapının yeni saldırıları ZOR savaşı uzatıyordu, can ona göre
	ust = parca("ÜST TARET", 24 if zorlu else 20, Rect2(172, 77, 35, 18), Vector2(206, 85))
	alt = parca("ALT TARET", 24 if zorlu else 20, Rect2(172, 151, 35, 18), Vector2(206, 159))
	iris = parca("İRİS", 36 if zorlu else 30, Rect2(89, 79, 34, 34), Vector2(106, 96))
	kilit = {iris: [ust, alt]}
	gerek = {"ates": ust, "bomba": alt, "lazer": iris, "yelpaze": iris}
	ayar = {"ates": {"sayi": 5, "ara": 8, "hiz": 2}, "bomba": {"sayi": 3}, "lazer": {"alcak": true},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 2
	sesi = "tas_kapi"
	saldiri_1 = ["ates", "gecit", "bomba", "halka"]
	saldiri_2 = ["halka", "gecit", "ates", "lazer"]
	if zorlu:
		# Salvolar arasında iki taretin ortasından geçilebilsin.
		ayar.ates.merge({"sayi": 1, "ara": 24}, true)
		ayar.bomba["sayi"] = 1
		# Üst taret ile alt topun atışları arasına iniş aralığı koy.
		saldiri_1 = ["gecit", "ates", "bomba", "ates"]
		saldiri_2 = ["halka", "gecit", "ates", "lazer"]
		ayar.yelpaze.merge({"adet": 3, "tekrar": 1}, true)
		ayar.lazer.merge({"uyari": 56, "sure": 24}, true)
	else:
		# İris açıldığında çağrılan spor ile ışın aynı kaçış yolunu kapatmasın.
		# Alçak yerçekiminde dönüşe zaman bırak. Üst taretin dördüncü
		# atışı ile alttan gelen ikinci bomba iniş alanını kapatıyordu.
		ayar.ates.merge({"sayi": 3, "ara": 16}, true)
		ayar.bomba["sayi"] = 1
		ayar.lazer.merge({"uyari": 70, "sure": 20}, true)
		ayar.yelpaze["adet"] = 6
	# İki gövdeye kaçış aralığı bırak. Düşen yükleri izleyen salvo kısalır.
	if dunya.oyuncular.size()>1:
		# İki kişi aynı güvenli alanı paylaşırken tavandan ek yük düşmesin.
		saldiri_1 = ["ates","gecit","bomba","lazer"]
		ayar.bomba["sayi"] = 1
		ayar.lazer.merge({"uyari":82,"sure":18},true)
		ayar.ates.merge({"sayi":2,"ara":18},true)
		ayar.yelpaze.merge({"adet":5,"tekrar":1},true)


const YESIL := Color(0.35, 1.0, 0.55)


func _gecit() -> void:
	match adim:
		0:
			_hazirlan(54, sesi)
			_kalan = 3 if phase2() and Ayar.zorluk != Ayar.ZOR else 2
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			dunya.ses("tas_kapi")
			# Alçak duvarın üstünden atlanır, yüksek duvarın altına yatılır.
			HDIsik.parla(nokta(Vector2(106, 140)), YESIL, 3.0, 24, 1.8)
			var x := pos.x - 62.0
			if (_kalan + varyant) % 2 == 0:
				_duvar(x, floor_y, floor_y - 22.0)
			else:
				_duvar(x, floor_y - 19.0, dunya.cam.y - 10.0)
			_kalan -= 1
			t = 96 if _kalan > 0 else 40


func _duvar(x: float, alt: float, ust: float) -> void:
	hamle(Vector2(x, alt), {"gecer": true, "omur": 400, "kutu": Rect2(0, -4, 10, 8), "adim": _duvar_adim.bind(ust - alt), "ciz": _duvar_ciz.bind(ust - alt)})


func _duvar_adim(h: Hamle, boy_: float) -> void:
	var p := h.global_position + Vector2(-1.45 * Ayar.mermi_ayari(), 0)
	h.isin(p, p + Vector2(0, boy_ * minf(1.0, h.yas / 14.0)), 8.0, YESIL)


func _duvar_ciz(h: Hamle, _boy: float) -> void:
	for x in [0.0, h.kutu.size.x]:
		Hamle.goster(h, Hamle.MUHUR, Vector2(x, 0), 15.0, h.yas * 0.12, Color(1, 1, 1, 1.0 - h._son / 8.0))


func _halka() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("lift")
			for i in 3:
				hamle(nokta(Vector2(106, 96 + i * 27)), {"resim": Hamle.MUHUR, "boy": 24.0, "r": 7.0, "gecer": true, "don": 0.1,
					"omur": 420, "adim": _halka_adim.bind(i)})
			adim = 2
			t = 190
		2:
			t -= 1
			if t <= 0:
				_end_act()


## Mühür irisin çevresinde döner; sırası gelince oyuncunun o anki yerine fırlar.
func _halka_adim(h: Hamle, i: int) -> void:
	var cik := 62 + i * (46 if Ayar.zorluk != Ayar.ZOR else 50)
	if h.yas < cik:
		var a := h.yas * 0.055 + i * TAU / 4.0
		var yer := nokta(Vector2(106, 96)) + Vector2.from_angle(a) * 50.0
		h.global_position = h.global_position.lerp(yer, minf(1.0, h.yas / 40.0))
		h.boy = 24.0 + (4.0 if h.yas > cik - 14 else 0.0)
	elif h.yas == cik:
		h.gecer = false
		var o = en_yakin_oyuncu()
		if o:
			h.v = (op(o) + Vector2(0, 4) - h.global_position).normalized() * (1.8 if Ayar.zorluk == Ayar.ZOR else 1.6) * Ayar.mermi_ayari()
		else:
			h.v = Vector2(-2, 0.6)
		dunya.yonlu_ses("enemy_fire", global_position.x)
