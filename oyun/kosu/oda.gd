## RASTGELE KOŞU'nun bir odası: türünün kuralını işletir (baskın dalgaları, süre, karanlık, yıldırımlar, hazine) ve çıkış
## kapısını çizer. Kapı, odadaki düşmanların KOTA kadarı yenilince açılır; koşup geçenin karşısına eksik kalanlar orada çıkar. Dunya bunu SON MEVZİ gibi `mevzi` olarak tutar, her kare `adim()` çağırır. Oda bilgisi Dunya.meydan'dadır.
class_name KosuOda
extends Node2D

const TUR := {        # ad, kart açıklaması, renk, simge
	"normal": ["ÇATIŞMA", "Yolu aç, kapıya ulaş.", Color("9fc3e8"), Hamle.IZ],
	"baskin": ["BASKIN", "Kapılar kapanır. Dalgaları temizle, bir kalp kazan.", Color("ff6a4a"), Hamle.NISAN],
	"hazine": ["HAZİNE", "Az düşman, sandıklar ve kredi. Ender güç çıkar.", Color("ffcf5a"), Hamle.TOHUM],
	"karanlik": ["KARANLIK", "Yalnız çevreni görürsün. Bir kart kesin ender.", Color("9a8cff"), Hamle.GOZ],
	"firtina": ["FIRTINA", "Yıldırımlar herkesi çarpar. Fazladan bir kalp onar.", Color("8fdcff"), Hamle.DIREK],
	"sure": ["YARIŞ", "Kapı açık. Süre dolmadan çıkarsan fazladan güç seçersin.", Color("7ff0c4"), Hamle.KABUK],
	"ara": ["ARA PATRON", "Onu yen, iki kalp onar. Ender güç çıkar.", Color("ff8a5a"), Hamle.KISKAC],
	"buyuk": ["PATRON", "Koşunun son kapısı.", Color("ff4a5a"), Hamle.MAYIN]}
const BIRLIK := [["soldier", 131], ["soldier", 131], ["drone", 0], ["sniper", 1], ["grenade_thrower", 4], ["drone", 1], ["sniper", 2]]
const HABER := 42              # dalgada doğuş uyarısı (kare)
const YILDIRIM := 52           # yıldırım uyarısı
const KOTA := 0.6
const KAPI_SURE := 30 * 60     # kapı en geç bu kadar kare sonra açılır (düşman bir yere sıkışırsa)

var d
var tur := "normal"
var oda := 1
var mola := 0                  # Main'in alt yazısının rengi (>0 yeşil)
var odul := false              # YARIŞ kazanıldı
var kalan := 0                 # YARIŞ süresi (kare)
var dalga := 0
var dalgalar := 0
var kilit := false              # baskında ekran kilitli
var kota := 0                  # kapıyı açan öldürme sayısı
var _kapida := 0               # kapalı kapının önünde geçen kare
var _bitti_baskin := false
var _ekip: Array = []
var _dogacak: Array = []       # [yer, [tür, sayı], kalan kare]
var _sayac := 0
var _bora := []                # [yer, kalan kare]
var _hazine := false
var rng := RandomNumberGenerator.new()


func kur(dunya) -> void:
	d = dunya
	z_index = 1
	tur = d.meydan.tur
	oda = d.meydan.oda
	rng.seed = d.meydan.tohum
	kalan = d.meydan.get("sinir", 0)
	dalgalar = 2 + int(oda >= 5) + int(oda >= 8)


func ufuk(k: float) -> float:
	return lerpf(d.meydan.ufuk[0], d.meydan.ufuk[1], k)


func durum() -> String:
	var ek := ""
	match tur:
		"baskin":
			if kilit:
				ek = "%s %d/%d" % [Dil.cevir("DALGA"), dalga + 1, dalgalar]
		"normal", "karanlik", "firtina":
			ek = "%s %d" % [Dil.cevir("DÜŞMAN"), _eksik()] if _eksik() > 0 else Dil.cevir("KAPI AÇIK")
		"sure":
			ek = Meydan.sure_yazi(maxi(0, kalan)) if kalan > 0 else Dil.cevir("SÜRE DOLDU")
	mola = int(tur == "sure" and kalan > 600 or kota > 0 and _eksik() == 0)
	return "%s %d/%d  •  %s%s" % [Dil.cevir("ODA"), oda, Kosu.ODA_SAYISI, Dil.cevir(TUR[tur][0]), "  •  " + ek if ek != "" else ""]


