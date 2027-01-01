## v5 motoru: bölüm içi gösterge (eski hud.gd'nin yeni motora taşınmışı).
## Oyuncuları ve patronu Dunya'dan okur. Eski açıklama:
## In-level HUD: lives, the current weapon, level title, pause and messages.
## v3.6 (second pass): no boxes - a soft shade along the top of the screen,
## the hero's portrait in a bevelled frame, "1P x3", health as pips, the
## weapon as a winged emblem in its colour with its letter, the score in a
## small pixel font (leading zeros dim) rolling up, a bar filling towards
## the next extra life. Boss bars with a gloss and a "chip" of the damage
## just taken; messages and titles on ribbons; a framed pause panel.
class_name Gosterge
extends CanvasLayer

const WEAPON_LETTER := ["", "H", "Y", "L", "A", "G", "R", "Z", "B"]
const SILAH_RENK := [Color("a8a2b8"), Color("ff9a3a"), Color("ff4a5a"), Color("4ad8ff"), Color("ffc030"),
	Color("6ae06a"), Color("c070ff"), Color("8af0ff"), Color("ffd860")]
const W := Dunya.VIEW.x
const ORTA := Dunya.VIEW.x / 2
const KOYU := Color(0.03, 0.01, 0.06)
const HUD_FONT: Font = preload("res://assets/yazi/SairaCondensed-Bold.ttf")

## A tiny pixel font (4x6) for the HUD's numbers and labels.
class Mini:
	const G := {
		"0": ".##.#..##..##..##..#.##.", "1": ".#..##...#...#...#..###.",
		"2": ".##.#..#..#..#..#...####", "3": "###....#.##....#...####.",
		"4": "#..##..#####...#...#...#", "5": "#####...###....#...####.",
		"6": ".##.#...###.#..##..#.##.", "7": "####...#..#..#...#...#..",
		"8": ".##.#..#.##.#..##..#.##.", "9": ".##.#..##..#.###...#.##.",
		"P": "###.#..##..####.#...#...", "U": "#..##..##..##..##..#.##.",
		"A": ".##.#..##..######..##..#", "N": "#..###.##.###..##..##..#",
		"x": "........#..#.##..##.#..#", "H": "#..##..######..##..##..#",
		"Y": "#..##..#.##..#...#...#..", "L": "#...#...#...#...#...####",
		"G": ".##.#...#.###..##..#.##.", "R": "###.#..##..####.#.#.#..#",
		"D": "###.#..##..##..##..####.", "S": ".####....##....#...####.",
		"T": "####.#...#...#...#...#..", "B": "###.#..####.#..##..####.",
		"O": ".##.#..##..##..##..#.##.", "-": "........####............",
		"+": ".....#..###..#..........", " ": "........................",
		"E": "#####...###.#...#...####", "K": "#..##.#.##..#.#.#..##..#",
		"Z": "####...#..#..#..#...####",
	}

	static func genislik(s: String, o := 1) -> int:
		return s.length() * 5 * o - o

	## Draws `s` at p (top-left) with a dark outline; o = pixel size.
	static func yaz(ci: CanvasItem, s: String, p: Vector2, renk: Color, o := 1, cerceve := true) -> void:
		for gec in ([0, 1] if cerceve else [1]):
			var x := p.x
			for ch in s:
				var g: String = G.get(ch, G[" "])
				for i in 24:
					if g[i] != "#":
						continue
					var gx := x + (i % 4) * o
					var gy := p.y + (i / 4) * o
					if gec == 0:
						ci.draw_rect(Rect2(gx - 1, gy - 1, o + 2, o + 2), KOYU)
					else:
						ci.draw_rect(Rect2(gx, gy, o, o), renk)
				x += 5 * o


