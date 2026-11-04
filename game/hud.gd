## In-level HUD: lives, the current weapon, level title, pause and messages.
extends CanvasLayer

const WEAPON_LETTER := ["", "H", "Y", "L", "A", "G", "R"]
const W := Level.VIEW.x
const ORTA := Level.VIEW.x / 2

var level
var lives: Array[Sprite2D] = []
var hearts: Array[Sprite2D] = []
var weapon_label: Yazi
var center: Yazi
var sub: Yazi
var score_label: Yazi
var shown_score := -1
var next_label: Yazi
var lives_flash := 0
var title_timer := 0
var warn_timer := 0
var perde: ColorRect     # dims the game while paused
var bar_back: ColorRect
var bar_fill: ColorRect
var bar_name: Yazi
const BAR_W := 140.0
## v1.6: one bar per boss weapon (boss.parcalar), name under each
var seg_back: Array[ColorRect] = []
var seg_fill: Array[ColorRect] = []
var seg_name: Array[Yazi] = []
var seg_flash: Array[int] = []
var seg_hp: Array[int] = []
const SEG_GAP := 8.0
const SEG_W := 186.0       # all weapon bars together


func _ready() -> void:
	layer = 5
	perde = ColorRect.new()
	perde.color = Color(0.03, 0.02, 0.08, 0.55)
	perde.size = Level.VIEW
	perde.visible = false
	add_child(perde)
	for i in 5:
		var s := Sprites.make_sprite()
		s.position = Vector2(14 + i * 13, 14)
		add_child(s)
		lives.append(s)
	for i in 5:
		var h := Sprites.make_sprite()
		h.position = Vector2(12 + i * 9, 27)
		add_child(h)
		hearts.append(h)
	weapon_label = Yazi.new()
	weapon_label.position = Vector2(10, 22)
	weapon_label.color = Color("ffd060")
	add_child(weapon_label)
	score_label = Yazi.new()
	score_label.hiza = Yazi.Hiza.SAG
	score_label.position = Vector2(W - 8, 5)
	score_label.color = Color("fff2a0")
	add_child(score_label)
	next_label = Yazi.new()
	next_label.hiza = Yazi.Hiza.SAG
	next_label.position = Vector2(W - 8, 19)
	next_label.color = Color("8fd89a")
	add_child(next_label)
	center = Yazi.new()
	center.hiza = Yazi.Hiza.ORTA
	center.position = Vector2(ORTA, 96)
	add_child(center)
	sub = Yazi.new()
	sub.hiza = Yazi.Hiza.ORTA
	sub.position = Vector2(ORTA, 116)
	sub.color = Color("ffc868")
	add_child(sub)
	# boss health bar (top middle)
	bar_back = ColorRect.new()
	bar_back.color = Color("1a1020")
	bar_back.position = Vector2(ORTA - BAR_W / 2 - 1, 16)
	bar_back.size = Vector2(BAR_W + 2, 6)
	bar_back.visible = false
	add_child(bar_back)
	bar_fill = ColorRect.new()
	bar_fill.color = Color("ff5a4a")
	bar_fill.position = Vector2(ORTA - BAR_W / 2, 17)
	bar_fill.size = Vector2(BAR_W, 4)
	bar_fill.visible = false
	add_child(bar_fill)
	bar_name = Yazi.new()
	bar_name.hiza = Yazi.Hiza.ORTA
	bar_name.position = Vector2(ORTA, 3)
	bar_name.color = Color("ffb0a0")
	bar_name.visible = false
	add_child(bar_name)
	for i in 4:
		var bk := ColorRect.new()
		bk.color = Color("1a1020")
		bk.visible = false
		add_child(bk)
		seg_back.append(bk)
		var fl := ColorRect.new()
		fl.visible = false
		add_child(fl)
		seg_fill.append(fl)
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		y.visible = false
		add_child(y)
		seg_name.append(y)
		seg_flash.append(0)
		seg_hp.append(-1)