## true: Dunya bu karede çıkışa bakmaz.
func adim() -> bool:
	d.gucler.adim()
	if d.frame == 2:
		_basla()
	match tur:
		"baskin": _baskin()
		"firtina": _firtina()
		"karanlik":
			if d.frame % 12 == 0:
				_gozler()
		"sure":
			kalan -= 1
			odul = kalan > 0
			if kalan > 0 and kalan <= 300 and kalan % 60 == 0:
				d.ses("bip_kur")
		"hazine":
			if not _hazine and d.oyuncular.any(func(o): return o.canli() and o.global_position.x > d.end_x - 170.0):
				_hazine = true
				_sac()
	_kapi_adim()
	_dogumlar()
	queue_redraw()
	return kilit or _kapida > 0


func _basla() -> void:
	d.hud.add_child(KosuHud.new(d))
	if tur in ["normal", "karanlik", "firtina"]:
		kota = ceili(KOTA * d._yerler.filter(func(y): return not y.tur in Dunya.MEKANIK and not y.tur in Dunya.SAYILMAZ).size())
	if tur == "karanlik":
		_karart()


func _eksik() -> int:
	return maxi(0, kota - d.oldurulen)


## Dövüş bir yerde mi sürüyor (test botu yürümeyi bırakır).
func dovus() -> bool:
	return kilit or _kapida > 0


func _kapi_adim() -> void:
	if _eksik() == 0 or _kapida >= KAPI_SURE:
		if _kapida > 0:
			d.hud.not_goster("KAPI AÇIK")
			d.ses("tas_kapi")
			kota = 0
		_kapida = 0
		return
	if _kapida == 0 and not d.oyuncular.any(func(o): return o.canli() and o.global_position.x > d.end_x - 130.0):
		return
	if _kapida == 0:
		d.hud.not_goster("KAPI KİLİTLİ • %d DÜŞMAN KALDI" % _eksik())
		d.ses("tas_kapi")
	_kapida += 1
	if _kapida % 40 == 1 and _dogacak.size() + _ekip.size() < mini(4, _eksik()):
		_cagir(1, 0)


# ------------------------------------------------------------- baskın ----

func _baskin() -> void:
	if not kilit:
		if not _bitti_baskin and d.cam.x >= d.meydan.arena * 16.0:
			kilit = true
			d.kamera.sinir_x = d.cam.x
			_sayac = 50
			d.hud.not_goster("KAPILAR KAPANDI!")
			d.ses("tas_kapi")
			d.salla(0.2)
		return
	_sayac -= 1
	if _sayac == 0:
		_cagir(2 + oda / 3 + dalga, dalga)
	elif _sayac < 0 and _dogacak.is_empty() and (_ekip.is_empty() or _sayac < -25 * 60):
		dalga += 1
		if dalga >= dalgalar:
			_baskin_bitti()
		else:
			_sayac = 70
			d.hud.not_goster("DALGA %d/%d" % [dalga + 1, dalgalar])


## Uyarı halkası dolan düşmanlar doğar.
func _dogumlar() -> void:
	for i in range(_dogacak.size() - 1, -1, -1):
		var g: Array = _dogacak[i]
		g[2] -= 1
		if g[2] <= 0:
			_dogacak.remove_at(i)
			var e = d.dogur(g[1][0], g[0], g[1][1])
			if e:
				_ekip.append(e)
	_ekip = _ekip.filter(func(e): return is_instance_valid(e) and not e.olu and not e.is_queued_for_deletion())


## Ekranın içine `adet` düşman çağırır; `sert` arttıkça birlik ağırlaşır.
func _cagir(adet: int, sert: int) -> void:
	var yerler := []
	for sx in [398, 28, 330, 100, 260, 170]:
		var x: float = d.cam.x + sx
		var y: float = d.fizik.zemin_y(x, d.cam.y + 40.0)
		if y < d.cam.y + 232.0 and d.fizik.kod_px(Vector2(x, y + 2.0)) != 4 and not _yakin_oyuncu(Vector2(x, y - 15.0)):
			yerler.append(Vector2(x, y - 15.0))
	for i in adet:
		var b: Array = BIRLIK[rng.randi() % mini(BIRLIK.size(), 3 + oda / 2 + sert)].duplicate()
		if yerler.is_empty() and b[0] != "drone":
			b = ["drone", 0]
		var p := Vector2(d.cam.x + rng.randf_range(60.0, 366.0), d.cam.y + 58.0)
		if b[0] != "drone":
			p = yerler[(i + _kapida / 40) % yerler.size()] + Vector2(rng.randf_range(-7.0, 7.0), 0)
			if b[0] == "soldier" and p.x > d.cam.x + 213.0:
				b[1] = 130                                     # sağdakiler sola koşar
		_dogacak.append([p, b, HABER + i * 16])


