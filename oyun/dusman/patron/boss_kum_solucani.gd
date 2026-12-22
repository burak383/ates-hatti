## Boss of level 6, "KUM SOLUCANI": a machine worm under the sand of the
## refinery yard (art: araclar/grafik/solucan.py). It swims unseen under the
## floor; sand spurts and a red mark show where it will break out:
##   dalis   leaps out at one end of the yard and arcs right over you into the
##           sand at the other end (stay out from under it, or dash)
##   tukur   rears up out of the sand and spits fans of acid
##   yagmur  thrashes below: pipes and plates rain from the gantries
## Its armoured rings stop bullets; shoot its JAW, then its HEAD (the head's
## armour holds while the jaw is on). It is only out of the sand for a moment.
extends VeriPatronu

const HALKA := 9               # body rings
const ARA := 44.0              # halka aralığı (halka 68 birim: kesik yüzünü komşusu örter). Her görünümde aynı: eşli oyun buna dayanır
const OLCEK := 2.0
const ATLA_SURE := 120         # frames of a leap

var kap: ColorRect             # clips the worm at the sand
var on := "solucan"            # v4.0: the sprites' prefix (Şahmeran: "sahmeran")
var bas: Sprite2D
var halkalar: Array = []
## v12.14: HD evrende (Ayar.evren == 64) Kum Solucanı için yeni HD çizimler.
## [çapa x, çapa y, doku pikseli başına 1x dünya pikseli]. Retro evrenler eski kareleri kullanır.
const HD_DIZIN := "res://assets/hd/%s/%s.png"
const HD := {
	"solucan_bas_0": [64.0, 512.0, 0.0575], "solucan_bas_1": [64.0, 512.0, 0.0575],
	"solucan_bas_2": [64.0, 512.0, 0.0575], "solucan_bas_x": [64.0, 512.0, 0.0575],
	"solucan_govde_0": [294.0, 300.0, 0.058], "solucan_govde_1": [288.0, 296.0, 0.059],
	"solucan_kuyruk": [40.0, 312.0, 0.0425],
	# Şahmeran (bölüm 14, boss_kanal_yiyici.gd aynı kodu "sahmeran" önekiyle kullanır)
	"sahmeran_bas_0": [32.0, 700.0, 0.06], "sahmeran_bas_1": [32.0, 700.0, 0.06],
	"sahmeran_bas_2": [32.0, 700.0, 0.06], "sahmeran_bas_x": [32.0, 700.0, 0.06],
	"sahmeran_govde_0": [276.0, 282.0, 0.0615], "sahmeran_govde_1": [278.0, 280.0, 0.0615],
	"sahmeran_kuyruk": [32.0, 280.0, 0.056]}
var _hd_doku := {}
var _eklemler: Array[Sprite2D] = []
var _son_hd := false
var kuyruk: Sprite2D
var kum: Sprite2D
var iz: Array = []             # the head's path, newest first (points ~2 px apart)
var yon := Vector2.RIGHT       # where the head points
var agiz := 0
var _p0 := Vector2.ZERO        # leap start / rise point
var _p1 := Vector2.ZERO        # leap end
var _kum_t := -1
var _kum_x := 0.0
var cene: PatronParcasi
var kafa: PatronParcasi


func _kur() -> void:
	boss_adi = "KUM SOLUCANI"
	son = true
	puan = 18000
	giris_tur = "yerinde"
	geri_sicra = 0.0
	sabit_yon = true
	govde = Rect2(-8, -44, 120, 84)
	lock_screen_x = Dunya.VIEW.x / 2.0
	# boxes around the head at 2x, for the head facing right
	cene = parca("ÇENE", 28, Rect2(10, 2, 100, 34))
	kafa = parca("BAŞ", 38, Rect2(-6, -48, 120, 84))      # the whole head
	kilit = {kafa: [cene]}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.2, "v": 1.5}}
	yagmur_attrs = 2
	saldiri_1 = ["dalis", "tukur", "dalis", "yagmur"]
	saldiri_2 = ["dalis", "tukur", "dalis", "tukur", "yagmur"]
	kap = ColorRect.new()
	kap.top_level = true
	kap.color = Color(1, 1, 1, 1)
	kap.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(kap)
	# Dalışta iz örnekleri uzaklaşınca eklem, zırhın arkasını kapatır.
	for i in HALKA+1:
		var ek := _spr()
		ek.hide()
		ek.modulate = Color(0.74,0.75,0.83)
		_eklemler.append(ek)
	kum = _spr()
	kuyruk = _spr()
	for i in HALKA:
		halkalar.append(_spr())
	if Ayar.evren == 64:
		kap.move_child(kuyruk, -1)      # kuyruk son halkanın kesik yüzünü örter
	bas = _spr()
	if Ayar.evren != 64:
		kap.move_child(bas, halkalar[0].get_index())      # retro başın kesik boynunu ilk halka örter


