## Boss of level 9, "YÖRÜNGE LAZERİ" (art: araclar/grafik/patronlar_v2.py with
## props of "Sideview Sci-Fi" by ansimuz, CC0): the station's great gun.
## Sweeps the deck with its defence beams (high: lie down; low: jump), drops
## hull plates from above, launches fighters and fires fans from its lens.
## 12.25: TARAMA (the lens beam sweeps down to the deck: run in under it) and
## YÖRÜNGE (a sight follows you, locks, and the beam falls from orbit).
## Destroy the UPPER and LOWER BATTERIES (AKÜ); then the LENS can be broken.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "YÖRÜNGE LAZERİ"
	son = true
	puan = 25000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/yorunge_lazeri",
		248, 1.0, Vector2(124, 246))
	add_child(serit)
	govde = Rect2(-64, -34, 141, 34)
	gorunur_kutu = Rect2(-119, -121, 236, 116)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 126.0
	var ust: PatronParcasi
	var alt: PatronParcasi
	var odak: PatronParcasi
	ust = parca("ÜST AKÜ", 41, Rect2(69, 129, 26, 30), Vector2(82, 133))
	alt = parca("ALT AKÜ", 41, Rect2(7, 161, 44, 62), Vector2(29, 179))
	odak = parca("ODAK", 60, Rect2(113, 157, 28, 24), Vector2(242, 163))
	kilit = {odak: [ust, alt]}
	gerek = {"yelpaze": odak}
	ayar = {"yelpaze": {"adet": 7, "aci": 0.18, "v": 1.6, "tekrar": 2}, "lazer": {"alcak": false}}
	yagmur_attrs = 2
	yardimci = "drone"
	zincir = {"lazer": "yelpaze"}
	sesi = "lazer_dolum"
	saldiri_1 = ["tarama", "yorunge", "lazer", "yelpaze"]
	saldiri_2 = ["yorunge", "tarama", "lazer", "yelpaze", "yorunge", "cagir"]


const RENK := Color(0.35, 0.85, 1.0)
var namlu_mili := Vector2(173, 162)


## Işın güvertede uzaktan patronun önüne kayar. 12.30: namlu ekseninde (namlu_mili) döner, ışın hep ağzının doğrultusundadır.
func _tarama_yer(h: Hamle, k: float, kal: float) -> void:
	var mil := _kareden(namlu_mili)
	var uc := Vector2(mil.x - (242.0 - namlu_mili.x) - 83.0 / tan(deg_to_rad(lerpf(8.0, 46.0 if varyant == 0 else 49.0, k))), floor_y)
	if serit is IskeletSerit:
		serit.nisan = rad_to_deg(atan2(uc.y - mil.y, mil.x - uc.x))
	var a := nokta(Vector2(242, 163))
	h.isin(a, a + (uc - a).limit_length(430.0), kal, RENK)


func _tarama() -> void:
	match adim:
		0:
			_hazirlan(56, sesi)
			_kalan = t
			# Önce ince çizgi yolun tamamını gösterir; ışın aynı yolu izler.
			hamle(pos, {"gecer": true, "uyari": 9999, "omur": 9999, "is_adi": "tarama", "adim": _tarama_adim})
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.ses("gok_vurus")
				adim = 2
				_tekrar = 118 if varyant != 2 else 96
				t = _tekrar
		2:
			t -= 1
			if t % 12 == 0:
				dunya.salla(3 / 60.0)
			if t <= 0:
				_end_act()


func _tarama_adim(h: Hamle) -> void:
	if adim == 1:
		_tarama_yer(h, 1.0 - float(t) / _kalan, 1.0)
		return
	if adim != 2:
		return
	var k := 1.0 - float(t) / _tekrar
	_tarama_yer(h, k, 6.0 + sin(t * 0.9))
	h.acik(true)
	if t % 3 == 0:
		var uc := h.global_position + Vector2.from_angle(h.rotation) * h.kutu.size.x
		Parcacik.kivilcim(uc, Vector2.UP, 3, Color(0.6, 0.95, 1.0))
		HDIsik.parla(uc, RENK, 1.6, 5, 1.0)


func _yorunge() -> void:
	match adim:
		0:
			_hazirlan(26, sesi)
			_kalan = 4 if phase2() else 3
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				adim = 2
				t = 50
				return
			_vurus()
			# Biçim 1: çift nişan iki yandan gelir; ortada durulur.
			for yan in ([-46.0, 46.0] if varyant == 1 else [0.0]):
				var x := clampf(oyuncu_x() + yan, dunya.cam.x + 14.0, dunya.cam.x + Dunya.VIEW.x - 14.0)
				hamle(Vector2(x, floor_y), {"gecer": true, "uyari": 74, "omur": 90, "adim": _nisan_adim.bind(yan), "ciz": _nisan_ciz})
			_kalan -= 1
			t = 52
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _nisan_adim(h: Hamle, yan: float) -> void:
	if h.yas < 50:
		h.position.x = move_toward(h.position.x, oyuncu_x() + yan, 1.7)
	elif h.yas == 50:
		dunya.ses("bip_kur")
	elif h.yas >= 74:
		var x := h.position.x
		h.isin(Vector2(x, dunya.cam.y - 10.0), Vector2(x, floor_y), 22.0, RENK)
		if h.yas == 74:
			dunya.ses("gok_vurus")
			dunya.salla(8 / 60.0)
			HDIsik.parla(Vector2(x, floor_y - 10.0), RENK, 3.0, 16, 1.8)
			Parcacik.kivilcim(Vector2(x, floor_y), Vector2.UP, 14, Color(0.7, 0.95, 1.0))


func _nisan_ciz(h: Hamle) -> void:
	if h.yas >= 74 or h._son > 0:
		return
	var kilit_ := h.yas >= 50
	var c := Color(1.0, 0.3, 0.25) if kilit_ else Color(1.0, 0.9, 0.35)
	Hamle.goster(h, Hamle.NISAN, Vector2.ZERO, 52.0 - 0.3 * mini(h.yas, 50), 0.0 if kilit_ else h.yas * 0.05, c, 0.4)
	h.draw_line(Vector2(0, -4), Vector2(0, dunya.cam.y - h.global_position.y), Color(c, 0.5 if kilit_ else 0.18), 1.0, true)
