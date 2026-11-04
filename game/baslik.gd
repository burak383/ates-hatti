## Title screen (v1.5): a living sunset scene (drifting mountains and hills,
## rising sparks, the hero on a rock), the fire logo and a menu:
##   BAŞLA, BÖLÜM (once a later level is unlocked), ZORLUK, AYARLAR,
##   KONTROLLER, ÇIKIŞ
## Up/down chooses, left/right changes a value, START or jump confirms,
## SELECT, fire or Esc goes back. main.gd creates it and listens to `secim`
## ("basla" or "cikis").
class_name BaslikEkrani
extends Node2D

signal secim(ne: String)

const W := Level.VIEW.x
const H := Level.VIEW.y
const ORTA := Level.VIEW.x / 2.0
const ZEMIN := 202.0                       # surface of the ground strip
const SARI := Color("fff2a0")
const SOLUK := Color("d6cdee")
const DEGER := Color("ffc868")
const ZORLUK_ACIKLAMA := [
	"Her canda 4 vuruş, çukur öldürmez, silah gitmez,\nsınırsız devam.",
	"Her canda 2 vuruş, 3 can, 3 devam hakkı.",
	"Klasik: tek vuruşta can gider, hızlı mermiler,\ngüçlü patronlar, tek devam hakkı.",
]

var input_source: Callable
var level_adlari: Array = []    # names of the levels that can be picked
var pickable := 0               # last level index that can be picked
var level_i := 0
var surum := ""
var satir_adim := 15.0          # row spacing of the current page

var sayfa := "ana"              # ana / ayar / kontrol
var satir := 0
var held := 0
var t := 0
var cikis := 0                  # frames of the start animation left
var ids: Array = []
var etiketler: Array = []
var degerler: Array = []
var cubuklar: Array = []        # volume bars: [row index, Array of ColorRect]

var dag: Sprite2D
var tepe: Sprite2D
var logo: Sprite2D
var kahraman: Sprite2D
var slogan: Yazi
var kutu: Kutu
var secili: ColorRect
var ok: Sprite2D
var bilgi: Yazi
var sayfa_kok: Node2D
var karanlik: ColorRect
var kivilcim: Kivilcim


## Rounded dark panel with a warm frame.
class Kutu extends Node2D:
	var boyut := Vector2(200, 100)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, boyut)
		draw_rect(r.grow(-1), Color(0.06, 0.03, 0.11, 0.8))
		var c := Color(1.0, 0.68, 0.36, 0.85)
		draw_rect(Rect2(2, 0, boyut.x - 4, 1), c)
		draw_rect(Rect2(2, boyut.y - 1, boyut.x - 4, 1), c)
		draw_rect(Rect2(0, 2, 1, boyut.y - 4), c)
		draw_rect(Rect2(boyut.x - 1, 2, 1, boyut.y - 4), c)
		for p in [Vector2(1, 1), Vector2(boyut.x - 2, 1), Vector2(1, boyut.y - 2), Vector2(boyut.x - 2, boyut.y - 2)]:
			draw_rect(Rect2(p, Vector2.ONE), c)
		draw_rect(Rect2(3, 2, boyut.x - 6, 1), Color(1, 1, 1, 0.08))


## Sparks rising from the ground.
class Kivilcim extends Node2D:
	var parca: Array = []
	var rng := RandomNumberGenerator.new()

	func _init() -> void:
		rng.seed = 7
		for i in 46:
			parca.append(_yeni(rng.randf_range(40, 240)))

	func _yeni(y: float) -> Array:
		# x, y, rise speed, sway phase, size, colour index
		return [rng.randf_range(0, Level.VIEW.x), y, rng.randf_range(0.18, 0.55), rng.randf() * TAU,
			1 if rng.randf() < 0.75 else 2, rng.randi_range(0, 2)]

	func adim() -> void:
		for i in parca.size():
			var p: Array = parca[i]
			p[1] -= p[2]
			p[3] += 0.05
			if p[1] < 30:
				parca[i] = _yeni(Level.VIEW.y + 4)
		queue_redraw()

	func _draw() -> void:
		var renk := [Color("ffe080"), Color("ffa040"), Color("ff6030")]
		for p in parca:
			var c: Color = renk[p[5]]
			c.a = clampf((p[1] - 30.0) / 120.0, 0.0, 0.9)
			draw_rect(Rect2(floorf(p[0] + sin(p[3]) * 3.0), floorf(p[1]), p[4], p[4]), c)


