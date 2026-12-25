## Boss of level 5, "BUZUL TANKI" (art: "Sideview Sci-Fi" tank-unit by
## ansimuz, CC0, frost-white): rolls in over the runway. Lobs shells at you,
## fires a freezing beam along the ground (jump it), launches homing rockets
## from its roof pods and calls ice drones. Its CANNON, ROCKET PODS and
## TURRET are destroyed one by one; the turret's armour holds until the
## cannon is gone. 12.26: PARÇALI (a slow ice shell stops over you, blinks and
## bursts downwards: shoot it down or step out from under it).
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
	var top:= parca("TOP", 40, Rect2(167, 138, 60, 14), Vector2(226, 145))
	var fuze:= parca("FÜZE", 34, Rect2(20, 155, 30, 30), Vector2(34, 155))
	var kule:= parca("KULE", 46, Rect2(82, 128, 75, 40), Vector2(112, 133))
	kilit = {kule: [top]}
	gerek = {"bomba": top, "lazer": kule, "fuze": fuze}
	ayar = {"lazer": {"alcak": true}, "bomba": {"sayi": 3}, "fuze": {"sayi": 3}}
	yardimci = "drone"
	zincir = {"bomba": "lazer"}
	gerek["parcali"] = top
	sesi = "lift"
	saldiri_1 = ["parcali", "fuze", "bomba", "lazer"]
	saldiri_2 = ["parcali", "lazer", "fuze", "cagir", "bomba"]


func _parcali() -> void:
	match adim:
		0:
			_hazirlan(42, "lazer_dolum")
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			if t > 0:
				return
			var top: PatronParcasi = gerek["parcali"]
			if _kalan <= 0 or not top.canli():
				_end_act()
				return
			_vurus()
			dunya.ses("cannon")
			dunya.salla(8 / 60.0)
			hamle(_namlu(top), {"resim": Hamle.MERMI_BUZ, "boy": 30.0, "r": 7.0, "ters": true, "gecer": true, "dayanik": 6, "omur": 400,
				"v": Vector2(-2.4 * Ayar.mermi_ayari(), 0), "adim": _parcali_adim, "bitis": _parcali_kir})
			_kalan -= 1
			t = 68 if _kalan > 0 else 100


func _parcali_adim(h: Hamle) -> void:
	if h.dokunus == 0 and (h.global_position.x < oyuncu_x() + 22.0 or h.global_position.x < dunya.cam.x + 40.0):
		h.dokunus = 1
		h.v = Vector2.ZERO
		h.omur = h.yas + 30
		dunya.yonlu_ses("bip_kur", h.global_position.x)
	if h.dokunus == 1:
		h.ofset.x = 1.0 if h.yas & 2 else -1.0
		h.boy = 30.0 + (30 - h.omur + h.yas) * 0.2


func _parcali_kir(h: Hamle) -> void:
	dunya.patlama(h.global_position)
	dunya.ses("explosion")
	if h.dayanik > 0:      # havada vurulan mermi dağılmadan söner
		for i in 7:
			dunya.dusman_mermisi(h.global_position, Vector2.from_angle(PI / 2.0 + (i - 3) * 0.36) * 1.7 * Ayar.mermi_ayari() * 60.0, tur)
