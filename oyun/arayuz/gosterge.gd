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
const HUD_FONT: Font = preload("res://assets/yazi/BarlowCondensed-Bold.ttf")

## v5.54: kullanıcının HUD kiti (araclar/grafik/v554/hud.py -> assets/v554/hud). true: eski çizimler (geri dönüş).
const ESKI_HUD_V554 := false
const HUD_DIR := "res://assets/v554/hud/"
## 3 / 9 dilim kenar boşlukları (sol, üst, sağ, alt) ve boş iç alan [x0, y0, x1, y1]: hud.py meta.json ile aynı.
const DILIM := {"cerceve_kare": [7, 7, 7, 7], "cubuk_isi": [6, 0, 6, 0], "cubuk_ince": [7, 0, 7, 0], "panel_skor": [8, 0, 8, 0]}
const IC := {"cerceve_kare": [3, 4, 23, 21], "cubuk_isi": [5, 3, 41, 7], "cubuk_ince": [5, 3, 60, 7],
	"cubuk_patron": [18, 7, 160, 12]}
static var _htex := {}


static func ht(ad: String) -> Texture2D:
	if not _htex.has(ad):
		var yol := HUD_DIR + ad + ".png"
		_htex[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return _htex[ad]


## 3 / 9 dilimli çerçeve: r = hedef dikdörtgen; kenarlar DILIM'e göre, orta uzar (nearest).
static func dilim(ci: CanvasItem, ad: String, r: Rect2) -> void:
	var tx := ht(ad)
	if tx == null:
		return
	var ts := tx.get_size()
	var m: Array = DILIM[ad]
	var l := minf(float(m[0]), r.size.x / 2.0)
	var rr := minf(float(m[2]), r.size.x / 2.0)
	var t := float(m[1])
	var b := float(m[3])
	var sx := [0.0, l, ts.x - rr, ts.x]
	var dx := [r.position.x, r.position.x + l, r.end.x - rr, r.end.x]
	var sy := [0.0, t, ts.y - b, ts.y]
	var dy := [r.position.y, r.position.y + t, r.end.y - b, r.end.y]
	if t + b == 0.0:
		sy = [0.0, 0.0, 0.0, ts.y]
		dy = [r.position.y, r.position.y, r.position.y, r.position.y + ts.y]
	for j in 3:
		for i in 3:
			var dw: float = dx[i + 1] - dx[i]
			var dh: float = dy[j + 1] - dy[j]
			var sw: float = sx[i + 1] - sx[i]
			var sh: float = sy[j + 1] - sy[j]
			if dw <= 0.0 or dh <= 0.0 or sw <= 0.0 or sh <= 0.0:
				continue
			ci.draw_texture_rect_region(tx, Rect2(dx[i], dy[j], dw, dh), Rect2(sx[i], sy[j], sw, sh))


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
	const AMBLEM := [
		"#...............#",
		"##.............##",
		"###...........###",
		".###...###...###.",
		".####.#####.####.",
		"..#############..",
		"..#############..",
		"...###########...",
		"....#########....",
		".....#######.....",
		"......#####......",
		".......###.......",
	]
	var portre := {}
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

	func _ready() -> void:
		_hd_yuz = Sprite2D.new()
		_hd_yuz.hide()
		_hd_yuz.centered = false
		_hd_yuz.region_enabled = true
		_hd_yuz.region_rect = Rect2(218,1260,198,190)
		_hd_yuz.scale = Vector2(22.0/198.0,20.0/190.0)
		_hd_yuz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
		_hd_yuz.material = mat
		add_child(_hd_yuz)
		for p in Ayar.KARAKTER_ONEK:
			portre[p] = load("res://assets/v36/hud/portre_%s.png" % p)
			portre[p + "_2"] = load("res://assets/v36/hud/portre_%s_2.png" % p)

	var sag := false            # v3.6 co-op: player 2's cluster, mirrored at the right
	var no := 1
	var puan_yeri := "sag"      # "sag" (one player), "orta" (two), "" (not here)
	var golge := true
	var disarida := false       # out of lives: "START: KATIL"
	var kare := 0
	var boss_var := false
	var yeni := not Gosterge.ESKI_HUD_V554      # v5.54: kit çerçeveleri
	var kx := 33.0 if not Gosterge.ESKI_HUD_V554 else 30.0    # etiket / kalp sütununun soldan yeri

	func _draw() -> void:
		_hd_yuz.hide()
		# a soft shade along the top (no boxes over the game)
		if golge:
			for y in 30:
				var a := 0.5 * pow(1.0 - y / 30.0, 1.6)
				draw_rect(Rect2(0, y, Dunya.VIEW.x, 1), Color(0.02, 0.01, 0.06, a))
		var W := Dunya.VIEW.x
		if gorunur or disarida:
			# Tek parça koyu zemin, açık gökte kalplerin ve sayının kontrastını korur.
			var taban_x := W - 134 if sag else 0.0
			draw_rect(Rect2(taban_x, 0, 134, 27), Color(0.022, 0.033, 0.085, 0.58))
			draw_rect(Rect2(taban_x + 30, 26, 74, 1), Color("6793bc", 0.56))
			# x of something `w` wide that sits `x` from this cluster's edge
			var X := func(x: float, w: float) -> float: return (W - x - w) if sag else x
			if yeni:
				_portre(Vector2(X.call(3.0, 26.0), 2))
			else:
				_portre(Vector2(X.call(4.0, 22.0), 4))
			var etiket := "%dP" % no
			if disarida:
				if (kare >> 4) & 1 == 0:
					if Ayar.evren == 64:
						_hd_yazi("START",Vector2(X.call(kx,24.0),13),10,Color("ffe060"))
					else:
						Mini.yaz(self, "START", Vector2(X.call(kx, Mini.genislik("START")), 5), Color("ffe060"))
				if Ayar.evren == 64:
					_hd_yazi(etiket,Vector2(X.call(kx,14.0),23),9,Color(0.6,0.55,0.7))
				else:
					Mini.yaz(self, etiket, Vector2(X.call(kx, Mini.genislik(etiket)), 14), Color(0.6, 0.55, 0.7))
			else:
				# v5.32: vurulunca kalpler ve can yazısı kısa sarsılır (SARSINTI ayarına uyar)
				var sk := _vurma_sars()
				if Ayar.evren == 64:
					var ux: float = X.call(kx,31.0)
					_hd_yazi(etiket,Vector2(ux,14)+sk,10,Color("ff806c") if no == 1 else Color("a8f17b"))
					if not can_yanip:
						_hd_yazi("×",Vector2(ux+14,14)+sk,10,Color("b9c8e5"))
						_hd_yazi(str(can),Vector2(ux+21,14)+sk,12,Color("ffffff"))
				else:
					var ust_satir := etiket + " x" + str(can)
					var ux: float = X.call(kx, Mini.genislik(ust_satir))
					Mini.yaz(self, etiket, Vector2(ux, 5) + sk, Color("ff6a50") if no == 1 else Color("8ae060"))
					if not can_yanip:
						Mini.yaz(self, "x", Vector2(ux + 12, 5) + sk, Color("c8bce0"))
						Mini.yaz(self, str(can), Vector2(ux + 18, 5) + sk, Color("ffffff"))
				if hp_max > 1:
					for i in hp_max:
						var j := i if not sag else hp_max - 1 - i      # soldan sağa kalp sırası
						if Ayar.evren == 64:
							_kalp_hd(Vector2(X.call(kx + 34.0 + i * 12.0, 12.0), 2) + sk, j < hp, j)
						elif yeni:
							_kalp(Vector2(X.call(kx + i * 12.0, 12.0), 13) + sk, j < hp, j)
						else:
							_pip(Vector2(X.call(30.0 + i * 7, 5.0), 14) + sk, j < hp, j)
				var can_boy := 34.0 + hp_max*12.0 if Ayar.evren == 64 and hp_max > 1 else (hp_max*(12.0 if yeni else 7.0) if hp_max > 1 else 0.0)
				var ex := kx + maxf(30.0,can_boy) + (9.0 if yeni else 6.0)
				var ikon_ad: String = SilahIkon.SILAH[silah] if silah < SilahIkon.SILAH.size() else "normal"
				var bw: float = 34.0 if Ayar.evren == 64 or SilahIkon.resim_var(ikon_ad) else 20.0     # v5.42: resimli silah geniş çerçeve
				_amblem(Vector2(X.call(ex, bw), 4), renkler[silah], harfler[silah], ikon_ad, bw)
				# v5.19: yeni silahta rozet beyaz parlar ve silah renginde bir halka
				# dışarı doğru genişleyip söner.
				if degisim > 0:
					var dp :=Vector2(X.call(ex, bw), 4)
					var k := 1.0 - degisim / 40.0
					draw_rect(Rect2(dp, Vector2(bw, 20)), Color(1, 1, 1, 0.55 * (1.0 - k)))
					var g := 2.0 + k * 10.0
					draw_rect(Rect2(dp - Vector2(g, g), Vector2(bw + 2 * g, 20 + 2 * g)),
						Color(renkler[silah].lightened(0.4), 1.0 - k), false, 1.0)
				# v5.5: seviye rozetin çerçevesinde de görünür: 2 gümüş, 3 parıldayan altın
				if seviye >= 2:
					var rp := Vector2(X.call(ex, bw), 4)
					var ra := 4.0 if yeni else 2.0         # kit çerçevesi 3 px taşar: halka onun dışında
					var cr := Rect2(rp - Vector2(ra, ra), Vector2(bw + 2 * ra, 20 + 2 * ra))
					var cc := Color("c8d0e0") if seviye == 2 else Color("ffd050")
					draw_rect(cr, cc, false, 1.0)
					if seviye >= 3:
						var kw := int(bw) + 3 + 2 * int(ra - 2.0)
						var kh := 23 + 2 * int(ra - 2.0)
						var u := int(kare / 2) % (2 * (kw + kh))
						var pp: Vector2
						if u < kw: pp = cr.position + Vector2(u, 0)
						elif u < kw + kh: pp = cr.position + Vector2(kw, u - kw)
						elif u < 2 * kw + kh: pp = cr.position + Vector2(kw - (u - kw - kh), kh)
						else: pp = cr.position + Vector2(0, kh - (u - 2 * kw - kh))
						draw_rect(Rect2(pp - Vector2(1, 1), Vector2(3, 3)), Color(1, 1, 0.85))
				# v5.4: silah seviyesi: rozetin yanında alttan üste 3 çentik
				for k in 3:
					var px: float = X.call(ex + bw + (7.0 if yeni else 3.0), 3.0)
					var py := 19.0 - k * 6.0
					var dolu := k < seviye
					draw_rect(Rect2(px - 1, py - 1, 5, 5), KOYU)
					draw_rect(Rect2(px, py, 3, 3), renkler[silah].lightened(0.35) if dolu else Color(0.25, 0.22, 0.3))
				if isi_acik and yeni:
					_isi_cubugu_kit(bw + 14.0, Vector2(X.call(ex - 7.0, bw + 14.0), 28))
				elif isi_acik:
					_isi_cubugu(bw + 8.0, Vector2(X.call(ex - 4.0, bw + 8.0), 27))
				if isi_acik:
					var n := 3 if ustalik > 0 and ustalik % 3 == 0 else ustalik % 3
					for k in 3:
						var px: float = X.call(ex + bw + (9 if yeni else 6) + 6*k, 4.0)
						var py := 31 if yeni else 29
						draw_rect(Rect2(px-1,py-1,6,4), KOYU)
						draw_rect(Rect2(px,py,4,2), Color("60f6d1") if k < n else Color("525877"))
				var ix: float = X.call(ex + bw + (12.0 if yeni else 8.0), 4.0)
				if hizli:
					Mini.yaz(self, "+", Vector2(ix, 5), Color("ffe060"))
				if dron:
					Mini.yaz(self, "D", Vector2(ix, 13), Color("8ae0ff"))
				# v5.22: yedek silah küçük bir kutuda, harfi ve koyulaştırılmış rengiyle
				# (ana rozetin yanında).
				if yedek >= 0 and yedek < renkler.size():
					var yx: float = X.call(ex + bw + (19.0 if yeni else 15.0), 11.0)
					draw_rect(Rect2(yx - 1, 8, 13, 13), KOYU)
					draw_rect(Rect2(yx, 9, 11, 11), renkler[yedek].darkened(0.35))
					draw_rect(Rect2(yx, 9, 11, 1), renkler[yedek].lightened(0.3))
					Mini.yaz(self, harfler[yedek], Vector2(yx + 3, 12), Color.WHITE)
		if puan_yeri == "" or (puan_yeri == "orta" and boss_var):
			return
		if Ayar.evren == 64:
			_puan_hd(W)
			return
		# the score: digits (leading zeros dim), the next-life bar under them
		var s := "%07d" % puan
		var o := 2
		var sw := Mini.genislik(s, o)
		var sx := (W - 6 - sw) if puan_yeri == "sag" else floorf((W - sw) / 2.0)
		var sifir := 0
		while sifir < s.length() - 1 and s[sifir] == "0":
			sifir += 1
		var by := 19.0
		var sy := 4.0
		if yeni:
			# v5.54: kit paneli: skor + 1UP etiketi panelin içinde (cam alan y ~ 5-21)
			Gosterge.dilim(self, "panel_skor", Rect2(sx - 24.0, 1.0, sw + 24.0 + 6.0, 25.0))
			sy = 6.0
			by = 19.0
		Mini.yaz(self, s.substr(0, sifir), Vector2(sx, sy), Color(0.55, 0.5, 0.68), o)
		Mini.yaz(self, s.substr(sifir), Vector2(sx + sifir * 5 * o, sy), Color("fff2a0"), o)
		var bh := 3.0 if not yeni else 2.0
		draw_rect(Rect2(sx - 1, by - 1, sw + 2, bh + 2), KOYU)
		draw_rect(Rect2(sx, by, sw, bh), Color(0.16, 0.1, 0.24))
		var fw := roundf(sw * clampf(sonraki, 0.0, 1.0))
		if fw > 0:
			draw_rect(Rect2(sx, by, fw, bh), Color("e09a30"))
			draw_rect(Rect2(sx, by, fw, 1), Color("ffe08a"))
		Mini.yaz(self, "1UP", Vector2(sx - 18, 9.0 if yeni else by - 1), Color(0.75, 0.68, 0.9), 1)

	func _hd_yazi(metin: String, taban: Vector2, boyut: int, renk: Color) -> void:
		draw_string_outline(HUD_FONT,taban,metin,HORIZONTAL_ALIGNMENT_LEFT,-1,boyut,2,Color("101625"))
		draw_string(HUD_FONT,taban,metin,HORIZONTAL_ALIGNMENT_LEFT,-1,boyut,renk)

	func _puan_hd(genislik: float) -> void:
		var s := "%07d" % puan
		var boyut := 12
		var sw := HUD_FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,boyut).x
		var sx := (genislik - 7.0 - sw) if puan_yeri == "sag" else floorf((genislik - sw) / 2.0)
		var panel := Rect2(sx - 25.0,2.0,sw + 31.0,25.0)
		draw_rect(panel,Color("071426",0.94))
		draw_rect(panel.grow(-1.0),Color("10213a",0.92))
		draw_rect(panel,Color("5edff3",0.92),false,1.0,true)
		draw_line(panel.position+Vector2(5,2),panel.position+Vector2(panel.size.x-5,2),Color("b0f5ff",0.72),1.0,true)
		draw_line(panel.position+Vector2(4,panel.size.y-2),panel.position+Vector2(panel.size.x-4,panel.size.y-2),Color("efbe63",0.9),1.0,true)
		_hd_yazi("1UP",Vector2(panel.position.x+4,14),9,Color("a3d6ef"))
		var sifir := 0
		while sifir < s.length()-1 and s[sifir] == "0":
			sifir += 1
		var once := s.substr(0,sifir)
		var aktif := s.substr(sifir)
		var x := sx
		if not once.is_empty():
			_hd_yazi(once,Vector2(x,14),boyut,Color("72809a"))
			x += HUD_FONT.get_string_size(once,HORIZONTAL_ALIGNMENT_LEFT,-1,boyut).x
		_hd_yazi(aktif,Vector2(x,14),boyut,Color("fff0aa"))
		var bx := panel.position.x+27.0
		var bw := panel.size.x-32.0
		draw_rect(Rect2(bx,19,bw,3),Color("050a13"))
		draw_rect(Rect2(bx,19,bw,2),Color("25354a"))
		var fw := roundf(bw*clampf(sonraki,0.0,1.0))
		if fw > 0.0:
			draw_rect(Rect2(bx,19,fw,2),Color("f6bd58"))
			draw_rect(Rect2(bx,19,fw,1),Color("fff0a0"))

	func _kalp_hd(p: Vector2, dolu: bool, j := -1) -> void:
		var dis := PackedVector2Array([
			p+Vector2(5.5,10),p+Vector2(1.2,5.8),p+Vector2(0.8,3.3),p+Vector2(1.6,1.5),
			p+Vector2(3.2,0.8),p+Vector2(4.6,1.5),p+Vector2(5.5,3.0),p+Vector2(6.4,1.5),
			p+Vector2(7.8,0.8),p+Vector2(9.4,1.5),p+Vector2(10.2,3.3),p+Vector2(9.8,5.8),p+Vector2(5.5,10)
		])
		var kayip := not dolu and vurma > 0 and j >= hp and j < eski_hp
		var yari := kayip and vurma > VURMA_SURE*0.4
		var nabiz := _nabiz() if hp == 1 and hp_max > 1 and j == 0 and dolu else 0.0
		if nabiz > 0.55 and not Erisim.sakin():
			var hale := Color("ff5268",0.22*nabiz*(0.5 if GeriBildirim.flas_azalt() else 1.0))
			var halo := dis.duplicate()
			halo.append(dis[0])
			draw_polyline(halo,hale,3.0,true)
		var ic := Color("4b243c") if not dolu else Color("ff4265")
		if kayip:
			ic = Color("ff8f92") if yari else Color("3a273f")
		draw_colored_polygon(dis,ic)
		if yari:
			var sol := PackedVector2Array([p+Vector2(5.5,9),p+Vector2(1.6,5.2),p+Vector2(1.4,3),p+Vector2(2.1,1.8),p+Vector2(3.3,1.5),p+Vector2(4.4,2),p+Vector2(5.5,3.5),p+Vector2(5.5,9)])
			draw_colored_polygon(sol,Color("ff526b"))
		elif dolu:
			draw_polyline(PackedVector2Array([p+Vector2(2.3,3),p+Vector2(3.0,2.2),p+Vector2(4.0,2.4)]),Color("ffd4dc",0.9),1.0,true)
		draw_polyline(dis,Color("101625"),1.15,true)

	func _portre(p: Vector2) -> void:
		if yeni and Gosterge.ht("cerceve_kare") != null:
			_portre_kit(p)
			return
		var r := Rect2(p, Vector2(22, 20))
		draw_rect(r.grow(1), KOYU)
		for y in int(r.size.y):
			var k := y / r.size.y
			draw_rect(Rect2(r.position.x, r.position.y + y, r.size.x, 1),
				Color(0.22, 0.15, 0.36).lerp(Color(0.07, 0.04, 0.13), k))
		var tex: Texture2D = portre.get(pre + ("_2" if no == 2 else ""), portre["pg"])
		if pre == "pg":
			tex = Gorunum.portre(no)       # v5.41: seçili görünümün portresi (palet / Öncü-07 / Kızıl Muhafız)
		if tex:
			draw_texture_rect_region(tex, Rect2(p.x + 2, p.y + 3, 18, 16), Rect2(0, 0, 18, 16),
				Color(1, 1, 1, 0.35) if disarida else Color.WHITE)
		var acik := Color(1.0, 0.86, 0.55)
		var koyu := Color(0.6, 0.3, 0.18)
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1), acik)
		draw_rect(Rect2(r.position.x, r.position.y, 1, r.size.y), acik)
		draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), koyu)
		draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), koyu)
		draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1), Color(1, 1, 1, 0.12))

	## v5.54: kit çerçeveli portre: p = çerçevenin sol üstü (26x25), iç alan 20x17 (x 3, y 4).
	var _hd_yuz: Sprite2D
	var _hd_kim := ""

	func _portre_kit(p: Vector2) -> void:
		if Ayar.evren == 64:
			if not _hd_yuz.texture:
				_hd_yuz.texture = load("res://assets/hd/komando.png")
			var kim := Gorunum.secili(no)
			if _hd_kim != kim:
				_hd_kim = kim
				var ton := Color(preload("res://oyun/oyuncu/hd_komando.gd").COLOURS.get(kim,"ff392b"))
				_hd_yuz.material.set_shader_parameter("ton",ton)
				_hd_yuz.material.set_shader_parameter("ozgun",kim == "kizil")
			_hd_yuz.modulate = Color(1,1,1,0.4) if disarida else Color.WHITE
			_hd_yuz.position = p + Vector2(2,2)
			_hd_yuz.show()
			var vurgu := Gorunum.isik_rengi(no)
			draw_rect(Rect2(p,Vector2(26,25)),Color("101927"))
			draw_rect(Rect2(p+Vector2.ONE,Vector2(24,23)),vurgu,false,0.8)
			draw_rect(Rect2(p+Vector2(3,22),Vector2(20,1)),vurgu)
			return
		var ic := Rect2(p + Vector2(3, 4), Vector2(20, 17))
		for y in int(ic.size.y):
			draw_rect(Rect2(ic.position.x, ic.position.y + y, ic.size.x, 1),
				Color(0.22, 0.15, 0.36).lerp(Color(0.07, 0.04, 0.13), y / ic.size.y))
		var tex: Texture2D = portre.get(pre + ("_2" if no == 2 else ""), portre["pg"])
		if pre == "pg":
			tex = Gorunum.portre(no)
			var bant := Gorunum.isik_rengi(no)
			draw_rect(Rect2(p.x+4,p.y+20,18,1),bant)
		if tex:
			draw_texture_rect_region(tex, Rect2(p.x + 4, p.y + 4, 18, 16), Rect2(0, 0, 18, 16),
				Color(1, 1, 1, 0.35) if disarida else Color.WHITE)
		draw_texture(Gosterge.ht("cerceve_kare"), p)

	## v5.54: kit kalbi (12x11): dolu / yarı (yeni kaybolan) / boş. Son kalp nabzı: kızıl hale (FLAŞ / SARSINTI kuralları eskisi gibi).
	func _kalp(p: Vector2, dolu: bool, j := -1) -> void:
		var tx_dolu := Gosterge.ht("kalp_dolu")
		if tx_dolu == null:
			_pip(p, dolu, j)
			return
		if not dolu and vurma > 0 and j >= hp and j < eski_hp:
			# yeni kaybolan kalp: önce yarım kalır, sonra boşalır (yanıp sönme yok)
			draw_texture(Gosterge.ht("kalp_yari") if vurma > VURMA_SURE * 0.4 else Gosterge.ht("kalp_bos"), p)
			return
		if not dolu:
			draw_texture(Gosterge.ht("kalp_bos"), p)
			return
		if hp == 1 and hp_max > 1 and j == 0:
			# can azaldı: son kalp nabız gibi atar (hale + parlaklık)
			var n := _nabiz()
			var guc := n * (0.5 if GeriBildirim.flas_azalt() else 1.0) * (0.6 if Erisim.yumusak() else 1.0)
			if n > 0.55:
				var hale := Color(1.0, 0.3, 0.25, 0.4 * guc)
				for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
					draw_texture(tx_dolu, p + d, hale)
			draw_texture(tx_dolu, p, Color(1, 1, 1).lerp(Color(1.0, 0.8, 0.75), guc * 0.6))
			return
		draw_texture(tx_dolu, p)

	## v5.54: kit çerçeveli aşırı ısı çubuğu (3 dilim); mavi-mor-kırmızı gradyan doluluk kadar görünür.
	## Kilitli: kırmızı + yeşil boşaltma penceresi + beyaz işaret (eskisiyle aynı mantık, çerçevenin içinde).
	func _isi_cubugu_kit(w: float, p: Vector2) -> void:
		var gr := Gosterge.ht("isi_gradyan")
		if gr == null or Gosterge.ht("cubuk_isi") == null:
			_isi_cubugu(w - 6.0, p + Vector2(3, 3))
			return
		var ic: Array = Gosterge.IC["cubuk_isi"]
		var tw: float = Gosterge.ht("cubuk_isi").get_size().x
		var ix := p.x + float(ic[0])
		var iy := p.y + float(ic[1])
		var iw := w - float(ic[0]) - (tw - float(ic[2]))
		var ih := float(ic[3] - ic[1])
		draw_rect(Rect2(ix, iy, iw, ih), Color(0.1, 0.06, 0.16))
		var kizgin := Tabanca.ISI_KIZGIN / 100.0
		if isi_kilit:
			var yan := Erisim.bit(kare, 2) == 0
			draw_rect(Rect2(ix, iy, iw, ih), Color(0.75, 0.12, 0.08) if yan else Color(0.45, 0.06, 0.06))
			var px0 := roundf(iw * isi_pencere.x)
			var pw := maxf(2.0, roundf(iw * (isi_pencere.y - isi_pencere.x)))
			draw_rect(Rect2(ix + px0, iy, pw, ih), Color("50e070"))
			draw_rect(Rect2(ix + px0, iy, pw, 1), Color("b8ffb0"))
			draw_rect(Rect2(ix + roundf(iw * isi_isaret) - 1, iy - 1, 2, ih + 2), Color.WHITE)
		else:
			var f := clampf(isi, 0.0, 1.0)
			var fw := roundf(iw * f)
			if fw > 0:
				var gs := gr.get_size()
				draw_texture_rect_region(gr, Rect2(ix, iy, fw, ih), Rect2(0, 0.5, gs.x * f, gs.y - 1.0))
			draw_rect(Rect2(ix + roundf(iw * kizgin), iy, 1, ih), Color(1.0, 0.85, 0.6, 0.8))
		Gosterge.dilim(self, "cubuk_isi", Rect2(p, Vector2(w, 9)))

	## v4.0: the heat bar under the weapon: blue to yellow to red, a notch
	## where the hot zone starts; locked it blinks and shows the vent
	## window (green) and the sweeping marker (white).
	func _isi_cubugu(w: float, p: Vector2) -> void:
		draw_rect(Rect2(p.x - 1, p.y - 1, w + 2, 5), KOYU)
		draw_rect(Rect2(p.x, p.y, w, 3), Color(0.14, 0.09, 0.2))
		var kizgin := Tabanca.ISI_KIZGIN / 100.0
		if isi_kilit:
			var yan := Erisim.bit(kare, 2) == 0
			draw_rect(Rect2(p.x, p.y, w, 3), Color(0.75, 0.12, 0.08) if yan else Color(0.45, 0.06, 0.06))
			var px0 := roundf(w * isi_pencere.x)
			var pw := maxf(2.0, roundf(w * (isi_pencere.y - isi_pencere.x)))
			draw_rect(Rect2(p.x + px0, p.y - 1, pw, 5), Color("50e070"))
			draw_rect(Rect2(p.x + px0, p.y - 1, pw, 1), Color("b8ffb0"))
			var mx := roundf(w * isi_isaret)
			draw_rect(Rect2(p.x + mx - 1, p.y - 2, 2, 7), Color.WHITE)
			return
		var fw := roundf(w * clampf(isi, 0.0, 1.0))
		if fw > 0:
			var c := Color("4aa8ff").lerp(Color("ffd040"), clampf(isi / kizgin, 0.0, 1.0))
			if isi >= kizgin:
				c = Color("ffd040").lerp(Color("ff3020"), clampf((isi - kizgin) / (1.0 - kizgin), 0.0, 1.0))
			draw_rect(Rect2(p.x, p.y, fw, 3), c)
			draw_rect(Rect2(p.x, p.y, fw, 1), c.lightened(0.45))
		draw_rect(Rect2(p.x + roundf(w * kizgin), p.y - 1, 1, 5), Color(1.0, 0.85, 0.6, 0.8))

	## v5.32: vurulma sarsıntısı (px); iki karede bir yön değiştirir, söner.
	func _vurma_sars() -> Vector2:
		var carpan := minf(GeriBildirim.sarsinti_carpani(), 1.5)
		if vurma <= 0 or carpan <= 0.0:
			return Vector2.ZERO
		var g := 2.2 * carpan * float(vurma) / VURMA_SURE
		var yon := 1.0 if (vurma >> 1) & 1 == 0 else -1.0
		return Vector2(roundf(g * yon), roundf(g * 0.5 * (1.0 if (vurma >> 2) & 1 == 0 else -1.0)))

	## Son kalbin nabzı: iki atımlı (dup-dup), 0..1.
	func _nabiz() -> float:
		var f := kare % 64
		return clampf(maxf(1.0 - absf(f - 5.0) / 5.0, 0.65 * (1.0 - absf(f - 17.0) / 5.0)), 0.0, 1.0)

	func _pip(p: Vector2, dolu: bool, j := -1) -> void:
		draw_rect(Rect2(p.x - 1, p.y - 1, 7, 6), KOYU)
		# yeni kaybolan kalp: kızıl-beyaz yanıp söner, sonra söner (FLAŞ AZALT: yumuşak kızıl)
		if not dolu and vurma > 0 and j >= hp and j < eski_hp:
			var k := float(vurma) / VURMA_SURE
			var yan := 1.0 if (GeriBildirim.flas_azalt() or Erisim.yumusak() or Erisim.bit(vurma, 1) == 0) else 0.0
			var c := Color(1.0, 0.25, 0.2).lerp(Color(1.0, 0.85, 0.8), 0.0 if (GeriBildirim.flas_azalt() or Erisim.yumusak()) else yan)
			draw_rect(Rect2(p, Vector2(5, 4)), Color(c, clampf(k * 1.4, 0.0, 1.0) * (0.55 + 0.45 * yan)))
			return
		if dolu:
			var son_kalp := hp == 1 and hp_max > 1 and j == 0
			if son_kalp:
				# can azaldı: son kalp nabız gibi atar, kızıla döner ve büyür
				var n := _nabiz()
				var guc := n * (0.5 if GeriBildirim.flas_azalt() else 1.0) * (0.6 if Erisim.yumusak() else 1.0)
				if n > 0.55:
					draw_rect(Rect2(p.x - 1, p.y - 1, 7, 6), Color(1.0, 0.3, 0.25, 0.45 * guc))
				draw_rect(Rect2(p, Vector2(5, 4)), Color("c4302a").lerp(Color("ff5a4a"), guc))
				draw_rect(Rect2(p, Vector2(5, 1)), Color("ff9a8a").lerp(Color("ffe0d0"), guc))
				draw_rect(Rect2(p.x, p.y + 3, 5, 1), Color("7a1a1a"))
			else:
				draw_rect(Rect2(p, Vector2(5, 4)), Color("4ac850"))
				draw_rect(Rect2(p, Vector2(5, 1)), Color("b8ff90"))
				draw_rect(Rect2(p.x, p.y + 3, 5, 1), Color("2a8a3a"))
		else:
			draw_rect(Rect2(p, Vector2(5, 4)), Color(0.2, 0.12, 0.26))

	## The weapon: a framed slot like the portrait, tinted with the
	## weapon's colour, little wings at its sides and the big letter.
	func _amblem(p: Vector2, renk: Color, harf: String, ikon := "", bw := 20.0) -> void:
		if yeni and Gosterge.ht("cerceve_kare") != null:
			_amblem_kit(p, renk, harf, ikon, bw)
			return
		var r := Rect2(p, Vector2(bw, 20))
		if Ayar.evren == 64 and ikon in SilahIkon.SILAH:
			draw_rect(r.grow(2),Color("0a1320"))
			draw_rect(r.grow(1),renk.lightened(0.2),false,0.8)
			draw_rect(r,Color("15263a").lerp(renk,0.1))
			SilahIkon.hd_ciz(self,ikon,r.grow(-0.5))
			return
		# wings behind the slot
		for y in AMBLEM.size():
			var row: String = AMBLEM[y]
			for x in row.length():
				if row[x] == "#" and (x < 5 or x > 11):
					var wx := p.x - 6 + (x if x < 5 else x + 15 + int(bw - 20.0))
					draw_rect(Rect2(wx - 1, p.y + y + 1, 3, 3), KOYU)
		for y in AMBLEM.size():
			var row: String = AMBLEM[y]
			var c := renk.lightened(0.3 - y * 0.05) if y < 6 else renk.darkened((y - 5) * 0.08)
			for x in row.length():
				if row[x] == "#" and (x < 5 or x > 11):
					var wx := p.x - 6 + (x if x < 5 else x + 15 + int(bw - 20.0))
					draw_rect(Rect2(wx, p.y + y + 2, 1, 1), c)
		draw_rect(r.grow(1), KOYU)
		for y in 20:
			draw_rect(Rect2(p.x, p.y + y, bw, 1), renk.darkened(0.55).lerp(renk.darkened(0.8), y / 20.0))
		draw_rect(Rect2(p.x, p.y, bw, 1), renk.lightened(0.4))
		draw_rect(Rect2(p.x, p.y, 1, 20), renk.lightened(0.2))
		draw_rect(Rect2(p.x, p.y + 19, bw, 1), renk.darkened(0.6))
		draw_rect(Rect2(p.x + bw - 1, p.y, 1, 20), renk.darkened(0.6))
		# v5.4: harf yerine silahın simgesi
		if ikon != "" and bw > 20.0 and SilahIkon.resim_var(ikon):
			# v5.42: kullanıcının silah resmi (nearest), oyuncu rengine boyanmadan, çerçevede ortalı
			var tx: Texture2D = SilahIkon.resim(ikon)
			var ts := tx.get_size()
			draw_texture(tx, p + Vector2(floorf((bw - ts.x) / 2.0), floorf((20.0 - ts.y) / 2.0)))
		elif ikon != "":
			SilahIkon.ciz(self, ikon, p + Vector2(1, 1), renk.lightened(0.35) if harf != "" else Color(0.7, 0.66, 0.8), 2.0)
		else:
			var h := harf if harf != "" else "-"
			Mini.yaz(self, h, Vector2(p.x + 6, p.y + 4), renk.lightened(0.45) if harf != "" else Color(0.7, 0.66, 0.8), 2)

	## v5.54: kit çerçeveli silah yuvası: p = iç alanın sol üstü (bw x 20), çerçeve dışarı taşar (9 dilim).
	func _amblem_kit(p: Vector2, renk: Color, harf: String, ikon: String, bw: float) -> void:
		var r := Rect2(p, Vector2(bw, 20))
		if Ayar.evren == 64 and ikon in SilahIkon.SILAH:
			draw_rect(r.grow(2),Color("0a1320"))
			draw_rect(r.grow(1),renk.lightened(0.2),false,0.8)
			draw_rect(r,Color("15263a").lerp(renk,0.1))
			SilahIkon.hd_ciz(self,ikon,r.grow(-0.5))
			return
		for y in 20:
			draw_rect(Rect2(p.x, p.y + y, bw, 1), renk.darkened(0.55).lerp(renk.darkened(0.8), y / 20.0))
		draw_rect(Rect2(p.x, p.y, bw, 1), renk.darkened(0.2))
		if ikon != "" and bw > 20.0 and SilahIkon.resim_var(ikon):
			var tx: Texture2D = SilahIkon.resim(ikon)
			var ts := tx.get_size()
			draw_texture(tx, p + Vector2(floorf((bw - ts.x) / 2.0), floorf((20.0 - ts.y) / 2.0)))
		elif ikon != "":
			SilahIkon.ciz(self, ikon, p + Vector2(1, 1), renk.lightened(0.35) if harf != "" else Color(0.7, 0.66, 0.8), 2.0)
		else:
			var h := harf if harf != "" else "-"
			Mini.yaz(self, h, Vector2(p.x + 6, p.y + 4), renk.lightened(0.45) if harf != "" else Color(0.7, 0.66, 0.8), 2)
		Gosterge.dilim(self, "cerceve_kare", Rect2(r.position - Vector2(3, 4), r.size + Vector2(6, 8)))