func _spr() -> Sprite2D:
	var s := Sprites.make_sprite()
	s.scale = Vector2(OLCEK, OLCEK)
	s.centered = false
	kap.add_child(s)
	return s


func kur() -> void:
	_eski_kur()
	super.kur()
	serit = null
	pos = Vector2((x_min + x_max) / 2.0, floor_y + 90)
	iz = [pos]


# ------------------------------------------------------------- moving --

func _bas_git(p: Vector2) -> void:
	var d := p - pos
	if d.length() > 0.01:
		yon = d.normalized()
	pos = p
	if iz.is_empty():
		iz.push_front(pos)
	while (iz[0] as Vector2).distance_to(pos) >= 2.0:      # hızlı atılışta da iz 2 birim aralıklı: halkalar kopmaz
		iz.push_front((iz[0] as Vector2).move_toward(pos, 2.0))
	var n := int(ARA * (HALKA + 2) / 2.0) + 4
	if iz.size() > n:
		iz.resize(n)


## Point at `mesafe` px back along the path.
func _izde(mesafe: float) -> Vector2:
	var i := int(mesafe / 2.0)
	if iz.is_empty():
		return pos
	return iz[mini(i, iz.size() - 1)]


## i. halkanın merkezi. İlk halka boynun içine yarım adım girer.
func _halka_yeri(i: int) -> Vector2:
	return _izde(ARA * (i + 0.5))


func _gorunur() -> bool:
	if pos.y < floor_y + 6:
		return true
	for i in HALKA:
		if _halka_yeri(i).y < floor_y + 4:
			return true
	return false


func _kum_patlat(x: float) -> void:
	_kum_t = 0
	_kum_x = x


# -------------------------------------------------------------- fight --

func _giris() -> void:
	# rumbling under the yard, then the fight starts
	_giris_x -= 1.0
	if int(_giris_x) % 15 == 0:
		dunya.salla(4 / 60.0)
		dunya.ses("charge")
		_kum_patlat(randf_range(x_min, x_max))
	if _giris_x <= 0:
		_giris_bitti()


func _fight() -> void:
	if warn_t > 0:
		warn_t -= 1
	if act == "rest":
		# swimming under the sand toward the player
		var p = en_yakin_oyuncu()
		var hx: float = op(p).x if p else pos.x
		_bas_git(pos.move_toward(Vector2(clampf(hx, x_min, x_max), floor_y + 90), 2.0))
		t -= 1
		if t <= 0:
			_next_act()
		return
	call("_" + act)


func _dalis() -> void:
	match adim:
		0:
			var p = en_yakin_oyuncu()
			var px: float = op(p).x if p else (x_min + x_max) / 2.0
			var soldan := px > (x_min + x_max) / 2.0
			_p0 = Vector2(x_min - 30 if soldan else x_max + 30, floor_y + 40)
			_p1 = Vector2(x_max + 50 if soldan else x_min - 50, floor_y + 70)
			_bas_git(Vector2(_p0.x, floor_y + 90))
			iz = [pos]
			t = _warn(58)   # v3.7: was 44 - more time to get clear of the landing spot
			_kum_patlat(clampf(_p0.x, x_min - 10, x_max + 10))
			for i in _isaretler.size():
				_isaretler[i].visible = i <= 1 and _isaretler.size() > 1
			_isaretler[0].visible = true
			_isaretler[0].position = Vector2(clampf(_p0.x, dunya.cam.x + 8, dunya.cam.x + Dunya.VIEW.x - 32) - 12, floor_y - 2)
			# v3.0 (retro review O6): where it dives back in is marked too, so a
			# player cornered on that side knows to move away
			if _isaretler.size() > 1:
				_isaretler[1].position = Vector2(clampf(_p1.x, dunya.cam.x + 8, dunya.cam.x + Dunya.VIEW.x - 32) - 12, floor_y - 2)
			adim = 1
		1:
			t -= 1
			_bas_git(pos.move_toward(_p0 + Vector2(0, 0 if t < 12 else 100), 9.0))      # atılmadan hemen önceye kadar kumun altında
			_isaretler[0].modulate.a = 0.4 + 0.6 * float(Erisim.bit(dunya.frame, 2))
			if _isaretler.size() > 1:
				_isaretler[1].modulate.a = _isaretler[0].modulate.a
			if dunya.frame % 4 == 0:
				Parcacik.kor(Vector2(clampf(_p0.x, x_min - 10, x_max + 10), floor_y), 2, Color(0.95, 0.75, 0.45))
			if t <= 0:
				_isaretler[0].visible = false
				adim = 2
				t = 0
				dunya.ses("dive")
				_kum_patlat(_p0.x)
		2:
			t += 1
			var u := float(t) / (ATLA_SURE + (0 if not phase2() else -16))
			var h := 150.0
			var x := lerpf(_p0.x, _p1.x, u)
			var y := lerpf(_p0.y, _p1.y, u) - sin(u * PI) * h
			_bas_git(Vector2(x, y))
			agiz = 1 if u < 0.6 else 2
			if u >= 1.0:
				adim = 3
				if _isaretler.size() > 1:
					_isaretler[1].visible = false
				_kum_patlat(clampf(_p1.x, x_min - 10, x_max + 10))
		3:
			# into the sand, the body following
			_bas_git(pos + yon * 2.6)
			if not _gorunur():
				_bas_git(Vector2(pos.x, floor_y + 90))
				iz = [pos]
				agiz = 0
				_end_act()