func _yakin_oyuncu(p: Vector2) -> bool:
	return d.oyuncular.any(func(o): return o.canli() and o.global_position.distance_to(p) < 70.0)


func _baskin_bitti() -> void:
	kilit = false
	_bitti_baskin = true
	d.kamera.sinir_x = INF
	d.hud.not_goster("YOL AÇIK!")
	d.ses("tas_kapi")
	d.puan_ekle(2000)
	for o in d.oyuncular:
		d.gucler.iyi(o)


## Test botu: kilitliyken en yakın düşmana dönüp ateş eder.
func bot(p, en_yakin, t: int) -> int:
	var b := Girdi.ATES if t & 2 else 0
	if en_yakin == null:
		return b
	var fark: Vector2 = en_yakin.global_position - BotOrtak.op(p)
	var yon := Girdi.SAG if fark.x > 0 else Girdi.SOL
	if p.sola == (fark.x > 0) or absf(fark.x) > 190.0 or fark.y < -28.0 and absf(fark.x) > 24.0:
		b |= yon
	if fark.y < -28.0:
		b |= Girdi.YUKARI
	elif fark.y > 10.0 and p.is_on_floor():
		b |= Girdi.ASAGI
	if p.is_on_floor() and t % 70 < 12:
		b |= Girdi.ZIPLA
	return b


# --------------------------------------------- fırtına, karanlık, hazine ----

func _firtina() -> void:
	if d.frame % (150 - 5 * oda) == 60 and not is_instance_valid(d.patron):
		var o = d.oyuncular[rng.randi() % d.oyuncular.size()]
		var x: float = o.global_position.x + o.velocity.x * 0.5 + rng.randf_range(-40.0, 40.0)
		var y: float = d.fizik.zemin_y(x, d.cam.y + 30.0)
		if y < d.cam.y + 236.0:
			_bora.append([Vector2(x, y), YILDIRIM])
	for i in range(_bora.size() - 1, -1, -1):
		_bora[i][1] -= 1
		if _bora[i][1] > 0:
			continue
		var p: Vector2 = _bora.pop_at(i)[0]
		d.gucler._simsek([Vector2(p.x + rng.randf_range(-30, 30), d.cam.y), Vector2(p.x + rng.randf_range(-8, 8), (p.y + d.cam.y) * 0.5), p])
		d.ses("gok_vurus")
		d.gucler.alan(p + Vector2(0, -14), 20.0, 4, 1)
		for o in d.oyuncular:
			if o.canli() and absf(o.global_position.x - p.x) < 16.0 and o.global_position.y > p.y - 60.0 and o.global_position.y < p.y + 12.0:
				o.vur("yildirim")


func _karart() -> void:
	var ton := Color(0.09, 0.1, 0.19)
	if HDIsik.aktif:
		HDIsik.aktif._tema = {"": [ton, Color(0.02, 0.02, 0.06), 0.55]}
	else:
		var m := CanvasModulate.new()
		m.color = ton
		d.add_child(m)
	var kat := CanvasLayer.new()       # arka plan çizimi kendi katmanındadır, ayrıca karartılır
	kat.layer = -7
	var r := ColorRect.new()
	r.color = Color(0.01, 0.01, 0.04, 0.84)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kat.add_child(r)
	d.add_child(kat)
	for o in d.oyuncular:
		_fener(o, Color(1.0, 0.93, 0.8), 2.9, 1.25)


func _fener(n: Node2D, c: Color, boy: float, guc: float) -> void:
	var l := HDIsik._yeni_isik(c, boy, guc)
	l.position = Vector2(0, -18)
	n.add_child(l)


# Karanlıkta düşmanlar kendi solgun ışığıyla seçilir (görünmeyen düşman haksız olurdu).
func _gozler() -> void:
	for e in get_tree().get_nodes_in_group("dusman"):
		if e is Dusman and not e.has_meta("fener") and not e.tur in ["asansor", "bant", "pres"]:
			e.set_meta("fener", true)
			_fener(e, Color(1.0, 0.45, 0.32), 0.55, 0.75)


func _sac() -> void:
	d.hud.not_goster("HAZİNE!")
	d.ses("gorev")
	var p := Vector2(d.end_x - 70.0, d.fizik.zemin_y(d.end_x - 70.0, 0.0) - 20.0)
	for i in 4:
		DusenEsya._dogur(d, DusenEsya.Tur.KREDI, p, (i - 1.5) * 34.0, DusenEsya.KREDI_DEGER, i)
	DusenEsya._dogur(d, DusenEsya.Tur.SAGLIK, p, 8.0, 0, 5)