func _ready() -> void:
	_sahne()
	logo = Sprite2D.new()
	logo.texture = load("res://assets/baslik.png")
	logo.position = Vector2(ORTA, -60)
	add_child(logo)
	slogan = _yazi("MAKİNE ORDUSUNA KARŞI TEK BAŞINA", Vector2(ORTA, 84), Color("ffd0a8"))
	slogan.hiza = Yazi.Hiza.ORTA
	slogan.aralik = 1
	var ver := _yazi(surum, Vector2(W - 5, 4), Color(0.75, 0.68, 0.9, 0.7))
	ver.hiza = Yazi.Hiza.SAG
	var bant := ColorRect.new()
	bant.color = Color(0.03, 0.02, 0.07, 0.62)
	bant.position = Vector2(0, 207)
	bant.size = Vector2(W, H - 207)
	add_child(bant)
	bilgi = _yazi("", Vector2(ORTA, 211), Color("e8def8"))
	bilgi.hiza = Yazi.Hiza.ORTA
	sayfa_kok = Node2D.new()
	add_child(sayfa_kok)
	karanlik = ColorRect.new()
	karanlik.color = Color(0, 0, 0, 1)
	karanlik.size = Vector2(W, H)
	add_child(karanlik)
	held = input_source.call() if input_source.is_valid() else 0
	_sayfa_kur("ana")


func _yazi(s: String, p: Vector2, c := Color.WHITE, parent: Node = null) -> Yazi:
	var y := Yazi.new()
	y.text = s
	y.position = p
	y.color = c
	(parent if parent else self).add_child(y)
	return y


## Sky, drifting mountains and hills, a strip of grass, a pine, the hero on a rock.
func _sahne() -> void:
	var gok := Sprite2D.new()
	gok.texture = load("res://assets/bg/gok.png")
	gok.centered = false
	add_child(gok)
	dag = _katman("res://assets/bg/daglar.png", 118)
	tepe = _katman("res://assets/bg/tepeler.png", 150)
	kivilcim = Kivilcim.new()
	add_child(kivilcim)
	var cam := _sus(Rect2(7, 137, 88, 119), Vector2(52, ZEMIN + 2))
	cam.modulate = Color(0.85, 0.76, 0.86)
	_sus(Rect2(105, 272, 47, 112), Vector2(404, ZEMIN + 2)).modulate = Color(0.85, 0.76, 0.86)
	var zemin := TileMapLayer.new()
	zemin.tile_set = load("res://assets/tiles.tres")
	zemin.position = Vector2(0, ZEMIN - 6)
	for x in int(W / 16) + 1:
		zemin.set_cell(Vector2i(x, 0), 0, Vector2i(x % 3, 0))
		for y in range(1, 3):
			zemin.set_cell(Vector2i(x, y), 0, Vector2i(5 + (x + y) % 3, 0))
	add_child(zemin)
	var kaya := Sprite2D.new()
	kaya.texture = load("res://assets/cevre/kaya_kucuk.png")
	kaya.centered = false
	kaya.position = Vector2(334, ZEMIN + 2 - 34)
	kaya.modulate = Color(0.93, 0.85, 0.93)
	add_child(kaya)
	kahraman = Sprites.make_sprite()
	kahraman.position = Vector2(359, ZEMIN - 30 - 18)
	add_child(kahraman)
	Sprites.show(kahraman, Ayar.karakter_onek() + "_08_0", true)