func _tukur() -> void:
	match adim:
		0:
			var p = en_yakin_oyuncu()
			var px: float = op(p).x if p else pos.x
			var x := px + (150.0 if px < (x_min + x_max) / 2.0 else -150.0)
			x = clampf(x, x_min + 20, x_max - 20)
			_p0 = Vector2(x, floor_y + 70)
			_bas_git(Vector2(x, floor_y + 90))
			iz = [pos]
			t = _warn(40)
			_kum_patlat(x)
			adim = 1
		1:
			t -= 1
			if t % 10 == 0:
				_kum_patlat(_p0.x)
			if t <= 0:
				adim = 2
				dunya.ses("punch")
				dunya.salla(6 / 60.0)
		2:
			# rearing up out of the sand, head turned to the player
			_bas_git(pos.move_toward(Vector2(_p0.x, floor_y - 80), 3.4))
			yon = Vector2(-0.35 if en_yakin_oyuncu() and en_yakin_oyuncu().global_position.x < pos.x else 0.35, -1).normalized()
			if pos.y <= floor_y - 79:
				adim = 3
				t = 0
				_kalan = (3 if on == "sahmeran" or Ayar.zorluk==Ayar.ZOR else 4) + (1 if phase2() else 0)
		3:
			var p = en_yakin_oyuncu()
			var sola: bool = p != null and op(p).x < pos.x
			yon = yon.lerp(Vector2(-1 if sola else 1, 0.25).normalized(), 0.15)
			agiz = 2 if t % 30 > 10 else 1
			t += 1
			if t % 30 == 12:
				if cene.canli():
					var from := pos + Vector2(yon.x * 40, 10)
					var ana: float = (op(p) + Vector2(0, -10) - from).angle() if p else PI
					var n := int(_a("yelpaze", "adet", 5))
					for i in n:
						var a: float = ana + (i - (n - 1) / 2.0) * 0.2
						var eb = dunya.dusman_mermisi(from, (Vector2.from_angle(a) * 1.5 * Ayar.mermi_ayari()) * 60.0, tur)
					dunya.ses("gas")
				else:
					dunya.ses("punch")
				_kalan -= 1
				if _kalan <= 0:
					adim = 4
		4:
			# down into the sand, the body following it
			_bas_git(pos + Vector2(0, 3.0))
			yon = Vector2(0, 1)
			agiz = 0
			if not _gorunur():
				_bas_git(Vector2(pos.x, floor_y + 90))
				iz = [pos]
				_end_act()


# --------------------------------------------------------- body & hits --

## Boxes of the weapons around the head, turned with it (as squares round
## the turned centre: near enough for bullets).
func kutu_dunya(r: Rect2) -> Rect2:
	var c := r.get_center()
	if yon.x < 0:
		c.y = -c.y
	c = pos + c.rotated(yon.angle())
	var k := (r.size.x + r.size.y) / 2.6
	return Rect2(c - Vector2(k, k) / 2.0, Vector2(k, k))


func dunya_kutu(r: Rect2) -> Rect2:
	return kutu_dunya(r)


