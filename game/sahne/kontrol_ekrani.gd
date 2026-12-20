## v3.6: the screen before the game starts: which button does what (one
## player, or both players side by side), while the first level loads in
## the background (a bar fills). Then "START'A BAS": the player says go.
class_name KontrolEkrani
extends Node2D

signal bitti

const W := Level.VIEW.x
const H := Level.VIEW.y
const ORTA := Level.VIEW.x / 2.0
const SARI := Color("fff2a0")
const SOLUK := Color("d6cdee")

var input_source: Callable
var iki := false               # two players
var yukle_yolu := ""           # the level scene to load meanwhile ("" = none)
var t := 0
var _onceki := -1
var _hazir := false
var _cubuk: Node2D
var _bas: Yazi
var _yuzde := 0.0

## [what, player 1 keys, player 2 keys, gamepad]; keys: "<", ">", "^", "v"
## are arrows, anything else is printed on the key; gamepad: TusIpucu {jump}... marks (v5.56, controller glyphs)
const SATIRLAR := [
	["HAREKET", ["<", ">", "^", "v"], ["J", "L", "I", "K"], "{yon}"],
	["ZIPLA", ["Z"], ["U"], "{jump}"],
	["ATEŞ", ["X"], ["O"], "{fire}"],
	["TURBO ATEŞ", ["V"], ["Y"], "{turbo}"],
	["ATIL (KAÇ)", ["C"], ["P"], "{dash}"],
	["YERE YAT", ["v"], ["K"], "{asagi}"],
	["MERDİVEN", ["^", "v"], ["I", "K"], "{yukari} / {asagi}"],
	["DURAKLAT", ["ENTER"], ["7"], "{start}"],
]


## v5.53: dokunmatik: [ne, düğme]
const DOKUNMATIK_SATIRLAR := [
	["HAREKET", "JOYSTICK"],
	["ZIPLA", "ZIPLA"],
	["ATEŞ", "ATEŞ"],
	["ATIL (KAÇ)", "ATIL"],
	["YERE YAT", "JOYSTICK AŞAĞI"],
	["MERDİVEN", "JOYSTICK YUKARI / AŞAĞI"],
	["SİLAH DEĞİŞTİR", "SİLAH"],
	["DURAKLAT", "DURAKLAT"],
]


## A key on the keyboard: a bevelled cap with a letter or an arrow.
class Tus extends Node2D:
	var harf := "Z"
	var gen := 11.0

	func _draw() -> void:
		var r := Rect2(0, 0, gen, 14)
		# a dark key with a light rim; the letter is drawn over it in white
		draw_rect(r.grow(1), Color(0.03, 0.01, 0.06))
		draw_rect(r, Color(0.62, 0.58, 0.76))
		draw_rect(Rect2(1, 1, gen - 2, 11), Color(0.2, 0.15, 0.32))
		draw_rect(Rect2(1, 1, gen - 2, 1), Color(0.34, 0.28, 0.5))
		var k := Color(0.95, 0.93, 1.0)
		var m := Vector2(floorf(gen / 2.0), 6)
		match harf:
			"<":
				draw_colored_polygon(PackedVector2Array([m + Vector2(-3, 0), m + Vector2(2, -3), m + Vector2(2, 3)]), k)
			">":
				draw_colored_polygon(PackedVector2Array([m + Vector2(3, 0), m + Vector2(-2, -3), m + Vector2(-2, 3)]), k)
			"^":
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3), m + Vector2(-3, 2), m + Vector2(3, 2)]), k)
			"v":
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, 3), m + Vector2(-3, -2), m + Vector2(3, -2)]), k)


class Cubuk extends Node2D:
	var oran := 0.0
	var gen := 220.0

	func _draw() -> void:
		draw_rect(Rect2(-1, -1, gen + 2, 7), Color(0.03, 0.01, 0.06))
		draw_rect(Rect2(0, 0, gen, 5), Color(0.16, 0.1, 0.24))
		var w := roundf(gen * clampf(oran, 0.0, 1.0))
		if w > 0:
			draw_rect(Rect2(0, 0, w, 5), Color("e09a30"))
			draw_rect(Rect2(0, 0, w, 1), Color("ffe08a"))
			draw_rect(Rect2(0, 4, w, 1), Color("a05a20"))
		for i in range(1, 20):
			draw_rect(Rect2(roundf(gen * i / 20.0), 1, 1, 3), Color(0, 0, 0, 0.25))