## The top of the screen: portrait, lives, pips, weapon, score.
class Ust extends Node2D:
	var pre := "pg"
	var can := 3
	var can_yanip := false
	var hp := 1
	var hp_max := 1
	var silah := 0
	var hizli := false
	var yedek := -1          # v5.22: ikinci silah yuvasındaki silahın numarası (-1: boş)
	var dron := false
	# v4.0 heat: 0..1, locked, the marker and the vent window while locked
	var ustalik := 0
	var isi := 0.0
	var isi_acik := true
	var isi_kilit := false
	var isi_isaret := 0.0
	var isi_pencere := Vector2(0.45, 0.61)
	var puan := 0
	var sonraki := 0.0
	var gorunur := true
	var renkler: Array = []
	var harfler: Array = []
	var seviye := 1
	var degisim := 0         # v5.19: silah değişince rozet halkası için kalan kare (40'tan iner)
	# v5.32: vurulma tepkisi. vurma: kalan kare (VURMA_SURE'den iner); eski_hp:
	# vurulmadan önceki can (kaybolan kalpler [hp, eski_hp) yanıp söner)
	const VURMA_SURE := 30
	var vurma := 0
	var can_onceki := 0
	var eski_hp := 0
	var hazir := false

	var sag := false            # v3.6 co-op: player 2's cluster, mirrored at the right
	var no := 1
	var puan_yeri := "sag"      # "sag" (one player), "orta" (two), "" (not here)
	var golge := true
	var disarida := false       # out of lives: "START: KATIL"
	var kare := 0
	var boss_var := false
	var kombo := 0
	var kombo_an := -100
	var kombo_yer := Vector2(14, 78)
	var guc := 0.0
	var hd: HudHD

	## v5.32: vurulunca kalpler ve can yazısı kısa sarsılır (SARSINTI ayarına uyar)
	## Son kalbin nabzı: iki atımlı (dup-dup), 0..1.
	func nabiz() -> float:
		var f := kare % 64
		return clampf(maxf(1.0 - absf(f - 5.0) / 5.0, 0.65 * (1.0 - absf(f - 17.0) / 5.0)), 0.0, 1.0)


	func vurma_sars() -> Vector2:
		var carpan := minf(GeriBildirim.sarsinti_carpani(), 1.5)
		if vurma <= 0 or carpan <= 0.0:
			return Vector2.ZERO
		var g := 2.2 * carpan * float(vurma) / VURMA_SURE
		var yon := 1.0 if (vurma >> 1) & 1 == 0 else -1.0
		return Vector2(roundf(g * yon), roundf(g * 0.5 * (1.0 if (vurma >> 2) & 1 == 0 else -1.0)))

	func _ready() -> void:
		hd = HudHD.new(self)
		add_child(hd)


class Kurdele extends Node2D:
	var genis := 100.0
	var yuk := 14.0
	var renk := Color(1.0, 0.8, 0.45)

	func _draw() -> void:
		var x0 := -genis / 2.0 - 24.0
		var n := int(genis + 48.0)
		for i in n:
			var kenar := minf(float(i), float(n - 1 - i)) / 24.0
			var a := clampf(kenar, 0.0, 1.0)
			draw_rect(Rect2(x0 + i, 0, 1, yuk), Color(0.02, 0.01, 0.06, 0.72 * a))
			draw_rect(Rect2(x0 + i, 0, 1, 1), Color(renk, 0.8 * a))
			draw_rect(Rect2(x0 + i, yuk - 1, 1, 1), Color(renk.darkened(0.4), 0.7 * a))


var dunya
var ust: Ust
var ust2: Ust              # v3.6 co-op: player 2
var center: Yazi
var sub: Yazi
var kurdele: Kurdele
var kurdele2: Kurdele
var gosterilen_puan := 0.0
var not_y := 52.0          # v3.6: notes move down under the training panel
var lives_flash := 0
var title_timer := 0
var warn_timer := 0
var perde: ColorRect     # dims the game while paused
var durak: Mola12
var patron_hd: HudHD.Patron
var chip_tek := 1.0
var chip_seg: Array[float] = [1.0, 1.0, 1.0, 1.0]
## v1.6: one bar per boss weapon (boss.parcalar), name under each
var seg_flash: Array[int] = []
var seg_hp: Array[int] = []
const SEG_GAP := 8.0
const SEG_W := 186.0       # all weapon bars together


