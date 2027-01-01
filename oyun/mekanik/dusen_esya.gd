## v5.43: DÜŞEN EŞYALAR. Gerçek düşmanlar (asker, nişancı, dron...) ve ara patronlar ölünce
## sağlık kutusu, altın kredi ve (yalnız ara patrondan) ekstra can kaskı bırakır. Eşya küçük bir
## sıçramayla fırlar, yere çarpıp seker, parıldar, 8 sn sonra kaybolur (son 2 sn yanıp söner;
## ışık hassasiyeti açıkken yavaşça solar). Çukura düşmez (zemine çarpar); ekran dışına düşerse
## sessizce yok olur. Alan ilk dokunan oyuncuya verir.
##
## Merkez: Dusman._can_bitti (normal düşman) ve PatronTemel._start_death (ara patronun ölümü; patron
## canı Can.bitti'den geçmez) -> DusenEsya.dusur(düşman). Taret, arka plan topçusu ve patron
## parçaları (PatronParcasi, Dusman değil) hiçbir şey bırakmaz. Test botunda hiç düşmez
## (DusenEsya.etkin, Main kapatır); meydan okumada hiç düşmez; sağlık TEK VURUŞ'ta da düşmez.
## Kareler araclar/grafik/v543/esya_bitis.py ile üretilir (esya_saglik_, esya_kask_, esya_kredi_).
## `--dusme-test`: ihtimaller çok yüksek (ekran görüntüsü için).
class_name DusenEsya
extends Node2D

enum Tur { SAGLIK, KREDI, KASK }
const HD_RESIM := preload("res://assets/hd/esya.webp")      # çanta, kask, kredi (araclar/grafik/hd_oto/esya.py)

## Düşman türleri: yalnız bunlar (normal düşman) eşya bırakır.
const NORMAL_TUR := ["soldier", "sniper", "sandbag_sniper", "grenade_thrower", "drone", "orumcek_bot",
	"uzayli", "yaratik"]
const SAGLIK_SANS := 0.03
const KREDI_SANS := 0.10
const KASK_SANS := 0.25               # yalnız ara patron
const ARA_KREDI_MIN := 3
const ARA_KREDI_MAX := 5
const KREDI_DEGER := 5                # normal düşmanın bıraktığı altın
const ARA_KREDI_DEGER := 10           # ara patronun saçtığı altın
## Zorluk çarpanı: KOLAY, NORMAL, ZOR (Ayar.zorluk sırası).
const ZORLUK_CARPAN := [1.5, 1.0, 0.6]
const OMUR := 8.0
const YANIP_SON := 2.0
const SINIR := 14                     # sahnede aynı anda en çok eşya
const BOLUM_SINIRI := 30              # bir bölümde normal düşmandan en çok eşya (kapı çiftliği olmasın)
const KARE_ADIM := 10                 # parıltı karesi başına fizik karesi (döngü 40 kare)
const YER_R := 9.0                    # merkezden tabana
const YERCEKIMI := 520.0
const SEKME := 0.45
const ESYA_YETENEK := ["y_miknatis", "y_tilsim"]      # DENE koşusunda görülsün diye eşya düşer
const MIKNATIS := 96.0                # MIKNATIS yeteneğinin menzili
const TOPLAMA_GECIKME := 18           # fırlayış bitmeden alınmasın (kare)

## Test botu için Main kapatır (bot düzeni bozulmasın).
static var etkin := true
## --dusme-test: ihtimaller çok yüksek, zorluk çarpanı yok.
static var test_modu := false
## v5.53: --dusme-sim (yalnız test botu): eşya doğmaz, botun oyunu değişmez; düşecek olanlar
## yalnızca sayılır (sim_say: kredi, sağlık, kask) ve denge raporuna yazılır.
static var sim_modu := false
static var sim_say := {"kredi": 0, "saglik": 0, "kask": 0}
## Kendi üreteci: oyunun tohumlu rastgeleliğini (tekrar oynatma testleri) etkilemesin.
static var _rng := RandomNumberGenerator.new()

var tur: int = Tur.KREDI
var deger := 0
var dunya
var _v := Vector2.ZERO
var _t := 0
var _yerde := false
var _sekme := 0
var _alindi := false
var _toplama: Area2D