func _ready() -> void:
	var gok := ColorRect.new()
	gok.color = Color(0.04, 0.02, 0.09)
	gok.size = Vector2(W, H)
	add_child(gok)
	for l in [["gok", 0], ["daglar", 118], ["tepeler", 150]]:
		var s := Sprite2D.new()
		s.texture = load("res://assets/bg/%s.png" % l[0])
		s.centered = false
		s.position = Vector2(0, l[1])
		s.modulate = Color(0.45, 0.4, 0.55)
		add_child(s)
	var baslik := _yazi("KONTROLLER", Vector2(ORTA, 6), SARI, true)
	baslik.golge = true
	var gen := 410.0 if iki else 330.0
	var kutu := BaslikEkrani.Kutu.new()
	kutu.boyut = Vector2(gen, 154)
	kutu.position = Vector2(floorf(ORTA - gen / 2.0), 30)
	add_child(kutu)
	var x0 := kutu.position.x
	# columns: what | keyboard (1P) | keyboard (2P) | gamepad
	var c_ne := x0 + 12
	var c_k1 := x0 + (124 if Dil.dokunmatik else 104)
	var c_k2 := x0 + 184
	var c_kol := x0 + (264 if iki else 190)
	var ust := 36.0
	if Dil.dokunmatik:
		# v5.53: dokunmatik denetimler: klavye / kol sütunları yerine ekran düğmeleri
		_yazi_sol("DOKUNMATİK", Vector2(c_k1, ust), SARI)
		for i in DOKUNMATIK_SATIRLAR.size():
			var yd := ust + 17 + i * 16
			_yazi_sol(DOKUNMATIK_SATIRLAR[i][0], Vector2(c_ne, yd), SOLUK)
			_yazi_sol(DOKUNMATIK_SATIRLAR[i][1], Vector2(c_k1, yd), Color("ffc868"))
	else:
		_yazi_sol("KLAVYE" + (" 1P" if iki else ""), Vector2(c_k1, ust), Color("ff8a6a") if iki else SARI)
		if iki:
			_yazi_sol("KLAVYE 2P", Vector2(c_k2, ust), Color("9ae070"))
		_yazi_sol("OYUN KOLU" + (" (1. / 2.)" if iki else ""), Vector2(c_kol, ust), SARI)
	for i in (0 if Dil.dokunmatik else SATIRLAR.size()):
		var r: Array = SATIRLAR[i]
		var y := ust + 17 + i * 16
		_yazi_sol(r[0], Vector2(c_ne, y), SOLUK)
		_tuslar(r[1], Vector2(c_k1, y + 1))
		if iki:
			_tuslar(r[2], Vector2(c_k2, y + 1))
		var kol: String = r[3]
		# v3.7: the down + jump dash shortcut, when it is on
		if r[0] == "ATIL (KAÇ)" and Ayar.asagi_zipla_atil:
			kol = "{dash}, {asagi}+{jump}"
		_yazi_sol(TusIpucu.kol_sutunu(kol), Vector2(c_kol, y), Color("ffc868"))
	# v4.0: the heat (the ladders have their row in the table)
	if Dil.dokunmatik:
		_yazi("Ateşi tut, zıplamak için sarı oka kaydır." if Ayar.kaydir_ates else "Yön kolu ile hareket et, sarı okla zıpla.", Vector2(ORTA, 186), Color("ffc890"))
	elif Ayar.isi_sistemi:
		_yazi("ISI: silah kızınca sert vurur. Kilitlenince YEŞİLDE ATEŞ: dalga!", Vector2(ORTA, 186), Color("ffc890"))
	else:
		_yazi("Merdivene yukarı basarak tutun, zıplayınca bırakırsın.", Vector2(ORTA, 186), Color("bfe8c8"))
	var degis := ("WEAPON" if Dil.ingilizce() else "SİLAH") if Dil.dokunmatik else "SELECT"
	var komut := "%s + FIRE: UP SNIPER / DOWN PLASMA" if Dil.ingilizce() else "%s + ATEŞ: YUKARI KESKİN / AŞAĞI PLAZMA"
	_yazi(komut % degis,Vector2(ORTA,197),Color("83f0ed"))
	_cubuk = Cubuk.new()
	_cubuk.position = Vector2(ORTA - 110, 208)
	add_child(_cubuk)
	_bas = _yazi("YÜKLENİYOR...", Vector2(ORTA, 218), SOLUK)
	if yukle_yolu != "" and ResourceLoader.exists(yukle_yolu):
		ResourceLoader.load_threaded_request(yukle_yolu)


func _tuslar(liste: Array, p: Vector2) -> void:
	var x := p.x
	for h in liste:
		var tus := Tus.new()
		tus.harf = h
		var metin: bool = not (h in ["<", ">", "^", "v"])
		tus.gen = maxf(13.0, Yazi.width_of(h) + 6.0) if metin else 13.0
		tus.position = Vector2(x, p.y - 1)
		add_child(tus)
		if metin:
			_yazi(h, Vector2(x + floorf(tus.gen / 2.0) + 1, p.y - 1), Color(0.95, 0.93, 1.0))
		x += tus.gen + 3


func _yazi(s: String, p: Vector2, c: Color, buyuk := false) -> Yazi:
	var y := Yazi.new()
	y.text = s
	y.position = p
	y.color = c
	y.hiza = Yazi.Hiza.ORTA
	y.boyut = Yazi.BUYUK if buyuk else Yazi.KUCUK
	add_child(y)
	return y


func _yazi_sol(s: String, p: Vector2, c: Color) -> Yazi:
	var y := _yazi(s, p, c)
	y.hiza = Yazi.Hiza.SOL
	return y


func _physics_process(_delta: float) -> void:
	t += 1
	# the bar follows the real loading, and takes at least a second
	var gercek := 1.0
	if yukle_yolu != "" and ResourceLoader.exists(yukle_yolu):
		var p := []
		var st := ResourceLoader.load_threaded_get_status(yukle_yolu, p)
		gercek = 1.0 if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS else (float(p[0]) if p.size() > 0 else 0.0)
	_yuzde = minf(gercek, minf(1.0, _yuzde + 1.0 / 70.0))
	_cubuk.oran = _yuzde
	_cubuk.queue_redraw()
	if _yuzde >= 1.0 and not _hazir:
		_hazir = true
		_bas.text = "HAZIR!  BAŞLAMAK İÇİN START YA DA A"
		_bas.color = SARI
		Ses.play("menu")
	if _hazir:
		_bas.modulate.a = 1.0 if (t / 24) % 2 == 0 else 0.35
	var inp: int = input_source.call() if input_source.is_valid() else 0
	if _onceki < 0:
		_onceki = inp            # a button still held from the menu does not count
	var basildi := inp & ~_onceki
	_onceki = inp
	if _hazir and basildi & (Girdi.START | Girdi.ZIPLA):
		Ses.play("start")
		set_physics_process(false)
		bitti.emit()