## Boss bars: [x, y, w, fill, chip, flash, dead, tek] each.
class Cubuklar extends Node2D:
	var liste: Array = []

	func _kit(b: Array) -> void:
		var x: float = b[0]
		var w: float = b[2]
		var f: float = b[3]
		var chip: float = b[4]
		var dead: bool = b[6]
		var tek: bool = b.size() > 7 and b[7]
		var ad := "cubuk_patron" if tek else "cubuk_ince"
		var fr := Gosterge.ht(ad)
		var fs := fr.get_size()
		var ic: Array = Gosterge.IC[ad]
		var fx := floorf(x + w / 2.0 - fs.x / 2.0) if tek else x - 4.0
		if tek:
			fx = maxf(fx, Gosterge.BOS_SOL + 2.0)       # silah / ısı çerçevesine binmesin
		var fw: float = fs.x if tek else w + 8.0
		var fy := 10.0 if tek else 14.0
		var ix := fx + float(ic[0])
		var iy := fy + float(ic[1])
		var iw := fw - float(ic[0]) - (fs.x - float(ic[2]))
		var ih := float(ic[3] - ic[1])
		draw_rect(Rect2(ix, iy, iw, ih), Color("3a1a20") if dead else Color(0.14, 0.08, 0.18))
		if chip > f:
			draw_rect(Rect2(ix + roundf(iw * f), iy, roundf(iw * (chip - f)), ih), Color(1.0, 0.95, 0.85, 0.9))
		var px := roundf(iw * f)
		if px > 0:
			var kirmizi: bool = f > 0.5 and not b[5]
			var tx := Gosterge.ht("patron_dolgu") if kirmizi else Gosterge.ht("patron_dolgu_gri")
			var c := Color.WHITE
			if b[5]:
				c = Color("fff6e0")
			elif f <= 0.25:
				c = Color("ffe060")
			elif f <= 0.5:
				c = Color("ffa030")
			var ts := tx.get_size()
			draw_texture_rect_region(tx, Rect2(ix, iy, px, ih), Rect2(0, 0, ts.x * f, ts.y), c)
		if Ayar.evren == 64:
			draw_rect(Rect2(ix, iy, px, 1), Color(1,1,1,0.42))
			for bolme in range(1, 10 if tek else 4):
				var sinir := ix + roundf(iw * bolme / (10.0 if tek else 4.0))
				draw_rect(Rect2(sinir,iy,0.75,ih),Color(0.04,0.02,0.09,0.75))
		if tek:
			draw_texture(fr, Vector2(fx, fy))
		else:
			Gosterge.dilim(self, ad, Rect2(fx, fy, fw, fs.y))

	func _draw() -> void:
		for b in liste:
			if not Gosterge.ESKI_HUD_V554 and Gosterge.ht("cubuk_ince") != null and Gosterge.ht("patron_dolgu") != null:
				_kit(b)
				continue
			var x: float = b[0]
			var y: float = b[1]
			var w: float = b[2]
			var f: float = b[3]
			var chip: float = b[4]
			var dead: bool = b[6]
			draw_rect(Rect2(x - 1, y - 1, w + 2, 7), KOYU)
			draw_rect(Rect2(x, y, w, 5), Color("3a1a20") if dead else Color(0.14, 0.08, 0.18))
			draw_rect(Rect2(x, y + 4, w, 1), Color(0, 0, 0, 0.3))
			if chip > f:
				draw_rect(Rect2(x + roundf(w * f), y, roundf(w * (chip - f)), 5), Color(1.0, 0.95, 0.85, 0.9))
			var c: Color = Color("fff6e0") if b[5] else (Color("ff4a50") if f > 0.5 else (Color("ffa030") if f > 0.25 else Color("ffe060")))
			var fw := roundf(w * f)
			if fw > 0:
				draw_rect(Rect2(x, y, fw, 5), c.darkened(0.3))
				draw_rect(Rect2(x, y, fw, 3), c)
				draw_rect(Rect2(x, y, fw, 1), c.lightened(0.5))
				draw_rect(Rect2(x + fw - 1, y, 1, 5), c.lightened(0.3))
			for k in range(1, 8):
				draw_rect(Rect2(x + roundf(w * k / 8.0), y + 3, 1, 2), Color(0, 0, 0, 0.35))