## Düşman öldüğünde bir kez çağrılır (Dusman._can_bitti). Kararı ve doğurmayı burada verir.
static func dusur(e) -> void:
	if (not etkin and not sim_modu) or e.dunya == null or not is_instance_valid(e.dunya):
		return
	var d = e.dunya
	if e.has_meta("dusurdu"):
		return                                     # bir düşman iki kez bırakmaz
	e.set_meta("dusurdu", true)
	if not d.meydan.is_empty() and not Magaza.deneme in ESYA_YETENEK:
		return                                     # meydan okuma: hiçbir şey düşmez
	var ara: bool = e is PatronTemel and e.tur.begins_with("ara_")
	if not ara and not (e.tur in NORMAL_TUR):
		return                                     # taret, topçu, patron parçası, süs...
	if e.patron and not ara:
		return
	if not d.ekranda(e.global_position, 24.0):
		return
	var say: int = int(d.get_meta("dusen_say", 0))
	var p: Vector2 = e.global_position + Vector2(0, -22 if ara else -12)
	if ara:
		if Magaza.etkin or sim_modu:
			var n := _rng.randi_range(ARA_KREDI_MIN, ARA_KREDI_MAX)
			for i in n:
				var gecikme := i
				var kac := (float(i) - float(n - 1) / 2.0) * 34.0
				_dogur(d, Tur.KREDI, p, kac + _rng.randf_range(-6.0, 6.0), ARA_KREDI_DEGER, gecikme)
		if _sans(KASK_SANS):
			_dogur(d, Tur.KASK, p, _rng.randf_range(-20.0, 20.0), 0, 0)
		return
	if say >= BOLUM_SINIRI:
		return
	var verdi := false
	if not Ayar.tek_vurus and _sans(SAGLIK_SANS):
		_dogur(d, Tur.SAGLIK, p, _rng.randf_range(-30.0, 30.0), 0, 0)
		verdi = true
	if (Magaza.etkin or sim_modu) and _sans(KREDI_SANS):
		_dogur(d, Tur.KREDI, p, _rng.randf_range(-30.0, 30.0), KREDI_DEGER, 0)
		verdi = true
	if verdi:
		d.set_meta("dusen_say", say + 1)


## Zorluk çarpanlı ihtimal (test modunda neredeyse kesin).
static func _sans(taban: float) -> bool:
	if test_modu or Magaza.deneme != "":
		return _rng.randf() < (0.9 if test_modu else 0.5)
	if Magaza.var_mi("tilsim"):
		taban *= 2.0
	var c: float = float(ZORLUK_CARPAN[clampi(Ayar.zorluk, 0, 2)])
	return _rng.randf() < taban * c


## --dusme-test: oyuncunun yanına sağlık / kredi / kask doğurur (düşman öldürmeden ekran görüntüsü).
static func test_yerlestir(d) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(1.5).timeout
	if not is_instance_valid(d) or d.oyuncular.is_empty():
		return
	var o = d.oyuncular[0]
	var sira := [Tur.SAGLIK, Tur.KREDI, Tur.KREDI, Tur.KASK, Tur.KREDI]
	for i in sira.size():
		var p: Vector2 = o.global_position + Vector2(44.0 + 22.0 * i, -26.0)
		_dogur(d, sira[i], p, 12.0 + 4.0 * i, KREDI_DEGER if sira[i] == Tur.KREDI else 0, 0)


static func _dogur(d, t: int, p: Vector2, vx: float, deger_: int, gecikme: int) -> void:
	if sim_modu:
		match t:
			Tur.KREDI: sim_say["kredi"] += deger_
			Tur.SAGLIK: sim_say["saglik"] += 1
			Tur.KASK: sim_say["kask"] += 1
		return
	if d.get_tree().get_nodes_in_group("dusen_esya").size() >= SINIR:
		return
	var o := DusenEsya.new()
	o.tur = t
	o.deger = deger_
	o.dunya = d
	o.position = p
	o._v = Vector2(vx, -150.0 - _rng.randf_range(0.0, 40.0) - gecikme * 6.0)
	# fizik sorguları sırasında (öldüren isabetin içinden) çağrılır
	d.aktorler.add_child.call_deferred(o)


func _ready() -> void:
	add_to_group("dusen_esya")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 5
	_toplama = Kutular.alan(Rect2(-11, -11, 22, 22), Katman.TOPLANIR, [])
	_toplama.set_meta("toplanir", self)
	add_child(_toplama)


func _physics_process(delta: float) -> void:
	_t += 1
	if float(_t) / 60.0 >= OMUR:
		queue_free()
		return
	_adim(delta)
	# ekranın solunda kalan (kamera ileri kayar) ya da dibe düşen eşya sessizce kaybolur
	if global_position.y > dunya.cam.y + Dunya.VIEW.y + 24.0 or global_position.x < dunya.cam.x - 20.0:
		queue_free()
		return
	queue_redraw()


