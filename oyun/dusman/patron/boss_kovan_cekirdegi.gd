## Boss of level 20, "KOVAN ÇEKİRDEĞİ" (drawn in patronlar_v35.py): the beating
## heart of the mothership, fed by two nodes. LEFT NODE, RIGHT NODE, then HEART.
## 12.26: KAPAN (two claws race along the floor from both sides and snap shut:
## jump as they meet) and ÇEKİM (a black hole drags you under it, then bursts).
extends VeriPatronu


## v5.43: kullanıcının "kale çekirdeği" kare animasyonu (assets/v543/patron/kale, araclar/grafik/v543/kale.py;
## kutular karenin kendi ölçüsünden). Şeritler: Idle (5), Attack (kol darbesi 8), Charge (çekirdek açılır ve
## şarj olur 8), Hasar (öfke evresi: bekleme yerine 4), Death (10).
const KARE_KLASOR := "res://assets/v543/patron/kale"


func _kur() -> void:
	boss_adi = "KOVAN ÇEKİRDEĞİ"
	son = true
	puan = 24000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = kare_serit_kur(KARE_KLASOR)
	add_child(serit)
	govde = Rect2(-80, -20, 160, 20)
	gorunur_kutu = Rect2(-87, -169, 173, 164)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var kalp: PatronParcasi
	# kale kareleri (200x200, çapa 100,188): kol omuz / pençe ışık küreleri = düğümler (resimdeki sağ kol
	# ekranda SOL: patron oyuncuya dönük, resim aynalanır), kubbenin camı = kalp; namlular küre / kalp merkezi
	# Kolayda uzun son evreyi kısalt, düğüm sırası ve saldırı işaretleri aynı.
	var kolay := Ayar.zorluk == Ayar.KOLAY
	var zor := Ayar.zorluk == Ayar.ZOR
	sol = parca("SOL DÜĞÜM", 44 if zor else (27 if kolay else 47), Rect2(158, 138, 36, 34), Vector2(185, 157))
	sag = parca("SAĞ DÜĞÜM", 44 if zor else (27 if kolay else 47), Rect2(6, 138, 36, 34), Vector2(16, 158))
	kalp = parca("KALP", 70 if zor else (40 if kolay else 72), Rect2(76, 112, 50, 42), Vector2(101, 134))
	kilit = {kalp: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": kalp, "lazer": kalp}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 2}, "fuze": {"sayi": 2 if kolay else 3},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "fuze", "yagmur", "cagir", "yelpaze"]
	saldiri_2 = ["yelpaze", "lazer", "fuze", "yagmur", "ates", "lazer", "cagir"]
	sesi = "bocek_cir"

	# İki kol arası 152 px. Öndeki kol söndüğünde dış kabuk, aynı
	# doğrultudaki açık arka düğümü kapatmamalı. Kalp kilidi korunur.
	isabet_derinligi = gorunur_kutu.size.x
	saldiri_1 = ["kapan", "ates", "cekim", "fuze"]
	saldiri_2 = ["cekim", "kapan", "yelpaze", "yagmur", "lazer"]
	if not zor:
		# Düğümler kapanınca yön değiştirecek boşluk bırak.
		ayar.fuze.merge({"sayi": 2, "bosluk": 96.0, "uyari": 60}, true)
		ayar.yelpaze.merge({"adet": 6, "tekrar": 2}, true)
		ayar.lazer.merge({"uyari": 68, "sure": 20}, true)
		if kolay:
			ayar.yelpaze.tekrar = 1
			ayar.ates.merge({"sayi": 3, "ara": 13}, true)

## v5.43: saldırı -> şerit eşlemesi (yalnız kale karelerinde). Kol darbesi YAĞMUR'a bağlı: kollar kalkar
## (telegraf: yerde kırmızı işaretler, "!"), darbe karesi (5) tam düşüş anına gelir (speed 10 x 5 = 50 kare),
## toz çıkar. ÇEKİRDEK ŞARJI: lazer (uyarı çizgisi + ışın boyunca son parlak kare tutulur), yelpaze ve çağırma.
## Öfke evresinde (< %30) bekleme yerine hasarlı döngü (duman, kıvılcım).
func _play(adi: String, hiz_ := 6, dongu := true) -> void:
	if evre == 1:
		if adi == "Idle" and ofke_evresi():
			adi = "Hasar"
			hiz_ = 9
		elif adi in ["Attack", "Prepare"]:      # 12.25: hazırlıkta başlayan şerit atış anında yeniden başlamaz
			adi = "Attack"
			match act:
				"yagmur", "kapan":
					hiz_ = 10
					dongu = false
				"lazer":
					adi = "Charge"
					hiz_ = 10
					dongu = false
				"yelpaze":
					adi = "Charge"
					hiz_ = 5
					dongu = false
				"cagir", "cekim", "kukre":
					adi = "Charge"
					hiz_ = 5
					dongu = false
				_:
					adi = "Hasar" if ofke_evresi() else "Idle"    # ates / fuze: düğümler ateş eder, kale yerinde
					hiz_ = 8
					dongu = true
	super._play(adi, hiz_, dongu)


## v5.43: ölüm şeridi (10 kare) patlama zincirine yayılır: 10 kare x 10 = 100 kare (zincir ~115 kare).
func _start_death() -> void:
	super._start_death()
	_play("Death", 10, false)


func _kapan() -> void:
	match adim:
		0:
			_hazirlan(50, sesi)
			_kalan = 2 if phase2() else 1
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("slam")
			dunya.salla(8 / 60.0)
			var orta := clampf(oyuncu_x(), dunya.cam.x + 62.0, pos.x - 128.0)
			izle(orta, 66, 44.0, Color(0.85, 0.4, 1.0))
			for sag in [false, true]:
				var bas: float = pos.x - 66.0 if sag else dunya.cam.x - 14.0
				hamle(Vector2(bas, floor_y), {"resim": Hamle.KISKAC, "boy": 40.0, "ofset": Vector2(0, -13), "ters": sag, "gecer": true,
					"omur": 104, "kutu": Rect2(-15, -24, 30, 24), "adim": _kiskac_adim.bind(bas, orta + (15.0 if sag else -15.0))})
			adim = 2
			t = 112
		2:
			t -= 1
			if t <= 0:
				_kalan -= 1
				if _kalan > 0:
					_hazirlan(26)
					return
				_end_act()


## Kıskaç 66 karede ortaya varır, kapanır, sonra çıktığı yere döner.
func _kiskac_adim(h: Hamle, bas: float, son_: float) -> void:
	if h.yas <= 66:
		h.global_position.x = lerpf(bas, son_, pow(h.yas / 66.0, 1.4))
		if h.yas % 6 == 0:
			Parcacik.kivilcim(Vector2(h.global_position.x, floor_y), Vector2.UP, 2, Color(0.85, 0.5, 1.0))
		if h.yas == 66 and not h.ters:
			dunya.ses("slam")
			dunya.salla(12 / 60.0)
			HDIsik.parla(Vector2(son_, floor_y - 10.0), Color(0.8, 0.4, 1.0), 2.4, 14, 1.5)
			Parcacik.kivilcim(Vector2(son_ + 15.0, floor_y - 12.0), Vector2.UP, 14, Color(0.95, 0.7, 1.0))
	elif h.yas > 76:
		h.global_position.x = lerpf(son_, bas, (h.yas - 76) / 28.0)


func _cekim() -> void:
	match adim:
		0:
			_hazirlan(48, "lazer_dolum")
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("zihin_dalga")
			hamle(nokta(Vector2(101, 134)), {"gecer": true, "omur": 210, "r": 11.0, "adim": _delik_adim.bind(nokta(Vector2(101, 134))),
				"ciz": _delik_ciz, "bitis": _delik_patla, "itme": _delik_itme})
			adim = 2
			t = 235
		2:
			t -= 1
			if t <= 0:
				_end_act()


var _delik := Vector2.INF


func _delik_adim(h: Hamle, bas: Vector2) -> void:
	_delik = bas.lerp(Vector2(dunya.cam.x + 128.0, floor_y - 88.0), smoothstep(0.0, 56.0, h.yas))
	h.global_position = _delik
	# Altına düşen yanar: 40 karede bir dikine şimşek; önce ince çizgi.
	if h.yas > 70 and h.yas % 44 == 0 and h.yas < 190:
		hamle(_delik, {"gecer": true, "uyari": 24, "omur": 34, "adim": _delik_simsek.bind(_delik.x)})


func _delik_simsek(h: Hamle, x: float) -> void:
	h.isin(Vector2(x, _delik.y + 8.0), Vector2(x, floor_y), 1.0 if h.yas < h.uyari else 11.0, Color(0.75, 0.4, 1.0))
	if h.yas == h.uyari:
		dunya.ses("fire_7")


func _delik_itme(x: float) -> float:
	return clampf((_delik.x - x) / 40.0, -1.0, 1.0) * 40.0 if _delik.is_finite() else 0.0


func _delik_ciz(h: Hamle) -> void:
	var k := minf(1.0, h.yas / 50.0) * (1.0 - h._son / 9.0)
	CizHD.bulut(h, Vector2.ZERO, 56.0 * k, Color(0.45, 0.15, 0.8, 0.45))
	Hamle.buyuk(h, preload("res://assets/hd/saldiri/karadelik.png"), Vector2.ZERO, Vector2(0.49, 0.495), Vector2.ONE * k * (0.95 + 0.04 * sin(h.yas * 0.2)), Color.WHITE, h.yas * 0.07)


func _delik_patla(h: Hamle) -> void:
	_delik = Vector2.INF
	dunya.ses("explosion")
	dunya.salla(12 / 60.0)
	HDIsik.parla(h.global_position, Color(0.75, 0.4, 1.0), 3.0, 18, 1.6)
	if evre == 1:
		for i in 9:
			dunya.dusman_mermisi(h.global_position, Vector2.from_angle(i * TAU / 9.0) * 1.5 * Ayar.mermi_ayari() * 60.0, tur)