func refresh() -> void:
	var p = level.player
	var shown := 0 if p.state == 0 else mini(p.lives, 5)
	for i in lives.size():
		if i < shown:
			Sprites.show(lives[i], "hud_can")
			if i == shown - 1 and lives_flash > 0 and (lives_flash >> 3) & 1:
				lives[i].visible = false
		else:
			lives[i].visible = false
	if level.score != shown_score:
		shown_score = level.score
		score_label.text = str(shown_score)
		var step: int = Ayar.ekstra_can()
		next_label.text = "+1 CAN: %d" % ((shown_score / step + 1) * step)
	_boss_bar()
	if lives_flash > 0:
		lives_flash -= 1
	var show_hearts: bool = p.hp_max > 1 and p.state != 0
	for i in hearts.size():
		if show_hearts and i < p.hp_max:
			Sprites.show(hearts[i], "hud_kalp" if i < p.hp else "hud_kalp_bos")
		else:
			hearts[i].visible = false
	weapon_label.position = Vector2(10 + (p.hp_max * 9 + 4 if show_hearts else 0), 22)
	var letter: String = WEAPON_LETTER[p.weapon]
	if p.rapid:
		letter += "+"
	if p.dron and is_instance_valid(p.dron):
		letter += " D"
	weapon_label.text = letter
	if title_timer > 0:
		title_timer -= 1
		if title_timer == 0 and not level.paused:
			center.text = ""
			center.color = Color.WHITE
			sub.text = ""
	if warn_timer > 0:
		warn_timer -= 1
		center.visible = (warn_timer >> 3) & 1 == 0
		if warn_timer == 0:
			center.visible = true
			center.text = ""
			center.color = Color.WHITE


func _boss_bar() -> void:
	var b = level.boss
	var on: bool = b != null and is_instance_valid(b) and "max_hp" in b and b.max_hp > 0 and b.hp > 0 \
		and not b.removed
	var parts: Array = b.parcalar if on and "parcalar" in b else []
	bar_back.visible = on and parts.is_empty()
	bar_fill.visible = on and parts.is_empty()
	bar_name.visible = on
	for i in seg_back.size():
		var show := i < parts.size()
		seg_back[i].visible = show
		seg_fill[i].visible = show
		seg_name[i].visible = show
	if not on:
		return
	bar_name.text = str(b.get("boss_adi")) if b.get("boss_adi") != null else ""
	if parts.is_empty():
		var f := clampf(float(b.hp) / b.max_hp, 0.0, 1.0)
		bar_fill.size.x = roundf(BAR_W * f)
		bar_fill.color = _bar_color(f)
		return
	# one short bar per weapon, side by side, its name under it
	var n := parts.size()
	# v3.5: wide enough for the longest name (SOL DOKUNAÇ, ÜST TARET...)
	var en_uzun := 0
	for pp in parts:
		en_uzun = maxi(en_uzun, Yazi.width_of(pp.ad))
	var w := maxf(floorf((SEG_W - SEG_GAP * (n - 1)) / n), float(en_uzun + 4))
	w = minf(w, floorf((W - 24 - SEG_GAP * (n - 1)) / n))
	var x0 := floorf(ORTA - (w * n + SEG_GAP * (n - 1)) / 2)
	for i in n:
		var pp = parts[i]
		var x := x0 + i * (w + SEG_GAP)
		if pp.hp < seg_hp[i]:
			seg_flash[i] = 6
		seg_hp[i] = pp.hp
		if seg_flash[i] > 0:
			seg_flash[i] -= 1
		seg_back[i].position = Vector2(x - 1, 16)
		seg_back[i].size = Vector2(w + 2, 6)
		var f := clampf(float(pp.hp) / pp.max_hp, 0.0, 1.0)
		seg_fill[i].position = Vector2(x, 17)
		seg_fill[i].size = Vector2(roundf(w * f), 4)
		seg_fill[i].color = Color("fff6e0") if seg_flash[i] > 0 else _bar_color(f)
		seg_name[i].position = Vector2(x + floorf(w / 2), 25)
		seg_name[i].text = pp.ad
		seg_name[i].color = Color("ffd8c8") if pp.hp > 0 else Color("6a5a70")
		seg_back[i].color = Color("1a1020") if pp.hp > 0 else Color("3a1a20")


func _bar_color(f: float) -> Color:
	return Color("ff5a4a") if f > 0.5 else (Color("ffb040") if f > 0.25 else Color("ffe060"))