func _ready() -> void:
	layer = 5
	perde = ColorRect.new()
	perde.color = Color(0.03, 0.02, 0.08, 0.55)
	perde.position = Ekran.TAM.position
	perde.size = Ekran.TAM.size
	perde.visible = false
	var kat := CanvasLayer.new()      # oyun resminde durur: geniş ekranda yanlar da kararır
	kat.layer = 8
	kat.add_child(perde)
	add_child(kat)
	visibility_changed.connect(func() -> void: kat.visible = visible)
	ust = Ust.new()
	ust.renkler = SILAH_RENK
	ust.harfler = WEAPON_LETTER
	add_child(ust)
	if dunya and dunya.oyuncular.size() > 1:
		ust.puan_yeri = "orta"
		ust2 = Ust.new()
		ust2.renkler = SILAH_RENK
		ust2.harfler = WEAPON_LETTER
		ust2.sag = true
		ust2.no = 2
		ust2.golge = false
		ust2.puan_yeri = ""
		add_child(ust2)
	patron_hd = HudHD.Patron.new()
	add_child(patron_hd)
	if dunya:
		for p in dunya.oyuncular:
			p.add_child(HudHD.Halka.new(p))
	kurdele = Kurdele.new()
	kurdele.visible = false
	add_child(kurdele)
	kurdele2 = Kurdele.new()
	kurdele2.visible = false
	add_child(kurdele2)
	durak = Mola12.new()
	durak.position = Vector2(ORTA - 112, 56)
	durak.z_index = 100
	durak.visible = false
	add_child(durak)
	center = Yazi.new()
	center.hiza = Yazi.Hiza.ORTA
	center.position = Vector2(ORTA, 96)
	add_child(center)
	sub = Yazi.new()
	sub.hiza = Yazi.Hiza.ORTA
	sub.position = Vector2(ORTA, 116)
	sub.color = Color("ffc868")
	add_child(sub)
	for i in 4:
		seg_flash.append(0)
		seg_hp.append(-1)


func _ust_doldur(u: Ust, p) -> void:
	u.pre = Ayar.karakter_onek()
	u.gorunur = p.oyunda()
	u.disarida = not p.oyunda() and p.canlar <= 0 and dunya.oyuncular.size() > 1
	u.kare = dunya.frame
	u.can = maxi(0, p.canlar)
	u.can_yanip = lives_flash > 0 and Erisim.bit(lives_flash, 3) == 1
	# v5.32: can ya da kalp azaldıysa vurulma tepkisi başlar
	if u.hazir and (p.can.kalan < u.hp or p.canlar < u.can_onceki):
		u.vurma = Ust.VURMA_SURE
		u.eski_hp = u.hp
	elif u.vurma > 0:
		u.vurma -= 1
	u.hazir = true
	u.can_onceki = p.canlar
	u.hp = p.can.kalan
	u.hp_max = p.can.en_cok
	# Silah değişti mi (bölüm başındaki ilk kare sayılmaz)? Değiştiyse rozet
	# animasyonu 40 kare sürer.
	var yeni_silah := clampi(p.silah_no, 0, SILAH_RENK.size() - 1)
	if yeni_silah != u.silah and u.kare > 0:
		u.degisim = 40
	elif u.degisim > 0:
		u.degisim -= 1
	u.silah = yeni_silah
	u.seviye = p.silah_seviye
	u.hizli = p.hizli
	u.yedek = p.yedek_silah
	u.dron = p.get("dron") != null and is_instance_valid(p.get("dron"))
	u.ustalik = p.dunya.ustalik
	u.isi_acik = Ayar.isi_sistemi
	u.isi = p.tabanca.isi / 100.0
	u.isi_kilit = p.tabanca.kilit > 0.0
	u.isi_isaret = p.tabanca.isaret()
	u.isi_pencere = p.tabanca.pencere
	u.boss_var = _patron_var()
	u.kombo = p.kombo
	u.kombo_an = p.kombo_an
	u.kombo_yer.x = 14.0 if u.sag or not_y < 60.0 else 194.0      # eğitim panelinin yanı
	u.guc = p.tabanca.guc
	u.queue_redraw()


func refresh() -> void:
	_ust_doldur(ust, dunya.oyuncular[0])
	if ust2 and dunya.oyuncular.size() > 1:
		_ust_doldur(ust2, dunya.oyuncular[1])
	# the score rolls up to the real one
	var puan: int = dunya.puan
	if gosterilen_puan < puan:
		gosterilen_puan = minf(puan, gosterilen_puan + maxf(7.0, (puan - gosterilen_puan) * 0.18))
	else:
		gosterilen_puan = puan
	ust.puan = int(gosterilen_puan)
	var step: int = Ayar.ekstra_can()
	ust.sonraki = float(puan % step) / step
	for k in [ust, ust2]:
		if k:
			k.hd.yenile()
	if lives_flash > 0:
		lives_flash -= 1
	_boss_bar()
	if title_timer > 0:
		title_timer -= 1
		if title_timer == 0 and not dunya.duraklatildi:
			_mesaj_bitti()
	if warn_timer > 0:
		warn_timer -= 1
		center.visible = true
		kurdele.visible = center.visible
		if warn_timer == 0:
			center.visible = true
			_mesaj_bitti()
	# ribbons open out in the first frames of a message
	if kurdele.visible:
		kurdele.scale.x = minf(1.0, kurdele.scale.x + 0.2)
	if kurdele2.visible:
		kurdele2.scale.x = minf(1.0, kurdele2.scale.x + 0.2)