func _katman(path: String, y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.region_enabled = true
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_rect = Rect2(0, 0, W, s.texture.get_height())
	s.position = Vector2(0, y)
	add_child(s)
	return s


func _sus(r: Rect2, foot: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/cevre/cevre.png")
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	s.position = Vector2(foot.x - floorf(r.size.x / 2), foot.y - r.size.y)
	add_child(s)
	return s


# ------------------------------------------------------------------ pages --

func _sayfa_kur(ad: String) -> void:
	sayfa = ad
	satir = 0
	# the wide controls panel covers the hero; hide him rather than ghost him
	kahraman.visible = ad != "kontrol"
	# the settings panel is tall: it takes the tagline's place
	if slogan:
		slogan.visible = ad != "ayar"
	for c in sayfa_kok.get_children():
		c.queue_free()
	ids.clear()
	etiketler.clear()
	degerler.clear()
	cubuklar.clear()
	var satirlar: Array = []
	var genislik := 200.0
	var ust := 100.0
	var adim := 15.0
	match ad:
		"ana":
			satirlar = [["basla", "BAŞLA"]]
			if pickable > 0:
				satirlar.append(["bolum", "BÖLÜM"])
			satirlar += [["zorluk", "ZORLUK"], ["ayarlar", "AYARLAR"], ["kontrol", "KONTROLLER"],
				["testbotu", "TEST BOTU"], ["cikis", "ÇIKIŞ"]]
			if satirlar.size() >= 7:
				adim = 13.5
				ust = 97.0
		"ayar":
			genislik = 236.0
			satirlar = [["karakter", "KARAKTER"], ["muzik", "MÜZİK"], ["efekt", "EFEKT"], ["mermi", "MERMİLER"],
				["otoates", "OTOMATİK ATEŞ"], ["dmermi", "DÜŞMAN MERMİSİ"], ["grafik", "GRAFİK"],
				["olcek", "GÖRÜNTÜ"], ["tamekran", "TAM EKRAN"], ["geri", "GERİ"]]
			ust = 78.0
			adim = 12.5
		"kontrol":
			genislik = 380.0
			satirlar = [["geri", "GERİ"]]
	satir_adim = adim
	var yuk := roundi(satirlar.size() * adim + 10)
	if ad == "kontrol":
		yuk = 118
		ust = 90.0
	kutu = Kutu.new()
	kutu.boyut = Vector2(genislik, yuk)
	kutu.position = Vector2(floorf(ORTA - genislik / 2), ust)
	sayfa_kok.add_child(kutu)
	secili = ColorRect.new()
	secili.color = Color(1, 0.85, 0.5, 0.13)
	sayfa_kok.add_child(secili)
	ok = Sprite2D.new()
	ok.texture = load("res://assets/yazi/ok.png")
	ok.centered = false
	sayfa_kok.add_child(ok)
	var x0 := kutu.position.x
	if ad == "kontrol":
		_kontrol_yazilari(x0, ust)
	for i in satirlar.size():
		var y := ust + 6 + i * adim
		if ad == "kontrol":
			y = ust + yuk - 17
		ids.append(satirlar[i][0])
		etiketler.append(_yazi(satirlar[i][1], Vector2(x0 + 24, y + 2), SOLUK, sayfa_kok))
		var d := _yazi("", Vector2(x0 + genislik - 12, y + 2), DEGER, sayfa_kok)
		d.hiza = Yazi.Hiza.SAG
		degerler.append(d)
		if satirlar[i][0] in ["muzik", "efekt"]:
			var parcalar: Array = []
			for k in 10:
				var c := ColorRect.new()
				c.size = Vector2(5, 8)
				c.position = Vector2(x0 + genislik - 100 + k * 7, y + 3)
				sayfa_kok.add_child(c)
				parcalar.append(c)
			cubuklar.append([i, parcalar])
	_guncelle()


func _kontrol_yazilari(x0: float, ust: float) -> void:
	var sol := x0 + 14
	var sag := x0 + 196
	_yazi("KLAVYE", Vector2(sol, ust + 6), SARI, sayfa_kok)
	_yazi("OYUN KOLU", Vector2(sag, ust + 6), SARI, sayfa_kok)
	var k := ["Yön tuşları: hareket", "Z: zıpla     X: ateş", "V: TURBO ateş", "C / Boşluk: atıl",
		"Enter: başla, duraklat"]
	var p := ["Sol çubuk / yön: hareket", "A, Y: zıpla   X: ateş", "B: TURBO ateş", "LB, RB, tetik: atıl",
		"Start: başla, duraklat"]
	for i in k.size():
		_yazi(k[i], Vector2(sol, ust + 20 + i * 12), SOLUK, sayfa_kok)
		_yazi(p[i], Vector2(sag, ust + 20 + i * 12), SOLUK, sayfa_kok)
	var h := _yazi("Aşağı: yat  •  suda aşağı: dal  •  aşağı + zıpla: köprüden in",
		Vector2(ORTA, ust + 82), Color("bfe8c8"), sayfa_kok)
	h.hiza = Yazi.Hiza.ORTA


func _deger(id: String) -> String:
	match id:
		"bolum":
			return "< %d >" % (level_i + 1)
		"zorluk":
			return "< %s >" % Ayar.ad()
		"muzik":
			return "%d" % Ayar.ses_muzik
		"efekt":
			return "%d" % Ayar.ses_efekt
		"mermi":
			return "< PARLAK >" if Ayar.mermi_parlak else "< KLASİK >"
		"otoates":
			return "< AÇIK >" if Ayar.otomatik_ates else "< KAPALI >"
		"olcek":
			return "< TAM KAT >" if Ayar.olcek_tam else "< KESKİN >"
		"grafik":
			return "< HD-2D >" if Ayar.grafik_hd else "< KLASİK >"
		"tamekran":
			return "< AÇIK >" if Ayar.tam_ekran else "< KAPALI >"
		"karakter":
			return "< %s >" % Ayar.KARAKTER_ADLARI[Ayar.karakter]
		"dmermi":
			return "< %s >" % Ayar.MERMI_HIZI_ADLARI[Ayar.mermi_hizi]
	return ""


func _aciklama(id: String) -> String:
	match id:
		"basla":
			return "Seçtiğin bölüm ve zorlukla oyuna başla." if pickable > 0 else "Oyuna başla!"
		"bolum":
			return level_adlari[level_i] if level_i < level_adlari.size() else ""
		"zorluk":
			return ZORLUK_ACIKLAMA[Ayar.zorluk]
		"ayarlar":
			return "Karakter, ses, mermiler ve ekran."
		"kontrol":
			return "Tuşlar ve hareketler."
		"cikis":
			return "Oyundan çık."
		"testbotu":
			return "Bot oyunu senin yerine baştan sona oynar ve\nbulduğu hataları raporlar (Select: durdur)."
		"muzik":
			return "Müzik sesi (0 = kapalı)."
		"efekt":
			return "Efekt sesi (0 = kapalı)."
		"mermi":
			return "PARLAK: yeni parlayan mermiler\nKLASİK: eski küçük mermiler"
		"otoates":
			return "AÇIK: ateş tuşunu basılı tut, silah\nkendi hızında sürekli ateş etsin"
		"grafik":
			return "HD-2D: ışık, parlama, derinlik, HD efektler\nKLASİK: sadece pikseller, efektsiz"
		"olcek":
			return "KESKİN: ekranı doldurur, pikseller net\nTAM KAT: sadece tam katlarla büyütür"
		"tamekran":
			return "F11 ya da Alt+Enter ile de değişir."
		"karakter":
			return "Oynadığın askerin görünümü:\nKIRMIZI, MAVİ ya da KLASİK."
		"dmermi":
			return "Düşman mermilerinin hızı. YAVAŞ: kaçması\nkolay, HIZLI: eski (v1.9'a kadar) hız."
		"geri":
			return "Ana menüye dön."
	return ""


func _guncelle() -> void:
	for i in ids.size():
		var on := i == satir
		etiketler[i].color = SARI if on else SOLUK
		degerler[i].text = _deger(ids[i])
	for c in cubuklar:
		var dolu: int = Ayar.ses_muzik if ids[c[0]] == "muzik" else Ayar.ses_efekt
		for k in 10:
			c[1][k].color = Color("ffc060") if k < dolu else Color(1, 1, 1, 0.14)
	var y: float = etiketler[satir].position.y
	secili.position = Vector2(kutu.position.x + 4, y - 3)
	secili.size = Vector2(kutu.boyut.x - 8, minf(15.0, satir_adim + 1.0))
	ok.position = Vector2(kutu.position.x + 9, y - 1)
	bilgi.text = _aciklama(ids[satir])
	bilgi.position.y = 211 if not bilgi.text.contains("\n") else 207


# ------------------------------------------------------------------ input --

func _physics_process(_delta: float) -> void:
	t += 1
	kivilcim.adim()
	dag.region_rect.position.x += 0.12
	tepe.region_rect.position.x += 0.3
	# logo drops in, then glows softly
	var k := clampf(t / 40.0, 0.0, 1.0)
	var e := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)
	logo.position.y = floorf(lerpf(-60.0, 44.0, e))
	var parla := 0.95 + 0.05 * sin(t * 0.05)
	logo.modulate = Color(parla, parla, parla)
	kahraman.position.y = ZEMIN - 30 - 18 + (1 if (t / 40) % 2 == 1 else 0)
	Sprites.show(kahraman, Ayar.karakter_onek() + "_08_0", true)
	kahraman.visible = sayfa != "kontrol"
	ok.position.x = kutu.position.x + 9 + (1 if (t >> 3) & 1 else 0)
	if cikis > 0:
		_cikis_adim()
		return
	karanlik.color.a = maxf(0.0, 1.0 - t / 20.0)
	var now: int = input_source.call() if input_source.is_valid() else 0
	var hit := now & ~held
	held = now
	if t < 12:
		return
	if hit & Player.UP:
		satir = wrapi(satir - 1, 0, ids.size())
		Ses.play("menu")
		_guncelle()
	elif hit & Player.DOWN:
		satir = wrapi(satir + 1, 0, ids.size())
		Ses.play("menu")
		_guncelle()
	var step := (1 if hit & Player.RIGHT else 0) - (1 if hit & Player.LEFT else 0)
	if step != 0:
		_degistir(ids[satir], step)
	if hit & (Player.START | Player.A):
		_sec(ids[satir])
	elif hit & (Player.SELECT | Player.B) and sayfa != "ana":
		_geri()


func _degistir(id: String, step: int) -> void:
	match id:
		"bolum":
			level_i = wrapi(level_i + step, 0, pickable + 1)
		"zorluk":
			Ayar.zorluk = wrapi(Ayar.zorluk + step, 0, Ayar.ADLAR.size())
		"muzik":
			Ayar.ses_muzik = clampi(Ayar.ses_muzik + step, 0, 10)
			Ayar.ayar_degisti()
		"efekt":
			Ayar.ses_efekt = clampi(Ayar.ses_efekt + step, 0, 10)
			Ayar.ayar_degisti()
		"mermi":
			Ayar.mermi_parlak = not Ayar.mermi_parlak
			Ayar.ayar_degisti()
		"otoates":
			Ayar.otomatik_ates = not Ayar.otomatik_ates
			Ayar.ayar_degisti()
		"olcek":
			Ayar.olcek_tam = not Ayar.olcek_tam
			Ayar.ayar_degisti()
		"grafik":
			Ayar.grafik_hd = not Ayar.grafik_hd
			Ayar.ayar_degisti()
		"tamekran":
			Ayar.tam_ekran = not Ayar.tam_ekran
			Ayar.ayar_degisti()
		"karakter":
			Ayar.karakter = wrapi(Ayar.karakter + step, 0, Ayar.KARAKTER_ADLARI.size())
			Ayar.ayar_degisti()
		"dmermi":
			Ayar.mermi_hizi = clampi(Ayar.mermi_hizi + step, 0, Ayar.MERMI_HIZI_ADLARI.size() - 1)
			Ayar.ayar_degisti()
		_:
			return
	Ses.play("menu")
	_guncelle()


func _sec(id: String) -> void:
	match id:
		"basla":
			Ses.play("start")
			Ses.stop_song()
			cikis = 50
		"cikis":
			secim.emit("cikis")
		"testbotu":
			Ses.play("start")
			secim.emit("testbotu")
		"ayarlar":
			Ses.play("menu")
			_sayfa_kur("ayar")
		"kontrol":
			Ses.play("menu")
			_sayfa_kur("kontrol")
		"geri":
			_geri()
		_:
			_degistir(id, 1)


func _geri() -> void:
	Ses.play("menu")
	var donus := "ayarlar" if sayfa == "ayar" else "kontrol"
	_sayfa_kur("ana")
	satir = maxi(0, ids.find(donus))
	_guncelle()


## Esc: back from a sub page (true), or not handled on the main page.
func esc() -> bool:
	if cikis > 0:
		return true
	if sayfa != "ana":
		_geri()
		return true
	return false


func _cikis_adim() -> void:
	cikis -= 1
	etiketler[satir].visible = (cikis >> 2) & 1 == 0
	karanlik.color.a = clampf((30 - cikis) / 30.0, 0.0, 1.0)
	if cikis == 0:
		secim.emit("basla")
