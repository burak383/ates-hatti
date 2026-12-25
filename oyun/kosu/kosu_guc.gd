## RASTGELE KOŞU: alınmış güçler ve etkileri. Dunya.gucler bu nesneyi tutar (öteki modlarda null), oyun kodu yalnız
## aşağıdaki kancaları çağırır: hasar, vurdu, sekti (Mermi), mermi, isi_carpani, isindi (Tabanca), sogudu, dusman_oldu
## (Dunya, Dusman), dogdu, vuruldu, atildi, cift_zipla, dipcik, sekdi (Oyuncu). Sayılar burada, adlar gucler.gd'de.
## Rastgele seçimler odanın tohumlu üretecinden gelir.
class_name KosuGuc
extends RefCounted

const KALP := [6, 4, 3]            # kolay, normal, zor
const DON_SURE := 80

var al := [{}, {}]                 # oyuncu başına güç -> kat
var kalp := [99, 99]               # odadan odaya taşınan kalp
var av := [0, 0]                   # CAN AVCISI sayacı
var d                              # Dunya
var rng := RandomNumberGenerator.new()
var _s := [{}, {}]                 # odalık sayaçlar
var _is: Array = []                # [kare, Callable]: zincirler art arda, iç içe çağrı olmadan


func oda_basla(dunya, tohum: int) -> void:
	d = dunya
	rng.seed = tohum
	_s = [{}, {}]
	_is.clear()


func kat(no: int, id: String) -> int:
	return al[no - 1].get(id, 0)


func takimi(no: int, t: int) -> bool:
	return KosuGucler.kat(al[no - 1], t) >= KosuGucler.TAKIM_KAT


func kalp_ust(no: int) -> int:
	return 1 if Ayar.tek_vurus else int(KALP[Ayar.zorluk]) + kat(no, "levha")


func iyi(o, n := 1) -> void:
	if not o.canli() or o.can.kalan >= o.can.en_cok:
		return
	o.can.kalan = mini(o.can.en_cok, o.can.kalan + n)
	d.yazi("+%d KALP" % n, o.global_position + Vector2(0, -48), Color("ff8a8a"))
	d.ses("power_up")


## Odanın her karesi (KosuOda.adim).
func adim() -> void:
	for i in range(_is.size() - 1, -1, -1):
		if d.frame >= _is[i][0]:
			_is.pop_at(i)[1].call()
	for o in d.oyuncular:
		if not o.canli():
			continue
		var s: Dictionary = _s[o.no - 1]
		if o.is_on_floor():
			s.cift = false
		if kat(o.no, "kalkan") > 0 and not s.get("kalkan_hazir", false):
			s.kalkan = s.get("kalkan", 0) + 1
			if s.kalkan >= (26 - 6 * kat(o.no, "kalkan")) * 60:
				s.kalkan_hazir = true
				d.ses("vent")
		if kat(o.no, "goz") > 0 and d.frame % 300 == 150:
			var h = yakin_hedef(o.global_position + Vector2(0, -16), 230.0)
			if h:
				yildirim(h, o.no, 4)


func kalkan_hazir(no: int) -> bool:
	return _s[no - 1].get("kalkan_hazir", false)


# ------------------------------------------------------------- oyuncu ----

func dogdu(o) -> void:
	o.can.kur(kalp_ust(o.no))
	o.can.kalan = clampi(kalp[o.no - 1], 1, o.can.en_cok)
	if kat(o.no, "dron") > 0 and o.dron == null:
		o.dron_al.call_deferred()


## Oyuncu vurulmak üzere. true: vuruş sayılmaz.
func vuruldu(o, cukur: bool) -> bool:
	var s: Dictionary = _s[o.no - 1]
	if not cukur and kalkan_hazir(o.no):
		s.kalkan_hazir = false
		s.kalkan = 0
		o.koruma = 1.0
		d.ses("hit")
		_halka(o.global_position + Vector2(0, -16), 34.0, Color("9fe6ff"))
		return true
	if kat(o.no, "ayaz") > 0:
		var p: Vector2 = o.global_position + Vector2(0, -16)
		var r := 70.0 + 30.0 * kat(o.no, "ayaz")
		_halka(p, r, Color("9fdcff"))
		mermi_sil(p, r)
		alan(p, r, 0, o.no, null, func(e): dondur(e, o.no))
	if o.can.kalan <= 1:
		kalp[o.no - 1] = 2                       # ortağı kaldırırsa bu kadarla döner
		if kat(o.no, "sans") > 0:
			al[o.no - 1].erase("sans")
			o.can.kalan = 3
			d.yazi("İKİNCİ ŞANS!", o.global_position + Vector2(0, -56), Color("ffd35a"))
			_halka(o.global_position + Vector2(0, -16), 90.0, Color("ffd35a"))
			mermi_sil(o.global_position, 400.0)
	return false