func _mesaj_bitti() -> void:
	center.text = ""
	center.color = Color.WHITE
	sub.text = ""
	kurdele.visible = false
	kurdele2.visible = false


## A ribbon behind text whose top is at `y`.
func _kurdele(k: Kurdele, metin: String, boyut: int, y: float, renk := Color(1.0, 0.8, 0.45)) -> void:
	k.genis = float(Yazi.width_of(metin, boyut)) + 16.0
	k.yuk = Yazi.line_height(boyut) + 4.0
	k.position = Vector2(ORTA, y - 3.0)
	k.renk = renk
	k.scale.x = 0.2
	k.visible = metin != ""
	k.queue_redraw()


func _patron_var() -> bool:
	var b = dunya.patron
	return b != null and is_instance_valid(b) and "max_hp" in b and b.max_hp > 0 and b.hp > 0 and not b.is_queued_for_deletion()


func _boss_bar() -> void:
	var liste: Array = []
	patron_hd.liste = liste
	patron_hd.queue_redraw()
	if not _patron_var():
		chip_tek = 1.0
		chip_seg.fill(1.0)
		return
	var b = dunya.patron
	var parts: Array = b.parcalar if "parcalar" in b else []
	# v12.27: patron çubuğu oyuncu kümesi ile skor (iki oyuncuda ikinci küme) arasında kalır
	var orta := 246.0 if not ust2 else ORTA
	patron_hd.oz = Oz.bul(str(b.get("tur")), dunya.tema)
	patron_hd.evre = 3 if b.ofke_evresi() else (2 if b.hp * 2 <= b.max_hp else 1)
	patron_hd.ad = "%s  •  %s %d/3" % [Dil.cevir(str(b.get("boss_adi")) if b.get("boss_adi") != null else ""), Dil.cevir("FAZ"), patron_hd.evre]
	patron_hd.orta = orta
	patron_hd.en_cok = 150.0 if not ust2 else 100.0
	patron_hd.adlar.assign(parts.map(func(pp): return pp.ad))
	if parts.is_empty():
		var f := clampf(float(b.hp) / b.max_hp, 0.0, 1.0)
		chip_tek = maxf(f, chip_tek - 0.006) if chip_tek > f else f
		var gen := 162.0 if not ust2 else 106.0
		liste.append([orta - gen / 2, 17.0, gen, f, chip_tek, false, false, true])
		return
	# one short bar per weapon, side by side, its name under it
	var n := parts.size()
	var en_uzun := 0      # en uzun parça adı sığsın
	for pp in parts:
		en_uzun = maxi(en_uzun, Yazi.width_of(pp.ad))
	var w := maxf(floorf((SEG_W - SEG_GAP * (n - 1)) / n), float(en_uzun + 4))
	var yari := 88.0 if not ust2 else 62.0
	w = minf(w, floorf((yari * 2.0 - SEG_GAP * (n - 1)) / n))
	var x0 := floorf(orta - (w * n + SEG_GAP * (n - 1)) / 2)
	for i in n:
		var pp = parts[i]
		var x := x0 + i * (w + SEG_GAP)
		if pp.hp < seg_hp[i]:
			seg_flash[i] = 6
		seg_hp[i] = pp.hp
		if seg_flash[i] > 0:
			seg_flash[i] -= 1
		var f := clampf(float(pp.hp) / pp.max_hp, 0.0, 1.0)
		chip_seg[i] = maxf(f, chip_seg[i] - 0.008) if chip_seg[i] > f else f
		liste.append([x, 17.0, w, f, chip_seg[i], seg_flash[i] > 0, pp.hp <= 0])


func show_title(title: String, subtitle := "") -> void:
	center.text = title
	center.boyut = Yazi.BUYUK
	center.color = Color.WHITE
	center.position = Vector2(ORTA, 88)
	sub.position = Vector2(ORTA, 114)
	sub.text = subtitle
	_kurdele(kurdele, title, Yazi.BUYUK, 88)
	_kurdele(kurdele2, subtitle, Yazi.KUCUK, 114, Color("ffc868"))
	title_timer = 80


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
	# Uzun yazı dokunmatikte sağ üstteki silah ve duraklat düğmelerinin altında kalmasın
	var y := maxf(not_y, 80.0) if Dil.dokunmatik and Yazi.width_of(Dil.cevir(text)) > 170 else not_y
	center.position = Vector2(ORTA, y)
	center.text = text
	sub.text = ""
	_kurdele(kurdele, text, Yazi.KUCUK, y)
	kurdele2.visible = false
	title_timer = 100