## A ribbon behind a message: dark band, thin warm lines, fading ends.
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
var cubuk_ciz: Cubuklar
var bar_name: Yazi
var chip_tek := 1.0
var chip_seg: Array[float] = [1.0, 1.0, 1.0, 1.0]
const BAR_W := 150.0
## v1.6: one bar per boss weapon (boss.parcalar), name under each
var seg_name: Array[Yazi] = []
var seg_flash: Array[int] = []
var seg_hp: Array[int] = []
const SEG_GAP := 8.0
const SEG_W := 186.0       # all weapon bars together
const BOS_SOL := 96.0 if ESKI_HUD_V554 else 128.0      # v3.7: the HUD's left corner ends here...
const BOS_SAG := 90.0 if ESKI_HUD_V554 else 100.0   # v5.54: kit paneli sağ grubu genişletti


func _ready() -> void:
	layer = 5
	perde = ColorRect.new()
	perde.color = Color(0.03, 0.02, 0.08, 0.55)
	perde.size = Dunya.VIEW
	perde.visible = false
	add_child(perde)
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
	cubuk_ciz = Cubuklar.new()
	add_child(cubuk_ciz)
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
	bar_name = Yazi.new()
	bar_name.hiza = Yazi.Hiza.ORTA
	bar_name.position = Vector2(ORTA, 1)
	bar_name.color = Color("ffb0a0")
	bar_name.visible = false
	add_child(bar_name)
	for i in 4:
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		y.visible = false
		add_child(y)
		seg_name.append(y)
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
	u.boss_var = bar_name.visible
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
	ust.queue_redraw()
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