func cift_zipla(o) -> bool:
	var s: Dictionary = _s[o.no - 1]
	if kat(o.no, "cift") == 0 or s.get("cift", false):
		return false
	s.cift = true
	Parcacik.kivilcim(o.global_position, Vector2.DOWN, 6, Color("9ff5d4"))
	return true


## Atılmanın her karesi; durum değiştiyse son kare.
func atildi(o) -> void:
	var g: Dictionary = al[o.no - 1]
	var s: Dictionary = _s[o.no - 1]
	s.atil = d.frame
	if g.has("iz") and o.dm.kare % 4 == 1 and o.is_on_floor():
		var iz := AlevIzi.new()
		iz.guc = self
		iz.no = o.no
		iz.kalan = 90 + 50 * g.iz
		iz.position = o.global_position
		d.efektler.add_child(iz)
	if g.has("golge"):
		var gecilen: Array = s.get("golge", [])
		alan(o.global_position + Vector2(0, -14), 12.0, 0, o.no, null, func(e):
			if not e.get_instance_id() in gecilen:
				gecilen.append(e.get_instance_id())
				vur(e, 2 + 2 * g.golge, o.no)
				Parcacik.kivilcim(e.global_position, Vector2.UP, 6, Color("c9a2ff")))
		s.golge = gecilen
	if o.dm.ad == "atil":
		return
	s.golge = []
	if g.has("cevik"):
		o.atil_bekleme *= pow(0.5, g.cevik)
	if g.has("akim"):
		s.akim = true
		Parcacik.kivilcim(o.global_position + Vector2(0, -18), Vector2.UP, 4, Color("b79bff"))


## Yakın saldırı: önündeki mermiler geri döner. `tek`: yakında vurulacak düşman yok.
func dipcik(o, bas: Vector2, yon: Vector2, tek: bool) -> bool:
	var k := kat(o.no, "dipcik")
	var s: Dictionary = _s[o.no - 1]
	if k == 0 or d.frame - s.get("dipcik", -99) < 27:
		return false
	var n := 0
	for m in d.get_tree().get_nodes_in_group("dusman_mermisi"):
		var fark: Vector2 = m.global_position - bas
		if fark.length() > 40.0 + 12.0 * k or fark.dot(yon) < -10.0 or m.is_queued_for_deletion():
			continue
		m.queue_free()
		_ek(o, m.global_position, yon.rotated(randf_range(-0.12, 0.12)), Silahlar.al(Silahlar.NORMAL), 2 + 2 * k)
		n += 1
	if n == 0:
		return false
	s.dipcik = d.frame
	if tek:
		o.dipcik_son = d.frame
	d.ses("punch")
	d.yazi("SEKTİ!", bas + Vector2(0, -28), Color("9af0ff"))
	return true


## Atılırken mermi sekti (Oyuncu._sektir): `m` geri giden mermi.
func sekdi(o, m: Mermi) -> void:
	for i in 2 * kat(o.no, "ayna"):
		_ek(o, m.position, m.hiz.rotated((0.22 + 0.2 * (i / 2)) * (1 if i % 2 == 0 else -1)), m.veri, m.hasar)


# --------------------------------------------------------------- silah ----

func isi_carpani(o) -> float:
	return pow(0.75, kat(o.no, "sogutucu"))


func isindi(o) -> void:
	var p := kat(o.no, "pencere")
	if p > 0:
		o.tabanca.pencere += Vector2(-0.05, 0.08) * p
	var k := kat(o.no, "dalga")
	if k > 0:
		var m: Vector2 = o.global_position + Vector2(0, -16)
		var r := 62.0 + 20.0 * k
		_halka(m, r, Color("ff8a3c"))
		mermi_sil(m, r)
		alan(m, r, 1 + 2 * k, o.no, null, func(e): tutustur(e, o.no))
		d.ses("explosion")
		d.salla(0.12)


func sogudu(o) -> void:
	var m: Vector2 = o.global_position + Vector2(0, -16)
	var s: Dictionary = _s[o.no - 1]
	var p := kat(o.no, "pencere")
	if p > 0:
		_halka(m, 70.0 + 30.0 * p, Color("ffcf6a"))
		alan(m, 70.0 + 30.0 * p, 2 * p, o.no)
	if kat(o.no, "kivilcim") > 0 and d.frame - s.get("kivilcim", -9999) >= 720 and o.can.kalan < o.can.en_cok:
		s.kivilcim = d.frame
		iyi(o)
	if kat(o.no, "sifir") > 0:
		_halka(m, 240.0, Color("9fdcff"))
		alan(d.cam + Dunya.VIEW * 0.5, 250.0, 0, o.no, null, func(e): dondur(e, o.no))
	if takimi(o.no, KosuGucler.ISI):
		o.tabanca.asiri_guc(4.0)