func vur(miktar: int, b = null) -> bool:
	if olu or evre != 1:
		return false
	if not _gorunur():
		return false
	for pp in parcalar:
		if pp.canli() and kutu_dunya(kutu[pp]).has_point(b.global_position) and pos.y < floor_y + 10:
			if not _acik(pp):
				Isabet.sekme(dunya)
				return true
			dunya.ses("part_hit")
			if pp.vur(miktar):
				_parca_patladi(pp)
			_hp_topla()
			return true
	for i in HALKA:
		var c := _halka_yeri(i)
		if c.y < floor_y + 4 and c.distance_to(b.global_position) < 30.0:
			Isabet.sekme(dunya)
			return true
	return false


func _dokunur(p) -> bool:
	if evre != 1 or not _gorunur():
		return false
	var pk: Rect2 = p.govde_rect()
	if pos.y < floor_y + 4 and kutu_dunya(govde).grow(-6).intersects(pk):
		return true
	for i in HALKA:
		var c := _halka_yeri(i)
		if c.y < floor_y and Rect2(c - Vector2(22, 22), Vector2(44, 44)).intersects(pk):
			return true
	return false


func _sebep() -> String:
	return "boss_kum_solucani:" + act


func hedef_nokta() -> Vector2:
	var hedef := cene if cene.canli() else kafa
	return kutu_dunya(kutu[hedef]).get_center()


# -------------------------------------------------------------- death --

func _start_death() -> void:
	super._start_death()
	explosions_left = 26
	delay = 8
	pos.y = minf(pos.y, floor_y - 20)


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	if explosions_left > 0:
		delay = _zincir_ara(explosions_left)    # v5.35: sıklaşan zincir
		var c := _izde(ARA * randi_range(0, HALKA))
		if c.y > floor_y:
			c = pos
		dunya.patlama(c + Vector2(randf_range(-16, 16), randf_range(-16, 16)), randi() % 3 == 0)
		if explosions_left % 4 == 0:
			dunya.ses("big_explosion")
		explosions_left -= 1
		dunya.salla(4 / 60.0)
		if explosions_left == 0:
			_son_patlama(pos)    # v5.35: son büyük patlama
			fade = 30
		return
	fade -= 1
	delay = 1
	kap.modulate.a = maxf(0.0, fade / 30.0)
	if fade <= 0:
		visible = false
		evre = 3
		delay = 100


# --------------------------------------------------------------- draw --

func _ciz_patron() -> void:
	sprite.visible = false
	warn.visible = warn_t > 0 and Erisim.bit(warn_t, 2) == 0
	warn.position = Vector2(-8, -90)
	if pos.y > floor_y:
		warn.position.y = floor_y - 60 - pos.y
	# the clip: everything above the sand
	var top: float = dunya.cam.y - 400.0
	kap.position = Vector2(dunya.cam.x - 300.0, top)
	kap.size = Vector2(Dunya.VIEW.x + 600.0, floor_y + (2.0 if Ayar.evren == 64 else 9.0) - top)
	var o := kap.position
	# body: tail first so the head is drawn on top
	_koy(kuyruk, on + "_kuyruk", _izde(ARA * HALKA - 10.0) - o, _halka_yeri(HALKA - 1))
	if on == "sahmeran" and Ayar.evren == 64:      # çizimdeki kuyruk yukarı kıvrık: eksenini gövdeye hizala
		kuyruk.rotation += -0.24 if kuyruk.flip_v else 0.24
	for i in range(HALKA - 1, -1, -1):
		var c := _halka_yeri(i)
		# HD halkalar yolu izleyerek döner; retro halkalar düz kalır.
		_koy(halkalar[i], on + "_govde_%d" % (i & 1), c - o, _izde(ARA * i) if Ayar.evren == 64 and HD.has(on + "_govde_0") else Vector2.ZERO)
		if on == "sahmeran" and Ayar.evren == 64 and i >= HALKA - 3:      # gövde kuyruğa doğru incelir
			halkalar[i].scale *= 0.93 - 0.13 * (i - HALKA + 3)
	var key := on + ("_bas_%d" % agiz if cene.canli() else "_bas_x")
	_hd(bas, key, yon.x < 0 if absf(yon.x) > 0.2 or act != "dalis" else _p1.x < _p0.x)
	bas.position = pos - o
	bas.rotation = yon.angle()
	# Doku, çapa ve ölçek bir arada değişir. Önceki fiziğin pozu karışmasın.
	var hd := Ayar.evren == 64
	for i in _eklemler.size():
		var ek := _eklemler[i]
		if not hd:
			ek.hide()
			continue
		var a := pos if i == 0 else _izde(ARA*i)
		var b := _izde(ARA*(i+1))
		var uzak := a.distance_to(b)
		if uzak < 1.0:
			ek.hide()
			continue
		var ilk := not ek.visible
		_hd(ek,on+"_govde_0",a.x<b.x)
		ek.position = (a+b)*0.5-o
		ek.rotation = (a-b).angle()
		ek.scale = Vector2((uzak+16.0)/ek.texture.get_width(),46.0/ek.texture.get_height())
		if ilk:
			ek.reset_physics_interpolation()
	var gecis := hd != _son_hd
	if gecis:
		_son_hd = hd
		bas.reset_physics_interpolation()
		kuyruk.reset_physics_interpolation()
		for halka in halkalar:
			halka.reset_physics_interpolation()
	# sand bursting out
	if _kum_t >= 0:
		if hd and is_instance_valid(Parcacik.aktif):
			kum.hide()
			if _kum_t == 0 or (gecis and _kum_t < 10):
				_kum_hd()
		else:
			Sprites.show(kum, "kum_%d" % mini(3, _kum_t >> 2))
			kum.position = Vector2(_kum_x, floor_y + 9.0) - o
			kum.rotation = 0
			if gecis or _kum_t == 0:
				kum.reset_physics_interpolation()
		_kum_t += 1
		if _kum_t > 20:
			_kum_t = -1
	else:
		kum.visible = false
	for pp in parcalar:
		pp.position = kutu_dunya(kutu[pp]).get_center() - global_position
		pp.tick(dunya, global_position)
		pp.gizle_parlama()
	# v5.32: kısmi, sönümlü parlama (Isabet)
	bas.modulate = Isabet.parlama_rengi(maxi(_parla + 1 if _parla > 0 else 0, maxi(cene.flash, kafa.flash)))