func _boss_bar() -> void:
	var b = dunya.patron
	var on: bool = b != null and is_instance_valid(b) and "max_hp" in b and b.max_hp > 0 and b.hp > 0 \
			and not b.is_queued_for_deletion()
	var parts: Array = b.parcalar if on and "parcalar" in b else []
	bar_name.visible = on
	for i in seg_name.size():
		seg_name[i].visible = i < parts.size()
	var liste: Array = []
	cubuk_ciz.liste = liste
	# v12.20: tek oyunculu HD düzende patron çubukları silah ve ısı göstergesinin sağında kalır
	var genis_hd := Ayar.evren == 64 and not ust2
	var orta := 270.0 if genis_hd else ORTA
	bar_name.position.x = orta
	# the player's part of the top gives way to the boss's name and bars
	if not on:
		cubuk_ciz.queue_redraw()
		chip_tek = 1.0
		for i in chip_seg.size():
			chip_seg[i] = 1.0
		return
	bar_name.text = str(b.get("boss_adi")) if b.get("boss_adi") != null else ""
	if parts.is_empty():
		var f := clampf(float(b.hp) / b.max_hp, 0.0, 1.0)
		chip_tek = maxf(f, chip_tek - 0.006) if chip_tek > f else f
		liste.append([orta - BAR_W / 2, 17.0, BAR_W, f, chip_tek, false, false, true])
		cubuk_ciz.queue_redraw()
		return
	# one short bar per weapon, side by side, its name under it
	var n := parts.size()
	# v3.5: wide enough for the longest name (SOL DOKUNAÇ, ÜST TARET...)
	var en_uzun := 0
	for pp in parts:
		en_uzun = maxi(en_uzun, Yazi.width_of(pp.ad))
	var w := maxf(floorf((SEG_W - SEG_GAP * (n - 1)) / n), float(en_uzun + 4))
	# v3.7: stay between the player's corner (portrait, weapon) and the
	# score / 1UP corner - long names used to push the bars under them
	var yari := minf(ORTA - BOS_SOL, W - (BOS_SOL if ust2 else BOS_SAG) - ORTA)
	if genis_hd:
		yari = 82.0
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
		# Etiketler çevrilmiş genişlikleriyle kendi çubuklarına sığar.
		seg_name[i].position = Vector2(x + floorf(w / 2), 25)
		seg_name[i].text = pp.ad
		seg_name[i].scale.x = minf(1.0, (w + 2.0) / maxi(1, Yazi.width_of(pp.ad)))
		# v3.7: a broken part's name stays readable (it was too dark)
		seg_name[i].color = Color("ffd8c8") if pp.hp > 0 else Color(0.6, 0.52, 0.64)
	cubuk_ciz.queue_redraw()