## Namludan yeni mermi çıktı (`i`: bu atıştaki sırası).
func mermi(o, m: Mermi, i: int) -> void:
	var g: Dictionary = al[o.no - 1]
	var s: Dictionary = _s[o.no - 1]
	s.mermi = s.get("mermi", 0) + 1
	m.set_meta("sira", s.mermi)
	if g.has("patlak") and s.mermi % (12 - 2 * g.patlak) == 0:
		m.set_meta("patlak", true)
		m.modulate = Color(1.7, 0.95, 0.5)
		m.scale = Vector2.ONE * 1.4
	if g.has("akilli") and s.mermi % (8 - 2 * g.akilli) == 0 and m.veri.tur == "duz":
		m.veri = _izleyen(m.veri)
		m.modulate = Color(0.8, 1.5, 0.7)
	if i > 0:
		return
	s.atis = s.get("atis", 0) + 1
	if g.has("arka") and s.atis % (4 - g.arka) == 0:
		_ek(o, o.global_position + Vector2(0, -20), -m.hiz, Silahlar.al(Silahlar.NORMAL), m.hasar)
	if g.has("cift_namlu"):
		_ek(o, m.position + m.hiz.normalized().orthogonal() * 7.0, m.hiz, m.veri, m.hasar)
	if s.get("akim", false):
		s.akim = false
		var v := Silahlar.seviyeli(Silahlar.SIMSEK, 1 + g.get("akim", 1))
		_ek(o, m.position, m.hiz, v, v.hasar + 1)
		d.ses(v.ses)


func _ek(o, p: Vector2, yon: Vector2, v: SilahVerisi, hasar_: int) -> Mermi:
	var m := Mermi.new()
	m.position = p
	m.kur(d, o, v, yon, false)
	m.hasar = hasar_
	d.aktorler.add_child.call_deferred(m)
	d.atis += 1
	d.oyuncu_say(o.no, "atis")
	return m


static var _izleyenler := {}

static func _izleyen(v: SilahVerisi) -> SilahVerisi:
	if not _izleyenler.has(v):
		var y: SilahVerisi = v.duplicate()
		y.tur = "gudumlu"
		y.hiz = minf(v.hiz, 270.0)
		_izleyenler[v] = y
	return _izleyenler[v]


# -------------------------------------------------------------- isabet ----

func hasar(m: Mermi, hk) -> int:
	if not m.sahip is Oyuncu:
		return m.hasar
	var o: Oyuncu = m.sahip
	var g: Dictionary = al[o.no - 1]
	var n := m.hasar
	if g.has("kizgin") and o.tabanca.isi >= 50.0:
		n += g.kizgin
	if takimi(o.no, KosuGucler.RUZGAR) and d.frame - _s[o.no - 1].get("atil", -999) < 90:
		n += 1
	if takimi(o.no, KosuGucler.NAMLU) and int(m.get_meta("sira", 1)) % 5 == 0:
		n += 2
	if g.has("kirik") and hk is Dusman and hk.kosu_etki != null and hk.kosu_etki.don > 0:
		n *= 1 + g.kirik
	if g.has("goz3") and rng.randf() < 0.1 * g.goz3:
		n *= 3
		Parcacik.kivilcim(m.global_position, -m.hiz.normalized(), 8, Color("ffe27a"))
	if g.has("nefes") and o.can.kalan == 1:
		n *= 2
	return n


## Mermi zırhsız bir hedefi vurdu. true: mermi sönmez, yoluna gider.
func vurdu(m: Mermi, hk) -> bool:
	if not m.sahip is Oyuncu or not hk is Dusman:
		return false
	var o: Oyuncu = m.sahip
	var g: Dictionary = al[o.no - 1]
	var s: Dictionary = _s[o.no - 1]
	if g.has("kor"):
		tutustur(hk, o.no)
	if g.has("don") and _takilir(hk):
		KosuEtki.al(hk, self, o.no).usut(maxi(2, 7 - g.don - (2 if takimi(o.no, KosuGucler.BUZ) else 0)), DON_SURE)
	if g.has("statik"):
		s.isabet = s.get("isabet", 0) + 1
		if s.isabet >= 15 - 3 * g.statik:
			s.isabet = 0
			yildirim(hk, o.no, 2 + g.statik)
	if m.has_meta("patlak"):
		patlat(m.global_position, 30.0, 1 + g.get("patlak", 1), o.no, hk)
		return false
	if g.has("delici") and not hk.patron and m.veri.tur in ["duz", "gudumlu", "simsek"] and int(m.get_meta("del", 0)) < g.delici:
		m.set_meta("del", int(m.get_meta("del", 0)) + 1)
		m._delinen.append(hk)
		return true
	return false