func _koy(s: Sprite2D, key: String, p: Vector2, arka: Vector2) -> void:
	_hd(s, key)
	s.position = p
	if arka != Vector2.ZERO:
		s.rotation = (p + kap.position - arka).angle()
		if Ayar.evren == 64 and key.begins_with("sahmeran_govde"):      # kesik yüz kuyruğa baksın, arkadaki halka örtsün
			s.rotation += PI
		# HD dokuda ışık hep üstten kalsın: sola dönen parçayı dikeyde çevir.
		if HD.has(key) and Ayar.evren == 64 and cos(s.rotation) < 0.0:
			var t: Texture2D = s.texture
			s.flip_v = true
			s.offset.y = HD[key][1] - t.get_height()
	else:
		s.rotation = 0.0


# HD dokuyu aynı dünya boyutunda ve aynı dönüş noktasıyla göster.
func _hd(s: Sprite2D, key: String, ters := false) -> void:
	if Ayar.evren != 64 or not HD.has(key):
		s.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		s.scale = Vector2(OLCEK, OLCEK)
		Sprites.show(s, key, false, ters)
		return
	var t: Texture2D = _hd_doku.get(key)
	if t == null:
		t = load(HD_DIZIN % [on, key])
		_hd_doku[key] = t
	var c: Array = HD[key]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.material = null
	s.texture = t
	s.region_enabled = false
	s.visible = true
	s.flip_h = false
	s.flip_v = ters
	s.offset = Vector2(-c[0], c[1] - t.get_height() if ters else -c[1])
	s.scale = Vector2.ONE * OLCEK * c[2]


# Sabit açılar ve ömürler oyun simülasyonunun rastgele sayı dizisini değiştirmez.
func _kum_hd() -> void:
	var merkez := Vector2(_kum_x, floor_y - 1.0)
	var renk := Color("7fd1c3") if on == "sahmeran" else Color("efb36b")
	var n := 3 if Erisim.sakin() else 9
	for i in n:
		var u := 2.0 * i / float(n - 1) - 1.0
		var p := merkez + Vector2(10.0 * u, 0)
		var v := Vector2(u * 1.65, -1.7 - float((i * 5) % 7) * 0.26)
		Parcacik.aktif._ekle(p, v, 15 + i % 6, renk, 3, 1.4 + (i % 3) * 0.5)
		if i % 2 == 0:
			Parcacik.aktif._ekle(p, v * 0.28, 21, Color(renk, 0.48), 2, 5.5)
