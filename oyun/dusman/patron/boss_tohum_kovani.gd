## Boss of level 11, "TOHUM KOVANI" (drawn in araclar/grafik/patronlar_v35.py):
## the first seed pod of the hive, crashed in the forest. Its shell has cracked
## open; the core grows wasps and pours spore rain. Break the LEFT and RIGHT
## SHELL; then the CORE lies bare.
## 12.26: FİLİZ (seeds sprout into thorn plants: shoot them down) and SÜRÜ (a
## swarm hunts you across the arena until it is shot apart).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "TOHUM KOVANI"
	son = true
	puan = 20000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/tohum_kovani",
		176, 1.0, Vector2(88, 175))
	add_child(serit)
	govde = Rect2(-80, -20, 160, 20)
	gorunur_kutu = Rect2(-84, -169, 166, 166)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 100.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var cek: PatronParcasi
	sol = parca("SOL KABUK", 44, Rect2(14, 23, 58, 60), Vector2(42, 43))
	sag = parca("SAĞ KABUK", 44, Rect2(108, 23, 58, 60), Vector2(138, 43))
	cek = parca("ÇEKİRDEK", 66, Rect2(70, 59, 38, 32), Vector2(89, 75))
	kilit = {cek: [sol, sag]}
	gerek = {"yelpaze": cek, "ates": sol, "bomba": sag}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.24, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 3, "ara": 12, "hiz": 1},
		"bomba": {"sayi": 2}}
	yagmur_attrs = 3
	sesi = "bocek_cir"
	saldiri_1 = ["filiz", "ates", "suru", "bomba"]
	saldiri_2 = ["suru", "filiz", "yelpaze", "yagmur", "filiz"]


func _filiz() -> void:
	match adim:
		0:
			_hazirlan(36, sesi)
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
			dunya.ses("creature_jump")
			var bas := nokta(Vector2(90, 126))
			var hedef := clampf(oyuncu_x() + (_kalan - (_tekrar + 1) / 2.0) * 58.0, dunya.cam.x + 18.0, pos.x - 104.0)
			hamle(bas, {"resim": Hamle.TOHUM, "boy": 18.0, "r": 5.0, "g": 0.13, "sek": 0.0, "yonlu": true, "omur": 330, "dayanik": 5,
				"v": Vector2((hedef - bas.x) / 54.0, (floor_y - 5.0 - bas.y) / 54.0 - 0.065 * 54.0), "adim": _filiz_adim, "bitis": _filiz_kir})
			_kalan -= 1
			t = 18 if _kalan > 0 else 90


## Düşen tohum bir saniyede dikenli bitkiye dönüşür; 5 mermide kırılır.
func _filiz_adim(h: Hamle) -> void:
	if h.dokunus == 0:
		return
	if h.dokunus == 1:
		h.dokunus = 2
		h.yonlu = false
		h.aci = 0.0
		h.v = Vector2.ZERO
		h.gecer = true
		h.resim = Hamle.DIKEN
		h.global_position.y = floor_y
		h.set_meta("kare", h.yas)
		Parcacik.duman(h.global_position, 1)
	var k := smoothstep(0.0, 62.0, h.yas - int(h.get_meta("kare")))
	h.boy = 8.0 + 42.0 * k
	h.ofset = Vector2(0, -h.boy * 0.47)
	h.kutu_ver(Rect2(-3.0 - 7.0 * k, -h.boy * 0.86, 6.0 + 14.0 * k, h.boy * 0.86))
	Kutular.boyutla(h.hedef_kutu, Rect2(-14, -h.boy, 28, h.boy))


func _filiz_kir(h: Hamle) -> void:
	Parcacik.parca(h.global_position + Vector2(0, -16), Vector2.UP, 8, Parcacik.PALET_ASKER, 0.9)


func _suru() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("bocek_cir")
			for i in (2 if phase2() and Ayar.zorluk != Ayar.KOLAY else 1):
				hamle(nokta(Vector2(42 + i * 96, 43)), {"gecer": true, "r": 9.0, "omur": 270, "dayanik": 9, "v": Vector2(-1.0, -1.4),
					"adim": _suru_adim, "ciz": _suru_ciz, "bitis": _suru_dagil})
			adim = 2
			t = 210
		2:
			t -= 1
			if t <= 0:
				_end_act()


## Sürü ağır döner: yön değiştirerek ya da vurarak kurtulunur.
func _suru_adim(h: Hamle) -> void:
	var o = dunya.en_yakin_oyuncu(h.global_position)
	if o:
		h.v += (op(o) - h.global_position).normalized() * 0.042
	h.v = h.v.limit_length(1.35 * Ayar.mermi_ayari())
	if h.yas % 40 == 0:
		dunya.yonlu_ses("bocek_cir", h.global_position.x)


func _suru_ciz(h: Hamle) -> void:
	var n := 3 + ceili(h.dayanik * 0.7)
	for i in n:
		var a := h.yas * (0.11 + 0.013 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4
		var p := Vector2(cos(a) * (6.0 + (i * 5) % 11), sin(a * 1.3) * (4.0 + (i * 7) % 9)) * (1.0 + h._son * 0.4)
		Hamle.goster(h, Hamle.ARI, p, 13.0, 0.0 if h.v.x >= 0.0 else PI, Color(1, 1, 1, 1.0 - h._son / 9.0), 1.0 if h.v.x >= 0.0 else -1.0)


func _suru_dagil(h: Hamle) -> void:
	Parcacik.kor(h.global_position, 14, Color(1.0, 0.75, 0.3))
	dunya.ses("enemy_down_organic")