## Mermi duvara değdi. true: sekti.
func sekti(m: Mermi) -> bool:
	if not m.sahip is Oyuncu or not m.veri.tur in ["duz", "gudumlu"] or int(m.get_meta("sek", 0)) >= kat(m.sahip.no, "sekme"):
		return false
	m.set_meta("sek", int(m.get_meta("sek", 0)) + 1)
	var y := m.hiz.normalized()
	var p := m.global_position
	for i in 12:                                 # temas haberi bir iki kare geç gelir: girdiği yere geri dön
		if d.fizik.kod_px(p) == 0:
			break
		p -= y * 2.0
	var yan: bool = d.fizik.kod_px(p + Vector2(y.x * 5.0, 0)) != 0 and d.fizik.kod_px(p + Vector2(0, y.y * 5.0)) == 0
	var dik := Vector2(-signf(y.x), 0) if yan or absf(y.y) < 0.1 else Vector2(0, -signf(y.y))
	var yeni := y.bounce(dik)
	var h = yakin_hedef(p, 200.0)
	if h and (h.global_position - p).normalized().dot(dik) > 0.05:
		yeni = (h.global_position - p).normalized()
	m.position = p - y * 2.0
	m.hiz = yeni * m.hiz.length()
	m.hedef = null
	Parcacik.kivilcim(p, dik, 4, Color("ffe8a0"))
	return true


func dusman_oldu(e: Dusman) -> void:
	if e.puan <= 0 or e.tur in Dunya.SAYILMAZ:
		return
	var no := clampi(e._son_vuran, 1, d.oyuncular.size())
	var g: Dictionary = al[no - 1]
	var o = d.oyuncular[no - 1]
	var p := e.global_position + Vector2(0, -2)
	var k: KosuEtki = e.kosu_etki
	if k and k.ates > 0 and g.has("son_kor"):
		_sonra(5, func(): patlat(p, 38.0 + 8.0 * g.son_kor, 2 * g.son_kor, no, null, func(h): tutustur(h, no)))
	if k and k.don > 0 and g.has("kirik"):
		d.ses("hit")
		for i in 6:
			_ek(o, p, Vector2.from_angle(i * TAU / 6.0 + 0.3), Silahlar.al(Silahlar.NORMAL), 1 + g.kirik).modulate = Color(0.7, 1.1, 1.8)
	if g.has("zincir"):
		_sonra(3, func(): zincirle(p, no, 1 + g.zincir + int(takimi(no, KosuGucler.SIMSEK)), 2))
	if g.has("avci"):
		av[no - 1] += 1
		if av[no - 1] >= 25 - 5 * g.avci:
			av[no - 1] = 0
			iyi(o)


# ------------------------------------------------------- ortak araçlar ----

func _sonra(kare: int, f: Callable) -> void:
	_is.append([d.frame + kare, f])


## Yakma, dondurma yalnız sıradan, zırhsız düşmana takılır.
func _takilir(e) -> bool:
	return e is Dusman and not e.patron and not e.olu and not e.can.zirhli and not e.tur in Dunya.SAYILMAZ


func tutustur(e, no: int) -> void:
	if e is PatronTemel:
		if d.frame - int(e.get_meta("kosu_kor", -99)) >= 90:
			e.set_meta("kosu_kor", d.frame)
			vur(e, 1, no)
	elif _takilir(e):
		KosuEtki.al(e, self, no).yak(maxi(1, kat(no, "kor")))


func dondur(e, no: int) -> void:
	if _takilir(e):
		KosuEtki.al(e, self, no).dondur(DON_SURE + (36 if takimi(no, KosuGucler.BUZ) else 0))


func yanik_vur(k: KosuEtki) -> void:
	var p := k.e.global_position
	if kat(k.no, "cehennem") > 0:
		alan(p, 34.0, 0, k.no, k.e, func(h):
			if h.kosu_etki == null or h.kosu_etki.ates == 0:
				tutustur(h, k.no))
	vur(k.e, k.ates_kat * (2 if takimi(k.no, KosuGucler.ALEV) else 1), k.no)