func set_paused(on: bool) -> void:
	perde.visible = on
	durak.visible = on
	kurdele.visible = false
	kurdele2.visible = false
	center.text = ""
	sub.text = ""
	if on:
		durak.sec(0)


class Mola12 extends Node2D:
	static var yeniden := false      # görevlerde tek tuşla baştan (Main)
	static var egitim := false
	var satir := 0
	var dugmeler := [["devam", "DEVAM"], ["ayar", "AYARLAR"], ["foto", "FOTOĞRAF MODU"], ["menu", "ANA MENÜ"]]
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if Kayit.ag_aktif:      # öteki oyuncu beklerken fotoğraf modu yok, kurallar ortak
			dugmeler = [dugmeler[0], dugmeler[3]]
		elif egitim:
			dugmeler[2] = ["yeniden", "EĞİTİMİ ATLA"]
		elif yeniden:
			dugmeler.insert(1, ["yeniden", "YENİDEN BAŞLA"])
		_yazi("DURAKLATILDI", 12, Color("ffcf7b"))
		for i in dugmeler.size():
			_yazi(dugmeler[i][1], alan(i).position.y + 9.0, Color.WHITE)
		_yazi("ESC / START", boy() - 21.0, Color("a9c6d4"))
		position.y = 122.0 - boy() * 0.5
	func _yazi(t: String, y: float, c: Color) -> void:
		var n := Yazi.new()
		n.hiza = Yazi.Hiza.ORTA
		n.position = Vector2(112, y)
		n.text = t
		n.color = c
		add_child(n)
	func boy() -> float:
		return 64.0 + dugmeler.size() * 32.0
	func alan(i:int) -> Rect2:
		return Rect2(15,33+i*32,194,28)
	func bul(p:Vector2) -> String:
		for i in dugmeler.size():
			if alan(i).has_point(p-position):
				return dugmeler[i][0]
		return ""
	func sec(i:int) -> void:
		satir=wrapi(i, 0, dugmeler.size())
		queue_redraw()
	func _draw() -> void:
		BaslikEkrani.Cizim.ciz(self,"kutu",Rect2(0,0,224,boy()))
		for i in dugmeler.size():
			BaslikEkrani._dovme(self,alan(i),false,i==satir,0.0)


func warning() -> void:
	center.boyut = Yazi.KUCUK
	center.position = Vector2(ORTA, 41)
	center.color = Color("ff7060")
	center.text = "DİKKAT!"
	sub.text = ""
	_kurdele(kurdele, "DİKKAT!", Yazi.KUCUK, 41, Color("ff5a4a"))
	kurdele2.visible = false
	title_timer = 0
	warn_timer = 120


func show_clear() -> void:
	for y in get_tree().get_nodes_in_group("ucan_yazi"):
		if y.get_parent() == dunya.efektler:
			y.hide()
			y.queue_free()
	if kart:
		kart.hide()
		kart_t = 0
	center.boyut = Yazi.BUYUK
	center.color = Color.WHITE
	center.visible = true
	center.position = Vector2(ORTA, 84)
	center.text = "BÖLÜM TAMAM!"
	sub.position = Vector2(ORTA, 112)
	var oran := mini(100,roundi(100.0*dunya.isabet/maxi(1,dunya.atis)))
	var derece := "S" if dunya.vurulma==0 else ("A" if dunya.vurulma<=3 else ("B" if dunya.vurulma<=7 else "C"))
	sub.text = "%s   %d   •   %d%%   •   %02d:%02d" % [derece,dunya.puan,oran,dunya.frame/3600,(dunya.frame/60)%60]
	_kurdele(kurdele, center.text, Yazi.BUYUK, 84, Color("ffe080"))
	_kurdele(kurdele2, sub.text, Yazi.KUCUK, 112, Color("ffc868"))
	kurdele.scale.x = 1.0    # bölüm bitince gösterge yenilenmez; şerit açık başlar
	kurdele2.scale.x = 1.0
	warn_timer = 0
	title_timer = 0