func show_title(title: String, subtitle := "") -> void:
	sub.position = Vector2(ORTA, 116)
	center.text = title
	center.boyut = Yazi.BUYUK
	center.position = Vector2(ORTA, 90)
	sub.text = subtitle
	title_timer = 150


func flash_lives() -> void:
	lives_flash = 90


## A short line near the top of the screen (checkpoints and the like).
func show_note(text: String) -> void:
	if warn_timer > 0:
		return
	# a new note pushes the dossier card away quickly
	if kart and kart_t > 20:
		kart_t = 20
	center.boyut = Yazi.KUCUK
	center.color = Color("fff2a0")
	center.position = Vector2(ORTA, 56)
	center.text = text
	sub.text = ""
	title_timer = 100


func set_paused(on: bool) -> void:
	perde.visible = on
	center.boyut = Yazi.BUYUK if on else Yazi.KUCUK
	center.position = Vector2(ORTA, 96)
	center.text = "DURAKLATILDI" if on else ""
	center.color = Color("fff2a0") if on else Color.WHITE
	sub.position = Vector2(ORTA, 122)
	sub.text = "START: DEVAM     SELECT: ANA MENÜ" if on else ""


func warning() -> void:
	center.boyut = Yazi.BUYUK
	center.position = Vector2(ORTA, 90)
	center.color = Color("ff4a4a")
	center.text = "DİKKAT!"
	sub.text = ""
	warn_timer = 120


func show_clear() -> void:
	sub.position = Vector2(ORTA, 116)
	center.boyut = Yazi.BUYUK
	center.color = Color.WHITE
	center.visible = true
	center.position = Vector2(ORTA, 84)
	center.text = "BÖLÜM TAMAM!"
	sub.text = "PUAN %d" % level.score
	warn_timer = 0
	title_timer = 0


# ------------------------------------------- v3.0: the boss's dossier card --
var kart: Node2D
var kart_t := 0
var _kart_satir: Array[Yazi] = []
const KART_SURE := 300


## Shows boss `b`'s intelligence card (game/sahne/dosya.gd) under its bars.
func dosya_goster(b) -> void:
	var d := Dosya.bilgi(b.kind())
	if d.is_empty():
		return
	if kart == null:
		kart = Node2D.new()
		add_child(kart)
		var r := ColorRect.new()
		r.name = "Zemin"
		r.color = Color(0.03, 0.02, 0.07, 0.78)
		kart.add_child(r)
		var c := ColorRect.new()
		c.name = "Cizgi"
		kart.add_child(c)
		for i in 3:
			var y := Yazi.new()
			y.hiza = Yazi.Hiza.ORTA
			y.position = Vector2(ORTA, 48 + i * 14)
			kart.add_child(y)
			_kart_satir.append(y)
	var taraf: String = d[0]
	_kart_satir[0].text = "İSTİHBARAT · " + taraf
	_kart_satir[0].color = Color(Dosya.TARAF_RENK.get(taraf, "ffffff"))
	_kart_satir[1].text = d[1]
	_kart_satir[1].color = Color("e8e4f4")
	var h := Dosya.hedefler(b)
	_kart_satir[2].text = ("HEDEF: " + h) if h != "" else ""
	_kart_satir[2].color = Color("ffe070")
	var w := 0.0
	for y in _kart_satir:
		w = maxf(w, Yazi.width_of(y.text))
	w = minf(w + 20.0, W - 8.0)
	var zemin: ColorRect = kart.get_node("Zemin")
	zemin.position = Vector2(ORTA - w / 2.0, 44)
	zemin.size = Vector2(w, 46 if h != "" else 32)
	var cizgi: ColorRect = kart.get_node("Cizgi")
	cizgi.color = _kart_satir[0].color
	cizgi.position = zemin.position
	cizgi.size = Vector2(w, 1)
	kart_t = KART_SURE
	kart.visible = true


func _physics_process(_delta: float) -> void:
	if kart == null or kart_t <= 0:
		return
	if level and level.get("paused"):
		return
	kart_t -= 1
	var giris := clampf(float(KART_SURE - kart_t) / 12.0, 0.0, 1.0)
	kart.modulate.a = minf(giris, clampf(kart_t / 30.0, 0.0, 1.0))
	kart.position.y = -6.0 * (1.0 - giris)
	if kart_t <= 0:
		kart.visible = false