## Güçlerin verdiği hasar. Patronda soğutma dalgası gibi tek parçadan koparır, saniyede en çok iki kez.
func vur(e, n: int, no: int) -> void:
	if e is PatronTemel:
		if d.frame - int(e.get_meta("kosu_dalga", -99)) >= 30:
			e.set_meta("kosu_dalga", d.frame)
			e.dalga_vurur()
	elif e is Dusman and n > 0 and e.vurulabilir():
		e._son_vuran = no
		e.vur(n)


func alan(p: Vector2, r: float, n: int, no: int, haric = null, ek := Callable()) -> void:
	for e in d.alan_icindeki_hedefler(p, r):
		if e == haric or not is_instance_valid(e) or not e is Dusman:
			continue
		if n > 0:
			vur(e, n, no)
		if ek.is_valid() and not e.olu:
			ek.call(e)


func patlat(p: Vector2, r: float, n: int, no: int, haric = null, ek := Callable()) -> void:
	d.patlama(p, false)
	d.ses("explosion")
	alan(p, r, n, no, haric, ek)


func yakin_hedef(p: Vector2, menzil: float, haric := []) -> Node2D:
	var en: Node2D = null
	for e in d.get_tree().get_nodes_in_group("hedef"):
		if e is Dusman and not e in haric and e.tur != "flying_capsule" and e.vurulabilir() and e.global_position.distance_to(p) < menzil and d.ekranda(e.global_position, 8.0):
			menzil = e.global_position.distance_to(p)
			en = e
	return en


func yildirim(e, no: int, n: int) -> void:
	var p: Vector2 = e.global_position
	_simsek([Vector2(p.x + rng.randf_range(-26, 26), d.cam.y), p])
	alan(p, 20.0, n, no)
	if takimi(no, KosuGucler.SIMSEK):
		zincirle(p, no, 1, n - 1, [e])


func zincirle(p: Vector2, no: int, adet: int, n: int, haric := []) -> void:
	var yol := [p]
	for i in adet:
		var h = yakin_hedef(yol[-1], 120.0, haric)
		if h == null:
			break
		haric.append(h)
		yol.append(h.global_position)
		vur(h, n, no)
	if yol.size() > 1:
		_simsek(yol)


func _simsek(yol: Array) -> void:
	var z := Mermi.ZincirIz.new()
	z.noktalar = yol
	d.efektler.add_child(z)
	d.ses("zincir")
	HDIsik.parla(yol[-1], Color("b79bff"), 0.9, 12, 0.8)
	Parcacik.kivilcim(yol[-1], Vector2.UP, 6, Color("d9c8ff"))


func mermi_sil(p: Vector2, r: float) -> void:
	for m in d.get_tree().get_nodes_in_group("dusman_mermisi"):
		if m.global_position.distance_to(p) <= r:
			Parcacik.duman(m.global_position, 1, Color(0.7, 0.85, 1.0, 0.5))
			m.queue_free()


func _halka(p: Vector2, r: float, renk: Color) -> void:
	var h := Halka.new()
	h.position = p
	h.r = r
	h.renk = renk
	d.efektler.add_child(h)


## Büyüyüp sönen dalga.
class Halka extends Node2D:
	var r := 60.0
	var renk := Color.WHITE
	var t := 0

	func _ready() -> void:
		Hamle.gorunum(self)

	func _physics_process(_delta: float) -> void:
		t += 1
		queue_redraw()
		if t > 20:
			queue_free()

	func _draw() -> void:
		var k := t / 20.0
		var boy := r * (0.25 + 0.75 * sqrt(k))
		CizHD.bulut(self, Vector2.ZERO, boy, Color(renk, 0.3 * (1.0 - k) * Erisim.isabet_carpan()))
		HudHD.yay(self, Vector2.ZERO, boy, 0, TAU, Color(renk.lightened(0.4), 1.0 - k), 2.4)
		HudHD.yay(self, Vector2.ZERO, boy * 0.86, 0, TAU, Color(renk, (1.0 - k) * 0.6), 1.2)


## ALEVLİ ATILMA'nın yerde yanan parçası.
class AlevIzi extends Node2D:
	var guc: KosuGuc
	var no := 1
	var kalan := 100

	func _ready() -> void:
		Hamle.gorunum(self)

	func _physics_process(_delta: float) -> void:
		kalan -= 1
		if kalan % 15 == 0:
			guc.alan(global_position + Vector2(0, -8), 10.0, 1, no, null, func(e): guc.tutustur(e, no))
		if kalan <= 0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		KosuEtki.alev(self, Vector2.ZERO, 7.0, 0.0 if Erisim.sakin() else kalan * 0.25 + position.x, minf(1.0, kalan / 25.0))