func _adim(delta: float) -> void:
	if _t >= TOPLAMA_GECIKME and Magaza.var_mi("miknatis"):
		for o in dunya.oyuncular:
			var hedef: Vector2 = o.global_position + Vector2(0, -18)
			if o.canli() and global_position.distance_to(hedef) < MIKNATIS:
				global_position = global_position.move_toward(hedef, 210.0 * delta)
				_yerde = false
				_v = Vector2.ZERO
				return
	if _yerde:
		return
	_v.y += YERCEKIMI * delta
	var yeni := position + _v * delta
	# yan duvar: yatay hız söner
	if absf(_v.x) > 1.0:
		var yon := signf(_v.x)
		var kx := floori(yeni.x + yon * 8.0) >> 4
		var ky := floori(position.y) >> 4
		if dunya.fizik.kati_mi(kx, ky):
			_v.x = -_v.x * 0.3
			yeni.x = position.x
	_v.x = move_toward(_v.x, 0.0, 30.0 * delta)
	if _v.y > 0.0:
		var zy := _zemin(yeni.x, position.y)
		if zy < INF and yeni.y + YER_R >= zy and position.y + YER_R - zy < 14.0:
			yeni.y = zy - YER_R
			_v.y = -_v.y * SEKME
			_v.x *= 0.6
			_sekme += 1
			if _sekme >= 3 or absf(_v.y) < 40.0:
				_v = Vector2.ZERO
				_yerde = true
	position = yeni


## Ayağın altındaki yüzey (zemin ya da nehir suyu); çukurdaysa INF (eşya düşer, ekran dışında yok olur).
func _zemin(x: float, y: float) -> float:
	var zy: float = dunya.fizik.zemin_y(x, y)
	if dunya.nehir and dunya.nehir.su_var(x):
		zy = minf(zy, dunya.nehir.y - 2.0)
		if y + YER_R < zy - 40.0:
			return INF
	return zy


## Oyuncu değince (Oyuncu._isabetleri_denetle) çağrılır.
func al(o) -> void:
	if _alindi or _t < TOPLAMA_GECIKME or not o.canli():
		return
	_alindi = true
	var yp: Vector2 = o.global_position + Vector2(0, -48)
	match tur:
		Tur.SAGLIK:
			if o.can.kalan < o.can.en_cok:
				o.can.kalan += 1
				dunya.yazi(Dil.cevir("+1 KALP"), yp, Color("ff8a8a"))
			else:
				dunya.puan_ekle(500)         # kalpler tam: yerine puan
				dunya.yazi("+500", yp, Color("ffe060"))
			Ses.play("power_up")
		Tur.KREDI:
			Ayar.kredi += deger
			if Skor.etkin:
				Ayar.kaydet()                # test koşularında kalıcı kayda yazılmaz
			dunya.yazi(Dil.cevir("+%d KREDİ") % deger, yp, Color("ffd24a"))
			Ses.play("gorev", 1.9)           # kısa "madeni para" tınısı
		Tur.KASK:
			o.canlar += 1
			dunya.yazi("+1 CAN", yp, Color("7dff8a"))
			Ses.play("extra_life")
			if dunya.hud:
				dunya.hud.canlar_parlasin()
	dunya.kivilcim(global_position, Color("fff2a0"))
	queue_free()


func _draw() -> void:
	var kalan := OMUR - float(_t) / 60.0
	var alfa := 1.0
	if kalan < YANIP_SON:
		if Erisim.yumusak() or Erisim.flas_kademe() > 0:
			alfa = lerpf(0.15, 1.0, kalan / YANIP_SON)         # yavaş solma
		elif (int(kalan * 60.0) >> 3) & 1:
			alfa = 0.2                                          # sert yanıp sönme (~3,75 Hz)
	if HDIsik.hd():
		var t := float(_t) * 0.05
		CizHD.bulut(self, Vector2.ZERO, 15.0 + 1.5 * sin(t * 2.0), Color(Color("ffc24a") if tur != Tur.SAGLIK else Color("ff8f86"), 0.34 * alfa))
		var en := maxf(0.28, absf(cos(t))) if tur == Tur.KREDI and not Erisim.sakin() else 1.0      # kredi kendi çevresinde döner
		draw_texture_rect_region(HD_RESIM, Rect2(-10.0 * en, -10.4, 20.0 * en, 20), Rect2([Tur.SAGLIK, Tur.KASK, Tur.KREDI].find(tur) * 320, 0, 320, 320), Color(1, 1, 1, alfa))
		return
	var ad: String = ["saglik", "kredi", "kask"][tur]
	var k := (_t / KARE_ADIM) % 4
	if not Sprites.ust_ciz(self, "esya_%s_%d" % [ad, k], Vector2.ZERO, Color(1, 1, 1, alfa)):
		draw_circle(Vector2.ZERO, 6.0, Color(1, 0.85, 0.2, alfa))