# ------------------------------------------- v3.0: the boss's dossier card --
var kart: Node2D
var kart_t := 0
var _kart_satir: Array[Yazi] = []
const KART_SURE := 132
var _kart_patron
var _arma: Sprite2D
const ARMALAR := ["MAKİNE","ORDU","DENEY","KOVAN","ELE GEÇMİŞ","EFSANE"]


## Shows boss `b`'s intelligence card (game/sahne/dosya.gd) under its bars.
func dosya_goster(b) -> void:
	var d := Dosya.bilgi(b.tur, dunya.bolum_no >= 12)
	if d.is_empty():
		return
	if kart == null:
		kart = Node2D.new()
		add_child(kart)
		var r := BaslikEkrani.Kutu.new()
		r.name = "Zemin"
		kart.add_child(r)
		for i in 3:
			var y := Yazi.new()
			y.hiza = Yazi.Hiza.ORTA
			y.position = Vector2(ORTA, 40 + i * 13.5)
			kart.add_child(y)
			_kart_satir.append(y)
	var taraf: String = d[0]
	_kart_satir[0].text = Dil.cevir("DİKKAT!") + " · " + Dil.cevir(taraf)
	_kart_satir[0].color = Color(Dosya.TARAF_RENK.get(taraf, "ffffff"))
	_kart_satir[1].text = d[1]
	_kart_satir[1].color = Color("e8e4f4")
	var h := Dosya.hedefler(b)
	_kart_satir[2].text = ("HEDEF: " + h) if h != "" else ""
	_kart_satir[2].color = Color("ffe070")
	var w := 0.0
	for y in _kart_satir:      # uzun çeviriler ekrandan taşmasın diye küçülür
		var en := float(Yazi.width_of(y.text))
		y.scale = Vector2.ONE * minf(1.0, (W - 32.0) / maxf(1.0, en))
		w = maxf(w, en * y.scale.x)
	w = minf(w + 24.0, W - 8.0)
	var zemin = kart.get_node("Zemin")
	zemin.position = Vector2(floorf(ORTA - w / 2.0), 36)
	zemin.boyut = Vector2(w, 47 if h != "" else 32)
	zemin.queue_redraw()
	if _arma:
		_arma.hide()
	var grup := ARMALAR.find(taraf)
	if grup >= 0 and w + 80 <= W - 8:
		if not _arma:
			_arma = Sprite2D.new()
			_arma.texture = load("res://assets/hd/armalar.png")
			_arma.region_enabled = true
			_arma.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			kart.add_child(_arma)
		_arma.region_rect = Rect2(grup % 3 * 512, floori(grup / 3.0) * 512, 512, 512)
		_arma.scale = Vector2.ONE * (zemin.boyut.y - 4) / 512.0
		zemin.position.x -= 40
		zemin.boyut.x += 40
		_arma.position = zemin.position + Vector2(22,zemin.boyut.y / 2)
		_arma.show()
	_kart_patron = b
	kart_t = KART_SURE
	kart.visible = true


func _physics_process(_delta: float) -> void:
	if kart == null or kart_t <= 0:
		return
	if dunya and dunya.duraklatildi:
		return
	if not is_instance_valid(_kart_patron) or _kart_patron.evre != 0:
		kart.visible = false
		kart_t = 0
		return
	kart_t -= 1
	var giris := clampf(float(KART_SURE - kart_t) / 12.0, 0.0, 1.0)
	kart.modulate.a = minf(giris, clampf(kart_t / 30.0, 0.0, 1.0))
	kart.position.y = -6.0 * (1.0 - giris)
	if kart_t <= 0:
		kart.visible = false


# ------------------------------------------------- v5 motoru arayüzü ----

func baslik(a: String, b: String) -> void:
	show_title(a, b)


func not_goster(t: String) -> void:
	show_note(t)


func duraklama(acik: bool) -> void:
	set_paused(acik)


## Ekranın üstünde patron kartı ya da yazı şeridi var mı (başarım bildirimi bekler)?
func mesgul() -> bool:
	return kurdele.visible or kart != null and kart.visible


func uyari(b) -> void:
	title_timer = 0
	warn_timer = 0
	_mesaj_bitti()
	dosya_goster(b)
	if not kart or not kart.visible:
		warning()


func yenile() -> void:
	refresh()


func bolum_tamam() -> void:
	show_clear()


func canlar_parlasin() -> void:
	flash_lives()