# -------------------------------------------------------------- çizim ----

func _draw() -> void:
	var t: float = 0.0 if Erisim.sakin() else d.frame / 60.0
	if d.end_x > 0.0 and d.end_x < d.cam.x + 470.0:
		_kapi(Vector2(d.end_x + 14.0, d.fizik.zemin_y(d.end_x + 14.0, 0.0)), t)
	for o in d.oyuncular:
		if o.canli() and d.gucler.kalkan_hazir(o.no):
			var m: Vector2 = o.global_position + Vector2(0, -17)
			for i in 3:
				HudHD.yay(self, m, 21.0, t * 1.4 + i * TAU / 3.0, t * 1.4 + i * TAU / 3.0 + 1.5, Color("9fe6ff", 0.75), 1.1)
	for g in _dogacak:
		if g[2] > HABER:
			continue
		var k: float = 1.0 - float(g[2]) / HABER
		HudHD.yay(self, g[0], 13.0, -PI / 2, -PI / 2 + TAU * k, Color("ff6a4a"), 1.8)
		Hamle.goster(self, Hamle.NISAN, g[0], 24.0 - 6.0 * k, 0.0, Color(1.0, 0.55, 0.4, 0.5 + 0.5 * k))
	for b in _bora:
		Hamle.iz(self, b[0], 32.0, 1.0 - float(b[1]) / YILDIRIM, Color("a9d8ff"))
	if kilit:
		for x in [d.cam.x + 5.0, d.cam.x + Dunya.VIEW.x - 5.0]:
			_perde(x, t)


## Baskında ekranın iki ucunu kapatan enerji perdesi.
func _perde(x: float, t: float) -> void:
	var ust: float = d.cam.y
	CizHD.bulut(self, Vector2(x, ust + 120.0), 70.0, Color(1.0, 0.25, 0.12, 0.16))
	for k in 3:
		var p := PackedVector2Array()
		for i in 25:
			p.append(Vector2(x + sin(i * 0.9 + t * (5.0 + k) + k * 2.0) * (2.6 - k * 0.6), ust + i * 10.0))
		HudHD.cizgi(self, p, [Color(1.0, 0.25, 0.1, 0.35), Color(1.0, 0.5, 0.25, 0.7), Color(1.0, 0.9, 0.75, 0.9)][k], [3.4, 1.4, 0.6][k])


## Çıkış kapısı: iki direk, aralarında odanın renginde ışık.
func _kapi(p: Vector2, t: float) -> void:
	var c: Color = Color("ff5648") if kilit or _eksik() > 0 else Color("7fffc0")
	CizHD.bulut(self, p + Vector2(0, -30), 46.0, Color(c, 0.28))
	for i in 5:
		var x := -11.0 + i * 5.5
		CizHD.isik(self, p + Vector2(x, 0), p + Vector2(x, -54), Color(c, 0.26 + 0.16 * sin(t * 4.0 + i * 1.3)), 1.6)
	for s in [-1.0, 1.0]:
		var u := p + Vector2(s * 18.0, 0)
		HudHD.cokgen(self, PackedVector2Array([u + Vector2(-6, 2), u + Vector2(-4.5, -58), u + Vector2(4.5, -58), u + Vector2(6, 2)]),
			HudHD.METAL[0].lightened(0.12), HudHD.METAL[1], HudHD.KENAR, 0.7)
		CizHD.isik(self, u + Vector2(0, -8), u + Vector2(0, -50), c, 1.3)
	HudHD.cokgen(self, PackedVector2Array([p + Vector2(-26, -58), p + Vector2(-20, -68), p + Vector2(20, -68), p + Vector2(26, -58)]),
		HudHD.METAL[0].lightened(0.2), HudHD.METAL[1], HudHD.KENAR, 0.7)
	var yazi := Dil.cevir("ÇIKIŞ")
	HudHD.yaz(self, yazi, p + Vector2(-HudHD.en(yazi, 9) * 0.5, -60), 9, c.lightened(0.4))
	for i in 2:
		var o := p + Vector2(-5.0 + i * 7.0 + (sin(t * 4.0) * 1.5), -28)
		HudHD.cizgi(self, PackedVector2Array([o + Vector2(-3, -6), o + Vector2(3, 0), o + Vector2(-3, 6)]), Color.WHITE, 1.6)