func show_title(title: String, subtitle := "") -> void:
	if dunya and dunya.bolum_no in [12,16,19] and Ayar.evren_modu == 0 and subtitle != "":
		var kod := {12:"ARŞİV",16:"DÖNÜŞ",19:"GELECEK"}
		var etiket := Dil.cevir(str(kod[dunya.bolum_no]))
		subtitle = "%s  /  %s" % [etiket, Dil.cevir(subtitle)]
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
	center.position = Vector2(ORTA, not_y)
	center.text = text
	sub.text = ""
	_kurdele(kurdele, text, Yazi.KUCUK, not_y)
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
	var satir := 0
	func _ready() -> void:
		for i in 4:
			var y := Yazi.new()
			y.hiza = Yazi.Hiza.ORTA
			y.position = Vector2(112,[12,44,78,111][i])
			y.text = ["DURAKLATILDI","DEVAM","ANA MENÜ","ESC / START"][i]
			y.color = Color("ffcf7b") if i==0 else (Color("a9c6d4") if i==3 else Color.WHITE)
			add_child(y)
	func alan(i:int) -> Rect2:
		return Rect2(15,35+i*34,194,28)
	func bul(p:Vector2) -> int:
		for i in 2:
			if alan(i).has_point(p-position):
				return i
		return -1
	func sec(i:int) -> void:
		satir=i
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(0,0,224,132),Color("091525f9"))
		draw_rect(Rect2(0,0,224,132),Color("60869b"),false,1.0)
		draw_rect(Rect2(70,0,84,2),Color("ff953e"))
		for i in 2:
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
			y.position = Vector2(ORTA, 40 + i * 12)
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
	for y in _kart_satir:
		w = maxf(w, Yazi.width_of(y.text))
	w = minf(w + 24.0, W - 8.0)
	var zemin = kart.get_node("Zemin")
	zemin.position = Vector2(floorf(ORTA - w / 2.0), 36)
	zemin.boyut = Vector2(w, 40 if h != "" else 28)
	zemin.queue_redraw()
	if _arma:
		_arma.hide()
	var grup := ARMALAR.find(taraf)
	if Ayar.evren == 64 and grup >= 0 and w + 80 <= W - 8:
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
