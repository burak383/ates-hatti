## v3.6 redesign: a "START'A BAS" page, metal-framed panels with a title
## plate, an animated selection bar, button hints, a shine running over
## the logo, drifting clouds, a flash on start.
## Title screen (v1.5): a living sunset scene (drifting mountains and hills,
## rising sparks, the hero on a rock), the fire logo and a menu:
##   BAŞLA, BÖLÜM (once a later level is unlocked), ZORLUK, AYARLAR,
##   KONTROLLER, ÇIKIŞ
## Up/down chooses, left/right changes a value, START or jump confirms,
## SELECT, fire or Esc goes back. main.gd creates it and listens to `secim`
## ("basla" or "cikis").
## v5.21-v5.23: ana sayfada TEST BOTU'nun yerini ÖZEL MODLAR sayfası aldı
## (sayfa "modlar"): ARCADE, MEYDAN OKUMA (görev seçici), MAĞAZA (sayfa
## "magaza": krediyle yetenek al / tak), TEK VURUŞ (aç / kapa) ve TEST BOTU.
## ARCADE ve MEYDAN OKUMA seçilince `secim` sinyali "basla" yerine o adı
## taşır (_ozel); Main modu ona göre başlatır. EN İYİLER'de iki arcade
## sayfası da var (ARCADE 1 / 2 OYUNCU).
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
const KARAKTER_ACIKLAMA := {
	"mavi": "Mavi komando: standart asker.",
	"kamuflaj": "Kamuflaj: yeşil-bej boya, aynı komando.",
	"mor": "Mor Muhafız: mor-sarı boya, aynı komando.",
	"oncu07": "Öncü-07: siyah zırh, turuncu omuzluk.",
	"kizil": "Kızıl Muhafız: pelerinli keşif askeri.",
}
var _kar_ptr := [0, 0]              # KARAKTER SEÇ: oyuncu başına gösterilen görünümün sırası
var _kar_spr: Array = []            # [Sprite2D, Sprite2D] önizleme
var pickable := 0               # last level index that can be picked
var level_i := 0
var meydan_i := 0               # v5.21: MEYDAN OKUMA satırında seçili görev (Meydan.LISTE)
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
var ok: Sprite2D
var bilgi: Yazi
var sayfa_kok: Node2D
var karanlik: ColorRect
var kivilcim: Kivilcim
var bulut: Sprite2D
var basbar: Yazi                # "START'A BAS" on the first page
var ipucu: Ipucu                # button hints in the bottom band
var serit: SecimSeridi                # the selection bar
var amblem: Amblem                 # v5.43: logonun arkasındaki kanatlı amblem
var slogan_plaka: SloganPlaka
var plaka_veri := {}               # v5.43: Plakalar'ın ortak verisi
var satir_rect: Array = []         # her satırın plaka dikdörtgeni
var satir_ty := 1.0                # yazının plaka içindeki dikey payı
var satir_ikonlu := false
var satir_kenar := 4.0
var plaka_a: Plakalar
var plaka_b: Plakalar
var giris_atla := false         # main.gd: --menu skips the START page
## v5.32: ilk açılışta ışığa duyarlılık uyarısı (main.gd; test koşularında kapalı) ve
## IŞIK HASSASİYETİ sayfasından geri dönülecek sayfa ("ana", "ayar" ya da "giris")
var uyari_goster := false
var isik_donus := "ayar"
var acilis := 0                 # frames since the panel was opened (slide in)
var flas: ColorRect
var secim2: Yazi                # v3.6: "2 OYUNCU", beside "1 OYUNCU" on the start row
var alti: ColorRect             # (v5.43: kullanılmıyor, eski çizgi)
var jenerik_sayfa := 0          # v4.0: the credits page on show
var jenerik_t := 0
var jenerik_yazilar: Array = []

## v4.0: the credits (the CC-BY / OGA-BY art needs its authors named in the
## game); pages turn by themselves, left / right turns them too
const JENERIK := [
	["ATEŞ HATTI", "Tasarım, kod, bölümler, müzik ve ses: bu oyun için yapıldı",
		"Motor: Godot Engine (MIT)", "Yazı tipi: Jersey 10 / 15 - The Soft Type Project (OFL 1.1)"],
	["KAHRAMAN VE ÇİZİMLER", "KOMANDO: \"Open Gunner\" - Master484 (CC-BY 3.0)",
		"Patronlar, şehir planları: CraftPix.net (ücretsiz)",
		"Endüstri karoları: CraftPix.net (OGA-BY 3.0)",
		"Mermiler: Wenrexa (CC0)  -  Askeri üs: Chasersgaming (CC0)"],
	["ANSIMUZ (LUIS ZUNO)", "Sideview Sci-Fi, Warped, Gothicvania, SunnyLand,",
		"Cyberpunk City 2, Living Tissue, MegaBot, Underwater Diving,",
		"Space Background, Industrial Parallax - CC0 / serbest",
		"Müzikler: bolum5-9, boss5 (CC0)"],
	["OPENGAMEART.ORG", "Dark Fantasy Platformer Bestiary - derleyen Emcee Flesher;",
		"Stephen Challener (Redshrike), Balmer, Calciumtrice, surt, Evert,",
		"Puffalotti, William.Thompsonj (CC-BY / OGA-BY)",
		"Reaperbot, Spidbot, Cyber-Tooth, Space Merc - Emcee Flesher"],
	["TEŞEKKÜRLER", "Dark Winter Background - dlsxjvb1 (CC0)",
		"Ayrıntılı liste: KAYNAKLAR.txt", "Oynadığın için teşekkürler!"],
]

# Logonun üstünden geçen ışık şeridi: `sweep` 0..1 arası ilerledikçe çapraz
# bir bant piksel piksel logoyu aydınlatır.
const LOGO_SHADER := """
shader_type canvas_item;
uniform float sweep = -1.0;
void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float d = (px.x + px.y * 0.6) / (size.x + size.y * 0.6) - sweep;
	vec4 c = texture(TEXTURE, UV);
	float band = step(abs(d), 0.018) + 0.5 * step(abs(d - 0.04), 0.008);
	COLOR = vec4(mix(c.rgb, vec3(1.0, 0.98, 0.85), band * 0.75 * c.a), c.a) * COLOR;
}
"""


## v5.43: metal plaka stili. Koyu çelik plakalar, perçinler, eğimli kenarlar;
## seçili satır kırmızı plaka + sarı-siyah tehlike şeridi + ▶. Ana menü ve alt
## sayfalar aynı çizimi kullanır (Plakalar + SecimSeridi). Yanıp sönme yok:
## seçim değişince kırmızı plaka 2-3 karede yumuşakça kayar.

## Küçük piksel ikonlar (9x9; '#' dolu). Ana menü satırlarının solunda durur.
const IKON := {
	"oynat": ["#........", "###......", "#####....", "#######..", "#########", "#######..", "#####....", "###......", "#........"],
	"kisiler": [".##...##.", "####.####", "####.####", ".##...##.", "#####.###", "#####.###", "#####.###", ".........", "........."],
	"nisan": ["....#....", "..#####..", ".#..#..#.", ".#.....#.", "####.####", ".#.....#.", ".#..#..#.", "..#####..", "....#...."],
	"disli": ["....#....", ".#.###.#.", ".#######.", "..##.##..", "###...###", "..##.##..", ".#######.", ".#.###.#.", "....#...."],
	"liste": [".........", "##.######", "##.######", ".........", "##.######", "##.######", ".........", "##.######", "##.######"],
	"guc": ["....#....", "....#....", ".#..#..#.", "#...#...#", "#...#...#", "#.......#", ".#.....#.", "..#####..", "........."],
	"kafatasi": [".#######.", "#########", "##.###.##", "##.###.##", "#########", ".###.###.", "..#####..", "..#.#.#..", "........."],
	"kisi": ["..#####..", ".#######.", ".#######.", ".#######.", "..#####..", ".........", ".#######.", "#########", "#########"],
	"kupa": ["#########", "#.#####.#", "#.#####.#", ".#######.", "..#####..", "...###...", "....#....", "...###...", "..#####.."],
	"kumanda": [".........", ".#######.", "##.#.#.##", "#.###.#.#", "##.#.#.##", "#########", "#.##.##.#", ".#.....#.", "........."],
	"yildiz": ["....#....", "....#....", "...###...", "#########", ".#######.", "..#####..", "..##.##..", ".##...##.", ".#.....#."],
}
## Ana menü satırı -> ikon
const IKON_SATIR := {
	"basla": "oynat", "bolum": "nisan", "zorluk": "kafatasi", "gorunum": "kisi", "enler": "kupa", "ayarlar": "disli",
	"kontrol": "kumanda", "jenerik": "liste", "modlar": "yildiz", "cikis": "guc",
}
const CELIK_YAZI := Color("e6dfcf")


static func _bit(c: CanvasItem, ad: String, p: Vector2, renk: Color) -> void:
	var s: Array = IKON[ad]
	for y in s.size():
		var satir_s: String = s[y]
		var x := 0
		while x < satir_s.length():
			if satir_s[x] == "#":
				var x1 := x
				while x1 < satir_s.length() and satir_s[x1] == "#":
					x1 += 1
				c.draw_rect(Rect2(p.x + x, p.y + y, x1 - x, 1), renk)
				x = x1
			else:
				x += 1


## Köşeleri 1 piksel kırpılmış dolu dikdörtgen.
static func _yuvarlak(c: CanvasItem, r: Rect2, renk: Color) -> void:
	c.draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), renk)
	c.draw_rect(Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), renk)


## Sarı-siyah tehlike şeridi (taralı, "/" yönünde), `r` içine.
static func _serit(c: CanvasItem, r: Rect2, sari := Color("f4c01c"), siyah := Color("1c1208")) -> void:
	var h := int(r.size.y)
	var w := int(r.size.x)
	for yy in h:
		var x := 0
		while x < w:
			var bant := (x + (h - yy) + 30) / 3
			var son := mini(w, (bant + 1) * 3 - (h - yy) - 30)
			if son <= x:
				son = x + 1
			c.draw_rect(Rect2(r.position.x + x, r.position.y + yy, son - x, 1), sari if bant % 2 == 0 else siyah)
			x = son


## Panel (v5.43): koyu çelik levha; üst/sol açık, alt/sağ koyu eğim, köşe perçinleri,
## üst kenarda başlık plakası (iki ucunda tehlike şeridi).
class Kutu extends Node2D:
	var boyut := Vector2(200, 100)
	var baslik := ""
	var cizilsin := true        # ana menüde panel yok, yalnız plakalar

	func _draw() -> void:
		if not cizilsin:
			return
		var w := boyut.x
		var h := boyut.y
		draw_rect(Rect2(3, 3, w, h), Color(0, 0, 0, 0.4))
		var n := int(h)
		for y in n:
			var k := float(y) / maxf(1.0, h - 1.0)
			draw_rect(Rect2(2, y, w - 4, 1), Color(0.17, 0.18, 0.21, 0.95).lerp(Color(0.07, 0.07, 0.1, 0.95), k))
		for y in range(3, n - 3, 2):
			draw_rect(Rect2(3, y, w - 6, 1), Color(1, 1, 1, 0.025))
		var koyu := Color(0.02, 0.02, 0.04)
		draw_rect(Rect2(2, 0, w - 4, 1), koyu)
		draw_rect(Rect2(2, h - 1, w - 4, 1), koyu)
		draw_rect(Rect2(0, 2, 1, h - 4), koyu)
		draw_rect(Rect2(w - 1, 2, 1, h - 4), koyu)
		draw_rect(Rect2(1, 1, 1, 1), koyu)
		draw_rect(Rect2(w - 2, 1, 1, 1), koyu)
		draw_rect(Rect2(1, h - 2, 1, 1), koyu)
		draw_rect(Rect2(w - 2, h - 2, 1, 1), koyu)
		var ust := Color(0.66, 0.68, 0.74)
		var alt := Color(0.1, 0.1, 0.13)
		draw_rect(Rect2(2, 1, w - 4, 1), ust)
		draw_rect(Rect2(2, h - 2, w - 4, 1), alt)
		for y in range(2, n - 2):
			var c := ust.lerp(alt, float(y) / h)
			draw_rect(Rect2(1, y, 1, 1), c)
			draw_rect(Rect2(w - 2, y, 1, 1), c.darkened(0.3))
		draw_rect(Rect2(3, 2, w - 6, 1), Color(1, 1, 1, 0.1))
		for p in [Vector2(4, 4), Vector2(w - 6, 4), Vector2(4, h - 6), Vector2(w - 6, h - 6)]:
			draw_rect(Rect2(p, Vector2(2, 2)), Color(0.12, 0.12, 0.16))
			draw_rect(Rect2(p, Vector2(1, 1)), Color(0.85, 0.87, 0.92))
		if baslik != "":
			var tw := Yazi.width_of(baslik) + 30
			var x0 := floorf((w - tw) / 2.0)
			draw_rect(Rect2(x0 - 1, -7, tw + 2, 14), koyu)
			draw_rect(Rect2(x0, -6, tw, 12), Color(0.2, 0.21, 0.25))
			draw_rect(Rect2(x0, -6, tw, 1), ust)
			draw_rect(Rect2(x0 + 12, -5, tw - 24, 10), Color(0.08, 0.08, 0.11))
			BaslikEkrani._serit(self, Rect2(x0 + 1, -5, 10, 10))
			BaslikEkrani._serit(self, Rect2(x0 + tw - 11, -5, 10, 10))


## Seçili olmayan satırların koyu metal plakaları ve (katman 1) satır ikonları.
## `d`: {rects: Array[Rect2], ikon: Array[String], secili: int, ana: bool, yarim: int}
class Plakalar extends Node2D:
	var d: Dictionary = {}
	var katman := 0             # 0: plakalar (seçim plakasının altında), 1: ikonlar (üstünde)

	static func yarimlar(r: Rect2) -> Array:
		var w1 := floorf(r.size.x / 2.0) - 1.0
		return [Rect2(r.position, Vector2(w1, r.size.y)),
			Rect2(r.position.x + w1 + 2.0, r.position.y, r.size.x - w1 - 2.0, r.size.y)]

	func _plaka(r: Rect2, isik: float) -> void:
		var x := r.position.x
		var y := r.position.y
		var w := r.size.x
		var h := r.size.y
		var koyu := Color(0.02, 0.02, 0.04)
		BaslikEkrani._yuvarlak(self, r, koyu)
		var ust := Color(0.58, 0.6, 0.66).lightened(isik)
		var a := Color(0.34, 0.35, 0.4).lightened(isik)
		var b := Color(0.17, 0.17, 0.21).lightened(isik)
		for j in range(1, int(h) - 1):
			var k := float(j) / maxf(1.0, h - 1.0)
			draw_rect(Rect2(x + 1, y + j, w - 2, 1), a.lerp(b, k))
		draw_rect(Rect2(x + 2, y + 1, w - 4, 1), ust)
		draw_rect(Rect2(x + 1, y + 2, 1, h - 4), ust.darkened(0.15))
		draw_rect(Rect2(x + 2, y + h - 2, w - 4, 1), Color(0.09, 0.09, 0.12))
		draw_rect(Rect2(x + w - 2, y + 2, 1, h - 4), Color(0.11, 0.11, 0.14))
		# çizikler (sabit, rastgele görünür)
		for i in int(w / 17.0):
			var sx := x + 6 + ((i * 53 + int(y) * 7) % int(maxf(8.0, w - 12)))
			draw_rect(Rect2(sx, y + 3 + ((i * 5 + int(y)) % int(maxf(1.0, h - 6))), 3, 1), Color(1, 1, 1, 0.07))
		# perçinler
		for p in [Vector2(x + 2, y + 2), Vector2(x + w - 3, y + 2)]:
			draw_rect(Rect2(p, Vector2(1, 1)), Color(0.95, 0.95, 1.0, 0.85))
			draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 1)), Color(0, 0, 0, 0.5))

	func _draw() -> void:
		var rects: Array = d.get("rects", [])
		var secili: int = d.get("secili", -1)
		var ana: bool = d.get("ana", false)
		var yarim: int = d.get("yarim", 0)
		for i in rects.size():
			var r: Rect2 = rects[i]
			if katman == 0:
				if ana and i == 0:
					var yl: Array = yarimlar(r)
					for hh in 2:
						_plaka(yl[hh], 0.05 if (hh == yarim and secili != 0) else (0.0 if hh == yarim else -0.04))
				else:
					_plaka(r, 0.0)
			else:
				var ad: String = d.ikon[i]
				if ad == "":
					continue
				var on := i == secili
				var renk := Color("fff2a0") if on else BaslikEkrani.CELIK_YAZI
				var oy := floorf((r.size.y - 9.0) / 2.0)
				if ana and i == 0:
					var yl2: Array = yarimlar(r)
					for hh in 2:
						var rk := renk
						if hh == 0 and on and yarim == 0:
							continue      # ▶ zaten seçili plakada; çift ok görünmesin
						if hh != yarim:
							rk = BaslikEkrani.CELIK_YAZI.darkened(0.45)
						BaslikEkrani._bit(self, "oynat" if hh == 0 else "kisiler",
							Vector2(yl2[hh].position.x + 10, yl2[hh].position.y + oy), rk)
				else:
					BaslikEkrani._bit(self, ad, Vector2(r.position.x + 10, r.position.y + oy), renk)


## Seçili satır: kırmızı plaka, sağ ucunda sarı-siyah tehlike şeridi, solda ▶.
## Hedef değişince 2-3 karede yumuşakça kayar (flaş yok).
class SecimSeridi extends Node2D:
	var boyut := Vector2(100, 11)
	var t := 0
	var hedef := Rect2()
	var ilk := true

	func hedef_ayarla(r: Rect2) -> void:
		hedef = r
		if ilk:
			ilk = false
			position = r.position
			boyut = r.size
		queue_redraw()

	func adim() -> void:
		if ilk:
			return
		if (hedef.position - position).length() > 0.6 or (hedef.size - boyut).length() > 0.6:
			position = position.lerp(hedef.position, 0.55)
			boyut = boyut.lerp(hedef.size, 0.55)
			if (hedef.position - position).length() < 1.0 and (hedef.size - boyut).length() < 1.0:
				position = hedef.position
				boyut = hedef.size
		queue_redraw()

	func _draw() -> void:
		var w := roundf(boyut.x)
		var h := roundf(boyut.y)
		draw_set_transform(Vector2(roundf(position.x) - position.x, roundf(position.y) - position.y))
		var koyu := Color(0.1, 0.01, 0.01)
		BaslikEkrani._yuvarlak(self, Rect2(0, 0, w, h), koyu)
		for j in range(1, int(h) - 1):
			var k := float(j) / maxf(1.0, h - 1.0)
			draw_rect(Rect2(1, j, w - 2, 1), Color("d8372a").lerp(Color("7a1410"), k))
		draw_rect(Rect2(2, 1, w - 4, 1), Color("ff9468"))
		draw_rect(Rect2(1, 2, 1, h - 4), Color("ff7a52"))
		draw_rect(Rect2(2, h - 2, w - 4, 1), Color("4a0b09"))
		draw_rect(Rect2(w - 2, 2, 1, h - 4), Color("5a0d0b"))
		# tehlike şeridi
		var sw := 14.0 if w > 120 else 9.0
		BaslikEkrani._serit(self, Rect2(w - sw - 2, 2, sw, h - 4))
		draw_rect(Rect2(w - sw - 3, 2, 1, h - 4), koyu)
		# ▶ (hafif 1 piksel nefes; ARKA PLAN SAKİN'de sabit)
		var oy := 0 if Erisim.sakin() else ((t >> 4) & 1)
		var ay := floorf((h - 7.0) / 2.0)
		for c in 4:
			draw_rect(Rect2(3 + c + oy, ay + c, 1, 7 - 2 * c), Color("fff2a0"))


## Logonun arkasındaki kanatlı amblem (koordinatlar logonun merkezine göre):
## yanlarda gri-kırmızı kanatlar, sözcük boşluğunda yıldız ve rütbe şevronları.
class Amblem extends Node2D:
	const YILDIZ := ["......#......", ".....###.....", ".....###.....", "#############", ".###########.",
		"..#########..", "...#######...", "...#######...", "..####.####..", "..###...###..", ".###.....###.", ".##.......##."]

	## Bir kanat tüyü: x0'dan x1'e (dışa doğru) üst/alt kenar doğrusal değişir.
	func _tuy(yon: float, x0: float, x1: float, a0: float, b0: float, a1: float, b1: float, renk: Color) -> void:
		var koyu := Color(0.03, 0.02, 0.05)
		var n := int(absf(x1 - x0))
		for pas in 2:
			for i in n:
				var k := float(i) / maxf(1.0, n - 1.0)
				var ya := roundf(lerpf(a0, a1, k))
				var yb := roundf(lerpf(b0, b1, k))
				var px := (x0 + i) if yon > 0 else (-x0 - i - 1)
				if pas == 0:
					draw_rect(Rect2(px, ya - 1, 1, yb - ya + 3), koyu)
				else:
					draw_rect(Rect2(px, ya, 1, yb - ya + 1), renk)
					draw_rect(Rect2(px, ya, 1, 1), renk.lightened(0.4))
					draw_rect(Rect2(px, yb, 1, 1), renk.darkened(0.4))

	func _draw() -> void:
		var celik := Color(0.55, 0.58, 0.65)
		var kirmizi := Color(0.86, 0.22, 0.16)
		for yon in [-1.0, 1.0]:
			# arkadan öne: gri tüyler, sonra kırmızılar (uca doğru incelir)
			_tuy(yon, 148, 206, -26, -14, -36, -32, celik.darkened(0.2))
			_tuy(yon, 148, 198, -18, -6, -27, -24, celik)
			_tuy(yon, 148, 212, -12, 0, -22, -17, kirmizi)
			_tuy(yon, 148, 206, -4, 8, -13, -9, kirmizi.darkened(0.12))
			_tuy(yon, 148, 198, 4, 14, -4, 0, kirmizi.darkened(0.25))
		# sözcük boşluğu: x -13..+3 (merkez -5); yıldız üstte, altında şevronlar
		var cx := -5.0
		for ch in 3:
			var oy := -23.0 + ch * 5.0
			for pas in 2:
				for r in 7:
					var col := Color(0.03, 0.02, 0.05) if pas == 0 else (celik if ch != 1 else kirmizi)
					if pas == 1 and r == 0:
						col = col.lightened(0.35)
					var g := 1 if pas == 0 else 0
					draw_rect(Rect2(cx - 7 + r - g, oy + r - g, 2 + 2 * g, 1 + 2 * g), col)
					draw_rect(Rect2(cx + 6 - r - g, oy + r - g, 2 + 2 * g, 1 + 2 * g), col)
		var gold := Color("ffcc33")
		var yy := -35.0
		for pas in 2:
			for y in YILDIZ.size():
				var s: String = YILDIZ[y]
				for x in s.length():
					if s[x] != "#":
						continue
					var p := Vector2(cx - 6 + x, yy + y)
					if pas == 0:
						draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(0.05, 0.02, 0.0))
					else:
						draw_rect(Rect2(p, Vector2(1, 1)), gold if y < 6 else gold.darkened(0.2))


## Sloganın durduğu çelik plaka: iki ucunda sarı-siyah şerit, ortası koyu alan.
class SloganPlaka extends Node2D:
	var yazi: Yazi

	func _draw() -> void:
		if yazi == null:
			return
		var tw := Yazi.width_of(yazi.text, Yazi.KUCUK, 1, 1)
		var w := float(tw + 50)
		var h := 13.0
		var x := floorf(Level.VIEW.x / 2.0 - w / 2.0)
		var koyu := Color(0.02, 0.02, 0.04)
		BaslikEkrani._yuvarlak(self, Rect2(x, 0, w, h), koyu)
		for j in range(1, int(h) - 1):
			draw_rect(Rect2(x + 1, j, w - 2, 1), Color(0.4, 0.41, 0.46).lerp(Color(0.18, 0.18, 0.22), float(j) / h))
		draw_rect(Rect2(x + 2, 1, w - 4, 1), Color(0.7, 0.72, 0.78))
		BaslikEkrani._serit(self, Rect2(x + 3, 2, 11, h - 4))
		BaslikEkrani._serit(self, Rect2(x + w - 14, 2, 11, h - 4))
		draw_rect(Rect2(x + 14, 2, w - 28, h - 4), Color(0.06, 0.06, 0.09))
		draw_rect(Rect2(x + 14, 2, w - 28, 1), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(x + 14, h - 3, w - 28, 1), Color(1, 1, 1, 0.1))


## Button hints: coloured buttons with their letters, then what they do.
class Ipucu extends Node2D:
	var ogeler: Array = []      # [button text, colour, label]
	var yazilar: Array = []

	func kur(liste: Array) -> void:
		ogeler = liste
		for y in yazilar:
			y.queue_free()
		yazilar.clear()
		var genis := 0.0
		for o in ogeler:
			genis += maxf(9.0, Yazi.width_of(o[0]) + 5) + 3 + Yazi.width_of(o[2]) + 12
		var x := -floorf((genis - 12) / 2.0)
		for o in ogeler:
			var bw := maxf(9.0, Yazi.width_of(o[0]) + 5)
			var b := Yazi.new()
			b.text = o[0]
			b.hiza = Yazi.Hiza.ORTA
			b.position = Vector2(x + floorf(bw / 2.0), -1)
			b.color = Color(0.05, 0.03, 0.08)
			b.cerceve = false
			add_child(b)
			yazilar.append(b)
			var e := Yazi.new()
			e.text = o[2]
			e.position = Vector2(x + bw + 3, -1)
			e.color = Color("d6cdee")
			add_child(e)
			yazilar.append(e)
			o.append(x)
			o.append(bw)
			x += bw + 3 + Yazi.width_of(o[2]) + 12
		queue_redraw()

	func _draw() -> void:
		for o in ogeler:
			if o.size() < 5:
				continue
			var x: float = o[3]
			var bw: float = o[4]
			var c: Color = o[1]
			draw_rect(Rect2(x + 1, -1, bw - 2, 11), c.darkened(0.5))
			draw_rect(Rect2(x, 0, bw, 9), c.darkened(0.5))
			draw_rect(Rect2(x + 1, 0, bw - 2, 9), c)
			draw_rect(Rect2(x + 2, 0, bw - 4, 1), c.lightened(0.45))
			draw_rect(Rect2(x + 1, 8, bw - 2, 1), c.darkened(0.25))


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
	amblem = Amblem.new()
	amblem.position = Vector2(ORTA, -60)
	add_child(amblem)
	logo = Sprite2D.new()
	logo.texture = load("res://assets/baslik.png")
	logo.position = Vector2(ORTA, -60)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = LOGO_SHADER
	logo.material = sm
	add_child(logo)
	# v5.43: slogan çelik, şeritli bir plakanın içinde (SloganPlaka)
	slogan_plaka = SloganPlaka.new()
	slogan_plaka.position = Vector2(0, 73)
	add_child(slogan_plaka)
	slogan = _yazi("MAKİNE ORDUSUNA KARŞI TEK BAŞINA", Vector2(ORTA, 2), Color("ffe3c0"), slogan_plaka)
	slogan.hiza = Yazi.Hiza.ORTA
	slogan.aralik = 1
	slogan_plaka.yazi = slogan
	var ver := _yazi(surum, Vector2(W - 5, 229), Color(0.75, 0.68, 0.9, 0.7))
	ver.hiza = Yazi.Hiza.SAG
	var bant := ColorRect.new()
	bant.color = Color(0.03, 0.02, 0.07, 0.62)
	bant.position = Vector2(0, 208)
	bant.size = Vector2(W, H - 208)
	add_child(bant)
	bant.color = Color(0.03, 0.02, 0.07, 0.72)
	var cizgi := ColorRect.new()
	cizgi.color = Color(1.0, 0.7, 0.4, 0.5)
	cizgi.position = Vector2(0, 208)
	cizgi.size = Vector2(W, 1)
	add_child(cizgi)
	bilgi = _yazi("", Vector2(ORTA, 212), Color("e8def8"))
	bilgi.hiza = Yazi.Hiza.ORTA
	ipucu = Ipucu.new()
	ipucu.position = Vector2(ORTA, 229)
	add_child(ipucu)
	basbar = _yazi("START'A BAS", Vector2(ORTA, 132), SARI)
	basbar.hiza = Yazi.Hiza.ORTA
	basbar.boyut = Yazi.BUYUK
	basbar.golge = true
	basbar.visible = false
	sayfa_kok = Node2D.new()
	add_child(sayfa_kok)
	flas = ColorRect.new()
	flas.color = Color(1, 0.95, 0.85, 0)
	flas.size = Vector2(W, H)
	add_child(flas)
	karanlik = ColorRect.new()
	karanlik.color = Color(0, 0, 0, 1)
	karanlik.size = Vector2(W, H)
	add_child(karanlik)
	held = input_source.call() if input_source.is_valid() else 0
	_sayfa_kur("uyari" if uyari_goster else ("ana" if giris_atla else "giris"))
	# test: --baslik-sayfa ayar|kontrol|jenerik|isik|uyari opens that page
	var a := OS.get_cmdline_user_args()
	var bi := a.find("--baslik-sayfa")
	if bi >= 0 and bi + 1 < a.size():
		_sayfa_kur(a[bi + 1])
		# v5.44 test: --enler-sekme N başarım sayfası (5 = ilk başarım sayfası)
		var ei := a.find("--enler-sekme")
		if ei >= 0 and ei + 1 < a.size() and a[bi + 1] == "enler":
			enler_sekme = int(a[ei + 1])
			_enler_goster()
	# test (v5.43): --baslik-satir N seçili satırı belirler, --baslik-iki 2 OYUNCU'yu seçer (kaydedilmez)
	if a.has("--baslik-iki"):
		Ayar.oyuncu_sayisi = 2
		serit.ilk = true
		_guncelle()
	var si := a.find("--baslik-satir")
	if si >= 0 and si + 1 < a.size() and not ids.is_empty():
		satir = clampi(int(a[si + 1]), 0, ids.size() - 1)
		serit.ilk = true
		_guncelle()


func _yazi(s: String, p: Vector2, c := Color.WHITE, parent: Node = null) -> Yazi:
	var y := Yazi.new()
	y.text = s
	y.position = p
	y.color = c
	(parent if parent else self).add_child(y)
	return y


## Sky, drifting mountains and hills, a strip of grass, a pine, the hero on a rock.
func _sahne() -> void:
	# v5.42: ana menü arka planı kızıl ay + kale resmi (kullanıcı çizimi, assets/v543/menu/ay.png);
	# resim yoksa eski gökyüzü / dağ / zemin sahnesi kalır.
	var ay_var := ResourceLoader.exists(MENU_AY)
	var eski: Array = []
	var gok := Sprite2D.new()
	gok.texture = load("res://assets/bg/gok.png")
	gok.centered = false
	add_child(gok)
	eski.append(gok)
	if ay_var:
		var ay := Sprite2D.new()
		ay.texture = load(MENU_AY)
		ay.centered = false
		add_child(ay)
		ay.add_child(_gradyan(Color(0.02, 0.01, 0.05, 0.6), Color(0.02, 0.01, 0.05, 0.0), Rect2(0, 0, W, 90)))
		ay.add_child(_gradyan(Color(0.02, 0.01, 0.05, 0.0), Color(0.02, 0.01, 0.05, 0.55), Rect2(0, 150, W, 90)))
	bulut = _katman("res://assets/tren/bg/tren_bulut_uzak.png", 20)
	bulut.modulate = Color(1.0, 0.62, 0.66, 0.5)
	eski.append(bulut)
	dag = _katman("res://assets/bg/daglar.png", 118)
	tepe = _katman("res://assets/bg/tepeler.png", 150)
	eski.append(dag)
	eski.append(tepe)
	kivilcim = Kivilcim.new()
	add_child(kivilcim)
	var cam := _sus(Rect2(7, 137, 88, 119), Vector2(52, ZEMIN + 2))
	cam.modulate = Color(0.85, 0.76, 0.86)
	var cam2 := _sus(Rect2(105, 272, 47, 112), Vector2(404, ZEMIN + 2))
	cam2.modulate = Color(0.85, 0.76, 0.86)
	eski.append(cam)
	eski.append(cam2)
	var zemin := TileMapLayer.new()
	zemin.tile_set = load("res://assets/tiles.tres")
	zemin.position = Vector2(0, ZEMIN - 6)
	for x in int(W / 16) + 1:
		zemin.set_cell(Vector2i(x, 0), 0, Vector2i(x % 3, 0))
		for y in range(1, 3):
			zemin.set_cell(Vector2i(x, y), 0, Vector2i(5 + (x + y) % 3, 0))
	add_child(zemin)
	eski.append(zemin)
	var kaya := Sprite2D.new()
	kaya.texture = load("res://assets/cevre/kaya_kucuk.png")
	kaya.centered = false
	kaya.position = Vector2(334, ZEMIN + 2 - 34)
	kaya.modulate = Color(0.93, 0.85, 0.93)
	add_child(kaya)
	kahraman = Sprites.make_sprite()
	kahraman.position = Vector2(359, ZEMIN - 30 - 18)
	add_child(kahraman)
	_kahraman_kare()
	if ay_var:
		for n in eski:
			n.visible = false
		kaya.visible = false
		kahraman_dy = 14.0     # kaya gizlendi: resimdeki zemin taşlarının üstünde dursun
	# v5.42: BAŞLIK ekranı (START'A BAS): asker + kale resmi, yavaşça yana kayar; menüye geçince solar.
	if ResourceLoader.exists(MENU_GIRIS):
		giris_kok = Node2D.new()
		add_child(giris_kok)
		giris_resim = Sprite2D.new()
		giris_resim.texture = load(MENU_GIRIS)
		giris_resim.centered = false
		giris_kok.add_child(giris_resim)
		giris_kok.add_child(_gradyan(Color(0.02, 0.01, 0.05, 0.55), Color(0.02, 0.01, 0.05, 0.0), Rect2(0, 0, 426, 100)))
		giris_kok.add_child(_gradyan(Color(0.02, 0.01, 0.05, 0.0), Color(0.02, 0.01, 0.05, 0.6), Rect2(0, 120, 426, 120)))
		# "START'A BAS" yazısının arkası okunsun diye yumuşak koyu bant
		var kb := Color(0.02, 0.01, 0.05)
		giris_kok.add_child(_gradyan(Color(kb, 0.0), Color(kb, 0.5), Rect2(0, 112, 426, 16)))
		giris_kok.add_child(_gradyan(Color(kb, 0.5), Color(kb, 0.5), Rect2(0, 128, 426, 18)))
		giris_kok.add_child(_gradyan(Color(kb, 0.5), Color(kb, 0.0), Rect2(0, 146, 426, 16)))


## v5.41: menüdeki kahraman, 1. oyuncunun seçtiği görünümde (palet malzemesi dahil).
func _kahraman_kare() -> void:
	var on: String = Gorunum.onek(1)
	if kahraman.material == null or _kahraman_imza != Ayar.gorunum[0]:
		_kahraman_imza = str(Ayar.gorunum[0])
		kahraman.material = Gorunum.malzeme(1)
	Sprites.show(kahraman, (on + "_dur") if on in ["o7", "km"] else (on + "_08_0"), true)


var _kahraman_imza := ""

const MENU_AY := "res://assets/v543/menu/ay.png"
const MENU_GIRIS := "res://assets/v543/menu/giris.png"
var giris_resim: Sprite2D           # v5.42: başlık ekranı resmi (944x240, yatay kayar)
var giris_kok: Node2D
var giris_alfa := 1.0
var kahraman_dy := 0.0


## Dikey gradyan (yukarıdan aşağı `a` -> `b`), `r` dikdörtgenine; ayrı bir Sprite2D çocuğu.
func _gradyan(a: Color, b: Color, r: Rect2) -> Sprite2D:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill_from = Vector2(0, 0)
	tx.fill_to = Vector2(0, 1)
	tx.width = 4
	tx.height = int(r.size.y)
	var sp := Sprite2D.new()
	sp.texture = tx
	sp.centered = false
	sp.position = r.position
	sp.scale = Vector2(r.size.x / 4.0, 1.0)
	return sp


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

## v5.42: mağaza satırı -> silah resmi
const MAGAZA_SILAH := { "y_hazir": "hizli", "y_saglam": "normal", "y_miras": "roket", "y_sogutucu": "alev" }


func _sayfa_kur(ad: String) -> void:
	sayfa = ad
	satir = 0
	# the wide controls panel covers the hero; hide him rather than ghost him
	kahraman.visible = ad != "kontrol" and ad != "jenerik" and ad != "uyari" and ad != "karsec"
	logo.visible = ad != "uyari"
	amblem.visible = logo.visible
	# the settings panel is tall: it takes the tagline's place
	if slogan:
		slogan_plaka.visible = ad == "ana" or ad == "giris"
		slogan_plaka.queue_redraw()
	for c in sayfa_kok.get_children():
		c.queue_free()
	acilis = 0
	serit = null
	basbar.visible = ad == "giris"
	if ad == "giris":
		ids.clear()
		etiketler.clear()
		degerler.clear()
		cubuklar.clear()
		bilgi.text = "Ölümsüz makine ordusu sınırı geçti..."
		ipucu.kur([["START", Color("ffc060"), "BAŞLA"]])
		return
	if ad == "ana":
		ipucu.kur([["A", Color("60d070"), "SEÇ"], ["<>", Color("80b0ff"), "DEĞİŞTİR"]])
	else:
		ipucu.kur([["A", Color("60d070"), "SEÇ"], ["B", Color("ff6060"), "GERİ"], ["<>", Color("80b0ff"), "DEĞİŞTİR"]])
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
			# v3.6: "1 OYUNCU" / "2 OYUNCU" start the game themselves
			# v3.6: one row, two choices side by side: left / right picks,
			# A or START starts with the chosen one
			satirlar = [["basla", "1 OYUNCU"]]
			if pickable > 0:
				satirlar.append(["bolum", "BÖLÜM"])
			satirlar += [["zorluk", "ZORLUK"], ["gorunum", "KARAKTER"], ["enler", "EN İYİLER"], ["ayarlar", "AYARLAR"],
				["kontrol", "KONTROLLER"],
				["modlar", "ÖZEL MODLAR"], ["jenerik", "JENERİK"], ["cikis", "ÇIKIŞ"]]
			# v5.32: IŞIK HASSASİYETİ ana menüde değil (10 satır üst üste biniyordu);
			# AYARLAR'da ve ilk açılış uyarısında duruyor.
			# v5.43: metal plakalar, 12 piksel yüksek, 13 piksel adım. 10 satır sığsın diye
			# JENERİK ile ÇIKIŞ en altta yan yana tek satırda (sol / sağ ile geçilir).
			genislik = 214.0
			adim = 13.0
			ust = 83.0
		"ayar":
			genislik = 236.0
			# v4.0: two pages - the game, then picture and sound
			satirlar = [["dil", "DİL / LANGUAGE"], ["karakter", "KARAKTER"], ["isi", "ISI SİSTEMİ"], ["telsiz", "TELSİZ"],
				["otoates", "OTOMATİK ATEŞ"], ["dmermi", "DÜŞMAN MERMİSİ"], ["egitim", "EĞİTİM"],
				["ayar2", "GÖRÜNTÜ VE SES >"], ["isik", "IŞIK HASSASİYETİ >"], ["geri", "GERİ"]]
			ust = 76.0
			adim = 13.0
		"ayar2":
			genislik = 236.0
			satirlar = [["muzik", "MÜZİK"], ["efekt", "EFEKT"], ["mermi", "MERMİLER"], ["grafik", "GRAFİK"],
				["olcek", "GÖRÜNTÜ"], ["tamekran", "TAM EKRAN"], ["titresim", "TİTREŞİM"], ["donma", "KISA DONMA"], ["geri", "GERİ"]]
			ust = 76.0
			adim = 13.0
		"isik":
			# v5.32: ışığa duyarlı epilepsi için ayrı sayfa (Erisim)
			genislik = 262.0
			satirlar = [["epimod", "EPİLEPSİ GÜVENLİ MOD"], ["flas", "EKRAN FLAŞLARI"], ["yanip", "YANIP SÖNME"],
				["sarsinti", "EKRAN SARSINTISI"], ["parlak", "PARLAK IŞIKLAR"], ["arka", "ARKA PLAN EFEKTLERİ"],
				["geri", "GERİ"]]
			ust = 88.0
			adim = 13.0
		"uyari":
			# v5.32: ilk açılış uyarısı; satırlar altta, metin üstte
			genislik = 394.0
			satirlar = [["uyari_devam", "DEVAM"], ["uyari_ayar", "IŞIK HASSASİYETİ AYARLARI"]]
			ust = 28.0
			adim = 13.0
		"modlar":
			# ÖZEL MODLAR: ana menüdeki TEST BOTU da buraya taşındı.
			genislik = 250.0
			satirlar = [["arcade", "ARCADE"], ["meydan", "MEYDAN OKUMA"], ["magaza", "MAĞAZA"], ["tekvurus", "TEK VURUŞ"], ["testbotu", "TEST BOTU"], ["geri", "GERİ"]]
			ust = 92.0
			adim = 13.0
		"magaza":
			# Her yetenek için bir satır; satır kimliği "y_" + yetenek kimliğidir.
			genislik = 260.0
			for y in Magaza.LISTE:
				satirlar.append(["y_" + str(y.id), str(y.ad)])
			# v5.41: görünümler de buradan alınır (KARAKTER SEÇ'te kullanılır)
			for g in Gorunum.LISTE:
				if str(g.kilit) == "magaza":
					satirlar.append(["g_" + str(g.id), "KARAKTER: " + str(g.ad)])
			satirlar.append(["geri", "GERİ"])
			ust = 66.0
			adim = 13.0
		"karsec":
			# v5.41: KARAKTER SEÇ: oyuncu başına görünüm, altta seçilenin bekleme önizlemesi
			genislik = 300.0
			satirlar = [["k1", "1. OYUNCU"], ["k2", "2. OYUNCU"], ["geri", "GERİ"]]
			ust = 68.0
			adim = 13.0
		"kontrol", "jenerik", "enler":
			genislik = 380.0
			satirlar = [["geri", "GERİ"]]
	satir_adim = adim
	var yuk := roundi(satirlar.size() * adim + 10)
	if ad == "karsec":
		yuk = roundi(satirlar.size() * adim + 10) + 84
	if ad == "uyari":
		yuk = 168
	elif ad == "kontrol" or ad == "jenerik":
		yuk = 118
		ust = 90.0
	elif ad == "enler":
		yuk = 146    # v5.37: 150 -> 146 ve ust 72 -> 65; kutu alttaki ipucu satırını örtüyordu
		ust = 65.0
	kutu = Kutu.new()
	kutu.boyut = Vector2(genislik, yuk)
	kutu.position = Vector2(floorf(ORTA - genislik / 2), ust)
	kutu.baslik = {"ayar": "AYARLAR", "ayar2": "GÖRÜNTÜ VE SES", "isik": "IŞIK HASSASİYETİ", "uyari": "IŞIK UYARISI",
		"kontrol": "KONTROLLER", "jenerik": "JENERİK",
		"enler": "EN İYİLER", "modlar": "ÖZEL MODLAR", "magaza": "MAĞAZA", "karsec": "KARAKTER SEÇ" }.get(ad, "")
	kutu.cizilsin = ad != "ana"
	sayfa_kok.add_child(kutu)
	if kutu.baslik != "":
		var bt := _yazi(kutu.baslik, Vector2(ORTA, ust - 5), Color("ffe6b0"), sayfa_kok)
		bt.hiza = Yazi.Hiza.ORTA
	var x0 := kutu.position.x
	# v5.43: her satırın plaka dikdörtgeni (ortak çizim: Plakalar + SecimSeridi)
	satir_kenar = 0.0 if ad == "ana" else 4.0
	satir_ikonlu = ad == "ana"
	var ph := 11.0 if (ad == "kontrol" or ad == "jenerik" or ad == "enler") else floorf(adim) - 1.0
	satir_ty = floorf((ph - 9.0) / 2.0)
	satir_rect.clear()
	var ikonlar: Array = []
	var cift := ad == "ana"           # sondaki iki satır (JENERİK | ÇIKIŞ) yan yana
	for i in satirlar.size():
		var vr := i - (1 if (cift and i == satirlar.size() - 1) else 0)
		var top := ust + 5.0 + vr * adim
		if ad == "kontrol" or ad == "jenerik" or ad == "enler":
			top = ust + yuk - 18.0
		elif ad == "uyari":
			top = ust + yuk - 5.0 - (satirlar.size() - i) * adim
		var tam := Rect2(x0 + satir_kenar, roundf(top), genislik - 2.0 * satir_kenar, ph)
		if cift and i >= satirlar.size() - 2:
			tam = Plakalar.yarimlar(tam)[i - (satirlar.size() - 2)]
		satir_rect.append(tam)
		ikonlar.append(IKON_SATIR.get(satirlar[i][0], "") if ad == "ana" else "")
	plaka_veri = {"rects": satir_rect, "ikon": ikonlar, "secili": 0, "ana": ad == "ana", "yarim": 0}
	plaka_a = Plakalar.new()
	plaka_a.d = plaka_veri
	sayfa_kok.add_child(plaka_a)
	serit = SecimSeridi.new()
	sayfa_kok.add_child(serit)
	plaka_b = Plakalar.new()
	plaka_b.d = plaka_veri
	plaka_b.katman = 1
	sayfa_kok.add_child(plaka_b)
	ok = Sprite2D.new()      # eski ▶ resmi artık SecimSeridi çiziyor; düğüm yalnız eski kodlar için kaldı
	ok.visible = false
	sayfa_kok.add_child(ok)
	if ad == "kontrol":
		_kontrol_yazilari(x0, ust)
	if ad == "uyari":
		_uyari_yazilari(x0, ust)
		# bir kez gösterilince bayrak yazılır (bir daha açılışta çıkmaz)
		if not Ayar.isik_uyarisi_goruldu:
			Ayar.isik_uyarisi_goruldu = true
			Ayar.kaydet()
	jenerik_yazilar.clear()
	if ad == "jenerik":
		jenerik_sayfa = 0
		jenerik_t = 0
		for i in 5:
			var jy := _yazi("", Vector2(ORTA, ust + 10 + i * 16), SARI if i == 0 else SOLUK, sayfa_kok)
			jy.hiza = Yazi.Hiza.ORTA
			jenerik_yazilar.append(jy)
		_jenerik_goster()
	_onizleme_kur(ad, ust, yuk, genislik)
	if ad == "enler":
		enler_kok = Node2D.new()
		sayfa_kok.add_child(enler_kok)
		_enler_goster()
	for i in satirlar.size():
		var rc: Rect2 = satir_rect[i]
		var lx := rc.position.x + (24.0 if satir_ikonlu else 12.0)
		if ad == "ana" and i == 0:
			lx = Plakalar.yarimlar(rc)[0].position.x + 24.0
		var y := rc.position.y + satir_ty - 2.0         # (aşağıda +2 ile yazı üstü)
		ids.append(satirlar[i][0])
		etiketler.append(_yazi(satirlar[i][1], Vector2(lx, y + 2), CELIK_YAZI, sayfa_kok))
		etiketler[i].cerceve = false
		var d := _yazi("", Vector2(rc.end.x - 19.0, y + 2), DEGER, sayfa_kok)
		d.cerceve = false
		d.hiza = Yazi.Hiza.SAG
		degerler.append(d)
		# v5.42: silahla ilgili yeteneklerin yanında silah resmi (SilahIkon, assets/v543/silah/*_s.png)
		if ad == "magaza" and MAGAZA_SILAH.has(satirlar[i][0]):
			var mt: Texture2D = load("res://assets/v543/silah/%s_s.png" % MAGAZA_SILAH[satirlar[i][0]])
			var ms := Sprite2D.new()
			ms.texture = mt
			ms.centered = false
			ms.position = Vector2(x0 + 168 + floorf((24.0 - mt.get_width()) / 2.0), rc.position.y + floorf((rc.size.y - mt.get_height()) / 2.0))
			sayfa_kok.add_child(ms)
		if satirlar[i][0] in ["muzik", "efekt"]:
			var parcalar: Array = []
			for k in 10:
				var c := ColorRect.new()
				c.size = Vector2(5, 8)
				c.position = Vector2(rc.end.x - 96.0 + k * 7, rc.position.y + 1.0)
				sayfa_kok.add_child(c)
				parcalar.append(c)
			cubuklar.append([i, parcalar])
	if ad == "ana":
		# the second choice of the start row, in the middle of the panel
		var yl: Array = Plakalar.yarimlar(satir_rect[0])
		secim2 = _yazi("2 OYUNCU", Vector2(yl[1].position.x + 24.0, satir_rect[0].position.y + satir_ty), CELIK_YAZI, sayfa_kok)
		secim2.cerceve = false
		alti = null
	else:
		secim2 = null
		alti = null
	_guncelle()


# --------------------------------------------- v5.41: KARAKTER SEÇ ----

func _onizleme_kur(ad: String, ust: float, yuk: float, genislik: float) -> void:
	_kar_spr.clear()
	if ad != "karsec":
		return
	_kar_ptr = [Gorunum.sira(str(Ayar.gorunum[0])), Gorunum.sira(str(Ayar.gorunum[1]))]
	for i in 2:
		var sp := Sprites.make_sprite()
		sp.scale = Vector2(1.5, 1.5)
		sp.position = Vector2(kutu.position.x + genislik * (0.27 if i == 0 else 0.73), ust + yuk - 8.0 - 18.0 * 1.5)
		sayfa_kok.add_child(sp)
		_kar_spr.append(sp)
		var et := _yazi("%dP" % (i + 1), Vector2(sp.position.x, ust + yuk - 82.0), Color("ffe6b0"), sayfa_kok)
		et.hiza = Yazi.Hiza.ORTA
	_onizleme_guncelle()


## Önizleme: seçili görünümün bekleme animasyonu (kilitliyse gri siluet).
func _onizleme_guncelle() -> void:
	if _kar_spr.size() < 2:
		return
	for i in 2:
		var g: Dictionary = Gorunum.LISTE[_kar_ptr[i]]
		var sp: Sprite2D = _kar_spr[i]
		var on := str(g.onek)
		var anahtar := ""
		if on in ["o7", "km"]:
			anahtar = "%s_%s" % [on, "bekle_1" if (t / 30) % 2 == 1 else "dur"]
		else:
			anahtar = "pg_bekle_%d" % ((t / 10) % 8)
		var m := ShaderMaterial.new()
		m.shader = preload("res://oyun/oyuncu/silah_boya.gdshader")
		Gorunum.boya_id(m, str(g.id))
		sp.material = m
		Sprites.show(sp, anahtar)
		m.set_shader_parameter("siluet", not Gorunum.acik_mi(str(g.id)))
		sp.modulate = Color.WHITE


# --------------------------------------------- v5.5: EN İYİLER ----

var _ozel := ""                 # v5.21: seçilen özel mod ("arcade" / "meydan"), "" = normal başlangıç
var enler_kok: Node2D
var enler_sekme := 0
const ENLER_SAYFA := 5          # başarım sayfasında kaç kayıt (v5.44: iki satırlı: ad + açıklama)


# Sekmeler: 1 OYUNCU, 2 OYUNCU, ARCADE 1 OYUNCU, ARCADE 2 OYUNCU, ÇEVRİMİÇİ
# (5 sabit sekme), ardından başarım sayfaları.
func _enler_sekme_sayisi() -> int:
	return 5 +ceili(Basarimlar.TANIM.size() / float(ENLER_SAYFA))


func _enler_goster() -> void:
	if enler_kok == null or not is_instance_valid(enler_kok):
		return
	for c in enler_kok.get_children():
		c.queue_free()
	var x0 := kutu.position.x
	var ust := kutu.position.y
	var sekme_adlari := ["1 OYUNCU", "2 OYUNCU", "ARCADE 1 OYUNCU", "ARCADE 2 OYUNCU", "ÇEVRİMİÇİ"]
	var baslik := ""
	if enler_sekme < 5:
		baslik = sekme_adlari[enler_sekme]
	else:
		baslik = "BAŞARIMLAR %d / %d" % [Skor.acik_sayisi(), Basarimlar.TANIM.size()]
	var b := _yazi("< %s >" % baslik, Vector2(ORTA, ust + 8), SARI, enler_kok)    # v5.37: +6 -> +8 (sekme başlığına değmesin)
	b.hiza = Yazi.Hiza.ORTA
	var sayfa_no := _yazi("%d / %d" % [enler_sekme + 1, _enler_sekme_sayisi()], Vector2(x0 + kutu.boyut.x - 10, ust + 6), SOLUK, enler_kok)
	sayfa_no.hiza = Yazi.Hiza.SAG
	if enler_sekme < 4:
		_enler_liste(Skor.liste(["1P", "2P", "A1P", "A2P"][enler_sekme]), ust)
	elif enler_sekme == 4:
		if not Skor.cevrimici_var():
			_enler_not("Çevrimiçi sıralama için sunucu ayarlı değil.\nkontroller.cfg > [online] skor_sunucu", ust)
		else:
			_enler_not("YÜKLENİYOR...", ust)
			if not Skor.cevrimici_liste.is_connected(_cevrimici_geldi):
				Skor.cevrimici_liste.connect(_cevrimici_geldi)
			Skor.cevrimici_iste("2P" if Ayar.oyuncu_sayisi == 2 else "1P")
	else:
		var ids: Array = Basarimlar.TANIM.keys()
		var bas := (enler_sekme - 5) * ENLER_SAYFA
		for i in range(bas, mini(bas + ENLER_SAYFA, ids.size())):
			var id: String = ids[i]
			var t: Dictionary = Basarimlar.TANIM[id]
			var acik := Skor.acik(id)
			var gizli: bool = Basarimlar.gizli_mi(id) and not acik    # v5.44: gizli + kilitli: ad ve açıklama ???
			var y := ust + 21 + (i - bas) * 21
			var ik := IkonCiz.new()
			ik.ikon = str(t.simge) if acik else ""
			ik.position = Vector2(x0 + 12, y + 2)
			enler_kok.add_child(ik)
			_yazi("???" if gizli else str(t.ad), Vector2(x0 + 30, y), SARI if acik else (SOLUK if gizli else Color(0.78, 0.72, 0.9)), enler_kok)
			_yazi("???" if gizli else str(t.aciklama), Vector2(x0 + 30, y + 10), DEGER if acik else Color(0.5, 0.46, 0.6), enler_kok)


func _enler_liste(l: Array, ust: float) -> void:
	if l.is_empty():
		_enler_not("Henüz kayıt yok. Bir oyun bitir!", ust)
		return
	for i in l.size():
		var k: Dictionary = l[i]
		var sat := SkorSatiri.new()
		sat.position = Vector2(0, ust + 20 + i * 11)
		enler_kok.add_child(sat)
		var renk := SARI if i == 0 else (Color.WHITE if i < 3 else SOLUK)
		sat.kur(i + 1, str(k.get("ad", "?")), int(k.get("puan", 0)), int(k.get("bolum", 1)), renk,
			str(k.get("zorluk", "")), kutu.position.x + 20)


func _enler_not(t: String, ust: float) -> void:
	var y := _yazi(t, Vector2(ORTA, ust + 60), SOLUK, enler_kok)
	y.hiza = Yazi.Hiza.ORTA


func _cevrimici_geldi(_mod: String, l: Array, hata: String) -> void:
	if sayfa != "enler" or enler_sekme != 2 or enler_kok == null or not is_instance_valid(enler_kok):
		return
	_enler_goster_icerik_sil()
	if hata != "":
		_enler_not(hata, kutu.position.y)
	else:
		_enler_liste(l, kutu.position.y)


func _enler_goster_icerik_sil() -> void:
	# başlık ve sayfa numarası kalır, liste gider
	var c := enler_kok.get_children()
	for i in range(2, c.size()):
		c[i].queue_free()


## Başarım simgesi (kilitliyse kilit).
class IkonCiz extends Node2D:
	var ikon := ""

	func _draw() -> void:
		draw_rect(Rect2(-1, -1, 13, 13), Color(0.05, 0.03, 0.09))
		draw_rect(Rect2(0, 0, 11, 11), Color(0.22, 0.17, 0.32) if ikon != "" else Color(0.12, 0.1, 0.16))
		if ikon != "":
			SilahIkon.ciz(self, ikon, Vector2(1, 1), Color(1.0, 0.82, 0.35), 1.0, false)
		else:
			draw_rect(Rect2(3, 5, 5, 4), Color(0.45, 0.42, 0.52))
			draw_arc(Vector2(5.5, 5), 2.0, PI, TAU, 6, Color(0.45, 0.42, 0.52), 1.0)


func _jenerik_goster() -> void:
	var sf: Array = JENERIK[jenerik_sayfa]
	for i in jenerik_yazilar.size():
		jenerik_yazilar[i].text = sf[i] if i < sf.size() else ""
	jenerik_yazilar[4].text = sf[4] if sf.size() > 4 else "%d / %d" % [jenerik_sayfa + 1, JENERIK.size()]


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


## v5.32: ilk açılış ışık hassasiyeti uyarısının metni (her satır ayrı çevrilir).
const UYARI_SATIRLARI := [
	"Bazı kişiler, ışık flaşlarına ya da belirli görüntü desenlerine",
	"maruz kalınca nöbet geçirebilir; daha önce hiç nöbet",
	"geçirmemiş olanlar için de bu geçerlidir.",
	"Bu oyunda patlamalar, yanıp sönen ışıklar ve şimşek vardır.",
	"Baş dönmesi, görme bozukluğu, kas seğirmesi ya da bilinç",
	"kaybı hissedersen oyunu hemen bırak ve doktoruna danış.",
	"Işığa duyarlıysan EPİLEPSİ GÜVENLİ MOD'u şimdi açabilirsin;",
	"ayarlar sonra da AYARLAR > IŞIK HASSASİYETİ'nde durur.",
]


func _uyari_yazilari(x0: float, ust: float) -> void:
	for i in UYARI_SATIRLARI.size():
		var y := _yazi(UYARI_SATIRLARI[i], Vector2(ORTA, ust + 12 + i * 12.0), SOLUK if i < 6 else Color("bfe8c8"), sayfa_kok)
		y.hiza = Yazi.Hiza.ORTA


## v5.32: IŞIK HASSASİYETİ değer yazıları.
func _isik_deger(id: String) -> String:
	match id:
		"epimod":
			return ["< KAPALI >", "< AÇIK >", "< ÖZEL >"][Erisim.mod()]
		"flas":
			return "< %s >" % Ayar.FLAS_ADLARI[clampi(Ayar.flas_azalt, 0, 2)]
		"yanip":
			return "< YUMUŞAK >" if Ayar.yanip_yumusak else "< NORMAL >"
		"parlak":
			return "< KISIK >" if Ayar.parlak_kisik else "< NORMAL >"
		"arka":
			return "< SAKİN >" if Ayar.arka_sakin else "< NORMAL >"
	return ""


func _deger(id: String) -> String:
	# Mağaza satırı: takılıysa TAKILI, alınmışsa ALINDI, değilse fiyat.
	if id.begins_with("g_"):
		if id.substr(2) in Ayar.gorunum_acik:
			return "ALINDI"
		return "%d KR" % int(Gorunum.bul(id.substr(2)).fiyat)
	if id == "k1" or id == "k2":
		var gk: Dictionary = Gorunum.LISTE[_kar_ptr[0 if id == "k1" else 1]]
		return "< %s >" % (str(gk.ad) if Gorunum.acik_mi(str(gk.id)) else "KİLİTLİ")
	if id.begins_with("y_"):
		var yid := id.substr(2)
		if yid in Ayar.yetenek_takili:
			return "TAKILI"
		if yid in Ayar.yetenek_alinan:
			return "ALINDI"
		return "%d KR" % int(Magaza.bul(yid).fiyat)
	match id:
		"bolum":
			return "< %d >" % (level_i + 1)
		"zorluk":
			return "< %s >" % Ayar.ad()
		"meydan":
			return "< %d / %d >" % [meydan_i + 1, Meydan.LISTE.size()]
		"tekvurus":
			return "< AÇIK >" if Ayar.tek_vurus else "< KAPALI >"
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
		# v5.32: oyun hissi
		"sarsinti":
			return "< %s >" % Ayar.SARSINTI_ADLARI[_sarsinti_sira()]
		"epimod", "flas", "yanip", "parlak", "arka":
			return _isik_deger(id)
		"titresim":
			return "< AÇIK >" if Ayar.titresim else "< KAPALI >"
		"donma":
			return "< AÇIK >" if Ayar.donma else "< KAPALI >"
		"egitim":
			return ("< AÇIK >" if not Ayar.egitim_bitti else "< BİTTİ >") if Ayar.egitim else "< KAPALI >"
		"karakter":
			return "< %s >" % Ayar.KARAKTER_ADLARI[Ayar.karakter]
		"dmermi":
			return "< %s >" % Ayar.MERMI_HIZI_ADLARI[Ayar.mermi_hizi]
		"isi":
			return "< AÇIK >" if Ayar.isi_sistemi else "< KAPALI >"
		"telsiz":
			return "< AÇIK >" if Ayar.telsiz else "< KAPALI >"
		"dil":
			return "< TÜRKÇE >" if Ayar.dil == "tr" else "< ENGLISH >"
	return ""


func _aciklama(id: String) -> String:
	# Mağaza satırında yeteneğin açıklaması, kredi ve kaç yuva dolu.
	if id.begins_with("g_"):
		var gg := Gorunum.bul(id.substr(2))
		return "%s\nKREDİ %d" % [KARAKTER_ACIKLAMA.get(str(gg.id), ""), Ayar.kredi]
	if id == "k1" or id == "k2":
		var gk: Dictionary = Gorunum.LISTE[_kar_ptr[0 if id == "k1" else 1]]
		if not Gorunum.acik_mi(str(gk.id)):
			return "%s\nAÇILMA KOŞULU: %s" % [str(gk.ad), Gorunum.kilit_yazisi(str(gk.id))]
		return str(KARAKTER_ACIKLAMA.get(str(gk.id), "")) + "\n<> ile değiştir."
	if id.begins_with("y_"):
		return "%s\nKREDİ %d, TAKILI %d / %d" % [str(Magaza.bul(id.substr(2)).aciklama), Ayar.kredi,
			Ayar.yetenek_takili.size(), Magaza.TAKILI_SINIR]
	match id:
		"tekvurus":
			return "Klasik Contra: her zorlukta tek vuruşta ölürsün.\nKarşılığında bölüm kredisi 1,5 kat."
		"magaza":
			return "Kazandığın krediyle kalıcı yetenek ve karakter al.\nKREDİ %d" % Ayar.kredi
		"gorunum":
			return "Oyuncu başına karakter seç.\nBazıları kilitli; mağazadan ya da oyunu bitirince açılır."
		"basla":
			if Ayar.oyuncu_sayisi == 2:
				return "1P: ok tuşları + Z X C, ya da 1. kol\n2P: I J K L + U O P, ya da 2. kol"
			return "Tek kişi oyna. Sağa basınca 2 OYUNCU."
		"bolum":
			return level_adlari[level_i] if level_i < level_adlari.size() else ""
		"zorluk":
			return ZORLUK_ACIKLAMA[Ayar.zorluk]
		"ayarlar":
			return "Dil, karakter, ısı, eğitim, ses ve ekran."
		"kontrol":
			return "Tuşlar ve hareketler."
		"cikis":
			return "Oyundan çık."
		"enler":
			return "En yüksek puanlar ve başarımlar."
		"dil":
			return "Menülerin, hikâyenin ve ipuçlarının dili."
		"ayar2":
			return "Müzik, efekt, mermiler, grafik, ekran ve titreşim."
		"isi":
			return "Silah ateş ettikçe ısınır, kızınca sert vurur.\nKilitlenince yeşilde ateşle: soğutma dalgası!"
		"telsiz":
			return "Hikâye bölümlerinin başında ve sonunda telsiz konuşmaları."
		"jenerik":
			return "Oyunda kullanılan çizim, müzik ve yazı tiplerinin\nsahipleri ve lisansları."
		"modlar":
			return "Arcade, meydan okuma görevleri ve test botu."
		"arcade":
			return "Hikâyesiz, 21 bölüm arka arkaya, devam hakkı yok.\nVurulmadan öldürdükçe puan çarpanı büyür."
		"meydan":
			# Görevin bölümü henüz açılmadıysa uyarır; açıksa en iyi madalya ve süre.
			var g: Dictionary = Meydan.LISTE[meydan_i]
			if int(g.bolum) > Ayar.acik_bolum:
				return "%s\nÖnce %d. bölüme ulaş." % [str(g.ad), int(g.bolum)]
			var ust: String = str(g.ad)
			if Ayar.madalyalar.has(g.id):
				var e: Dictionary = Ayar.madalyalar[g.id]
				ust += ", %s, %s" % [Meydan.MADALYA_AD[str(e.m)], Meydan.sure_yazi(int(e.sure))]
			return ust + "\n" + str(g.aciklama)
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
		"sarsinti":
			return "Patlamalarda ve vurulunca ekranın sarsılması.\nKAPALI: ekran hiç oynamaz"
		"isik":
			return "Işığa duyarlı epilepsi için: flaşlar, yanıp sönme,\nparlak ışıklar ve arka plan efektleri."
		"epimod":
			return "AÇIK: aşağıdaki her şeyi güvenli değere çeker.\nTek tek değiştirirsen ÖZEL görünür."
		"flas":
			return "Patlama, isabet ve ekran flaşları.\nNORMAL / AZALTILMIŞ (yumuşak) / KAPALI"
		"yanip":
			return "YUMUŞAK: yanıp sönenler solar ya da yavaşlar\n(saniyede 3'ten az); dokunulmazlık yarı saydam."
		"parlak":
			return "KISIK: namlu, patlama ve ışık parlaması ile\nparıltı (bloom) daha sönük."
		"arka":
			return "SAKİN: şimşek, elektrikli zemin, neon ve alarm\nışıkları sabit ya da çok yavaş."
		"uyari_devam":
			return "Oyuna geç."
		"uyari_ayar":
			return "Işık hassasiyeti ayarlarını aç."
		"titresim":
			return "Oyun kolu titreşimi: ateş, vurulma, patlama.\nTitreşimi olmayan kolda etkisizdir."
		"donma":
			return "Düşman ölümünde, vurulunca ve patron yıkılınca\nekran 2-10 kare donar. KAPALI: hiç donmaz."
		"egitim":
			return "Yeni başlayanlar için görevler: zıpla, ateş et,\nyat, atıl... AÇIK seçince baştan gösterilir."
		"karakter":
			return "Oynadığın askerin görünümü:\nKOMANDO ya da KLASİK."
		"dmermi":
			return "Düşman mermilerinin hızı. YAVAŞ: kaçması\nkolay, HIZLI: eski (v1.9'a kadar) hız."
		"geri":
			return "Ana menüye dön."
	return ""


func _guncelle() -> void:
	for i in ids.size():
		var on := i == satir
		etiketler[i].color = SARI if on else CELIK_YAZI
		degerler[i].text = _deger(ids[i])
		degerler[i].color = SARI if on else DEGER
	for c in cubuklar:
		var dolu: int = Ayar.ses_muzik if ids[c[0]] == "muzik" else Ayar.ses_efekt
		for k in 10:
			c[1][k].color = Color("ffc060") if k < dolu else Color(1, 1, 1, 0.14)
	if ids.is_empty():
		return
	var rc: Rect2 = satir_rect[satir]
	var iki := Ayar.oyuncu_sayisi == 2
	# the start row: iki yarım plaka (1 OYUNCU | 2 OYUNCU); seçilen yarım parlak, öteki sönük
	if secim2 and ids[0] == "basla":
		var yl: Array = Plakalar.yarimlar(satir_rect[0])
		var on0 := satir == 0
		etiketler[0].color = (SARI if (on0 and not iki) else (CELIK_YAZI if not iki else CELIK_YAZI.darkened(0.45)))
		secim2.color = (SARI if (on0 and iki) else (CELIK_YAZI if iki else CELIK_YAZI.darkened(0.45)))
		if satir == 0:
			rc = yl[1 if iki else 0]
	plaka_veri["secili"] = satir
	plaka_veri["yarim"] = 1 if iki else 0
	plaka_a.queue_redraw()
	plaka_b.queue_redraw()
	serit.hedef_ayarla(rc)
	bilgi.text = _aciklama(ids[satir])
	bilgi.position.y = 212 if not bilgi.text.contains("\n") else 209
	# a two-line description takes the button hints' place
	ipucu.visible = not bilgi.text.contains("\n")


# ------------------------------------------------------------------ input --

func _physics_process(_delta: float) -> void:
	t += 1
	kivilcim.adim()
	dag.region_rect.position.x += 0.12
	tepe.region_rect.position.x += 0.3
	bulut.region_rect.position.x += 0.06
	# v5.42: başlık resmi yavaş (~13 px/sn) gidip gelir; ARKA PLAN SAKİN ayarında durur. Menüye geçince solar.
	if giris_resim:
		var pan := 0.0
		if not Erisim.sakin():
			var ph := fposmod(t / 2400.0, 2.0)
			pan = smoothstep(0.0, 1.0, ph if ph < 1.0 else 2.0 - ph)
		giris_resim.position.x = -roundf(pan * (giris_resim.texture.get_width() - W))
		giris_alfa = 1.0 if sayfa == "giris" else maxf(0.0, giris_alfa - 1.0 / 40.0)
		giris_kok.modulate.a = giris_alfa
		giris_kok.visible = giris_alfa > 0.0
	# the shine runs over the logo every 4 seconds
	var sw := float(t % 240) / 60.0 - 0.6
	(logo.material as ShaderMaterial).set_shader_parameter("sweep", sw if t > 50 else -1.0)
	if serit:
		serit.t = t
		serit.adim()
	if basbar.visible:
		basbar.modulate.a = 1.0 if (t / 24) % 2 == 0 else 0.25
	flas.color.a = maxf(0.0, flas.color.a - 0.05)
	# a panel slides up into place when it opens
	acilis += 1
	sayfa_kok.position.y = floorf(maxf(0.0, 12.0 - acilis * 2.0))
	sayfa_kok.modulate.a = clampf(acilis / 6.0, 0.0, 1.0)
	# logo drops in, then glows softly
	var k := clampf(t / 40.0, 0.0, 1.0)
	var e := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)
	logo.position.y = floorf(lerpf(-60.0, 36.0, e))
	amblem.position.y = logo.position.y
	var parla := 0.95 + 0.05 * sin(t * 0.05)
	logo.modulate = Color(parla, parla, parla)
	kahraman.position.y = ZEMIN - 30 - 18 + kahraman_dy + (1 if (t / 40) % 2 == 1 else 0)
	_kahraman_kare()
	if sayfa == "karsec":
		_onizleme_guncelle()
	kahraman.visible = sayfa != "kontrol" and sayfa != "jenerik" and sayfa != "enler" and sayfa != "uyari" and sayfa != "karsec"
	if sayfa == "jenerik" and not jenerik_yazilar.is_empty():
		jenerik_t += 1
		if jenerik_t >= 300:
			jenerik_t = 0
			jenerik_sayfa = (jenerik_sayfa + 1) % JENERIK.size()
			_jenerik_goster()
	if cikis > 0:
		_cikis_adim()
		return
	karanlik.color.a = maxf(0.0, 1.0 - t / 20.0)
	var now: int = input_source.call() if input_source.is_valid() else 0
	var hit := now & ~held
	held = now
	if t < 12:
		return
	if sayfa == "giris":
		if hit & (Girdi.START | Girdi.ZIPLA) and t > 20:
			Ses.play("menu")
			flas.color.a = 0.45 * GeriBildirim.flas_olcek()
			_sayfa_kur("ana")
		return
	if hit & Girdi.YUKARI:
		satir = _komsu(-1)
		Ses.play("menu")
		_guncelle()
	elif hit & Girdi.ASAGI:
		satir = _komsu(1)
		Ses.play("menu")
		_guncelle()
	var step := (1 if hit & Girdi.SAG else 0) - (1 if hit & Girdi.SOL else 0)
	if step != 0 and sayfa == "enler":
		enler_sekme = wrapi(enler_sekme + step, 0, _enler_sekme_sayisi())
		Ses.play("menu")
		_enler_goster()
	elif step != 0 and sayfa == "jenerik":
		jenerik_sayfa = wrapi(jenerik_sayfa + step, 0, JENERIK.size())
		jenerik_t = 0
		Ses.play("menu")
		_jenerik_goster()
	elif step != 0 and _cift_satir():
		# v5.43: JENERİK | ÇIKIŞ yan yana; sol / sağ aralarında geçer
		satir = ids.size() - 1 if ids[satir] == "jenerik" else ids.size() - 2
		Ses.play("menu")
		_guncelle()
	elif step != 0:
		_degistir(ids[satir], step)
	if hit & (Girdi.START | Girdi.ZIPLA):
		_sec(ids[satir])
	elif hit & (Girdi.SELECT | Girdi.ATES) and sayfa != "ana":
		_geri()


## v5.43: ana menüde sondaki JENERİK ve ÇIKIŞ aynı (alt) satırda yan yana durur.
func _cift_satir() -> bool:
	return sayfa == "ana" and ids.size() >= 2 and ids[ids.size() - 2] == "jenerik" and ids[ids.size() - 1] == "cikis" \
		and satir >= ids.size() - 2


## Yukarı / aşağı: bir sonraki görsel satır (alt çift satır tek satır sayılır).
func _komsu(yon: int) -> int:
	var n := ids.size()
	if sayfa == "ana" and n >= 3 and ids[n - 2] == "jenerik" and ids[n - 1] == "cikis":
		var son := n - 2
		if yon > 0:
			if satir < son - 1:
				return satir + 1
			if satir == son - 1:
				return son
			return 0
		if satir == 0:
			return n - 1
		if satir >= son:
			return son - 1
		return satir - 1
	return wrapi(satir + yon, 0, n)


# v5.32: SARSINTI ayarının kademe sırası (0-4)
func _sarsinti_sira() -> int:
	return clampi(roundi(float(Ayar.sarsinti) / Ayar.SARSINTI_ADIM), 0, Ayar.SARSINTI_ADLARI.size() - 1)


func _degistir(id: String, step: int) -> void:
	if id == "k1" or id == "k2":
		var kn := 0 if id == "k1" else 1
		_kar_ptr[kn] = wrapi(int(_kar_ptr[kn]) + step, 0, Gorunum.LISTE.size())
		var gid := str(Gorunum.LISTE[_kar_ptr[kn]].id)
		if Gorunum.acik_mi(gid):
			Ayar.gorunum[kn] = gid
			Ayar.gorunum_kayit[kn] = gid
			Ayar.ayar_degisti()
		else:
			Ses.play("hit")
		_guncelle()
		return
	match id:
		"bolum":
			level_i = wrapi(level_i + step, 0, pickable + 1)
		"basla":
			Ayar.oyuncu_sayisi = 2 if Ayar.oyuncu_sayisi == 1 else 1
			Ayar.ayar_degisti()
		"zorluk":
			Ayar.zorluk = wrapi(Ayar.zorluk + step, 0, Ayar.ADLAR.size())
		"meydan":
			meydan_i = wrapi(meydan_i + step, 0, Meydan.LISTE.size())
		"tekvurus":
			Ayar.tek_vurus = not Ayar.tek_vurus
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
		"sarsinti":
			Ayar.sarsinti = clampi(_sarsinti_sira() + step, 0, Ayar.SARSINTI_ADLARI.size() - 1) * Ayar.SARSINTI_ADIM
			Ayar.ayar_degisti()
		"epimod":
			Erisim.mod_ayarla(Erisim.mod() != Erisim.MOD_ACIK)      # KAPALI / ÖZEL -> AÇIK, AÇIK -> KAPALI
			Ayar.ayar_degisti()
		"flas":
			Ayar.flas_azalt = wrapi(Ayar.flas_azalt + step, 0, 3)
			Ayar.ayar_degisti()
		"yanip":
			Ayar.yanip_yumusak = not Ayar.yanip_yumusak
			Ayar.ayar_degisti()
		"parlak":
			Ayar.parlak_kisik = not Ayar.parlak_kisik
			Ayar.ayar_degisti()
		"arka":
			Ayar.arka_sakin = not Ayar.arka_sakin
			Ayar.ayar_degisti()
		"donma":
			Ayar.donma = not Ayar.donma
			Ayar.ayar_degisti()
		"titresim":
			Ayar.titresim = not Ayar.titresim
			Ayar.ayar_degisti()
			if Ayar.titresim:
				# denemek için kısa bir titreşim
				for dev in Input.get_connected_joypads():
					Input.start_joy_vibration(dev, 0.3, 0.6, 0.25)
			else:
				GeriBildirim.durdur()
		"egitim":
			if Ayar.egitim and Ayar.egitim_bitti:
				Ayar.egitim_bitti = false      # start the tasks over
			else:
				Ayar.egitim = not Ayar.egitim
				Ayar.egitim_bitti = false
			Ayar.ayar_degisti()
		"karakter":
			Ayar.karakter = wrapi(Ayar.karakter + step, 0, Ayar.KARAKTER_ADLARI.size())
			Ayar.ayar_degisti()
		"dmermi":
			Ayar.mermi_hizi = clampi(Ayar.mermi_hizi + step, 0, Ayar.MERMI_HIZI_ADLARI.size() - 1)
			Ayar.ayar_degisti()
		"isi":
			Ayar.isi_sistemi = not Ayar.isi_sistemi
			Ayar.ayar_degisti()
		"telsiz":
			Ayar.telsiz = not Ayar.telsiz
			Ayar.ayar_degisti()
		"dil":
			Ayar.dil = "en" if Ayar.dil == "tr" else "tr"
			Ayar.ayar_degisti()
			# every text on the page again, in the new language
			var s := satir
			_sayfa_kur(sayfa)
			satir = s
			_guncelle()
			Ses.play("menu")
			return
		_:
			return
	Ses.play("menu")
	_guncelle()


func _sec(id: String) -> void:
	# Mağaza: satın al / tak / çıkar; sonuca göre ses ve alımda ekran parlaması.
	if id.begins_with("g_"):
		var gn := Gorunum.satin_al(id.substr(2))
		Ses.play("weapon" if gn == "alindi" else "hit")
		if gn == "alindi":
			flas.color.a = 0.3 * GeriBildirim.flas_olcek()
		_guncelle()
		return
	if id.begins_with("y_"):
		var ne := Magaza.sec(id.substr(2))
		Ses.play("weapon" if ne == "alindi" else ("menu" if ne in ["takildi", "cikti"] else "hit"))
		if ne == "alindi":
			flas.color.a = 0.3 * GeriBildirim.flas_olcek()
		_guncelle()
		return
	match id:
		"magaza":
			Ses.play("menu")
			_sayfa_kur("magaza")
		"gorunum":
			Ses.play("menu")
			_sayfa_kur("karsec")
		"basla":
			Ses.play("start")
			Ses.stop_song()
			flas.color.a = 0.85 * GeriBildirim.flas_olcek()
			cikis = 50
		"cikis":
			secim.emit("cikis")
		"testbotu":
			Ses.play("start")
			secim.emit("testbotu")
		"ayarlar":
			Ses.play("menu")
			_sayfa_kur("ayar")
		"modlar":
			Ses.play("menu")
			_sayfa_kur("modlar")
		# Arcade / meydan okuma: başlangıç animasyonu (cikis) bitince `secim`
		# bu adla yayınlanır (bkz. _cikis_adim). Açılmamış görev seçilemez.
		"arcade", "meydan":
			if id == "meydan" and int(Meydan.LISTE[meydan_i].bolum) > Ayar.acik_bolum:
				Ses.play("menu")
				return
			_ozel = id
			Ses.play("start")
			Ses.stop_song()
			flas.color.a = 0.85 * GeriBildirim.flas_olcek()
			cikis = 50
		"ayar2":
			Ses.play("menu")
			_sayfa_kur("ayar2")
		"isik":
			Ses.play("menu")
			isik_donus = sayfa
			_sayfa_kur("isik")
		"uyari_devam":
			Ses.play("menu")
			_sayfa_kur("giris")
		"uyari_ayar":
			Ses.play("menu")
			isik_donus = "giris"
			_sayfa_kur("isik")
		"kontrol":
			Ses.play("menu")
			_sayfa_kur("kontrol")
		"jenerik":
			Ses.play("menu")
			_sayfa_kur("jenerik")
		"enler":
			Ses.play("menu")
			enler_sekme = 0
			_sayfa_kur("enler")
		"geri":
			_geri()
		_:
			_degistir(id, 1)


func _geri() -> void:
	Ses.play("menu")
	# Mağazadan ÖZEL MODLAR'a, oradan ana sayfaya dönülür.
	if sayfa == "magaza":
		_sayfa_kur("modlar")
		satir = maxi(0, ids.find("magaza"))
		_guncelle()
		return
	if sayfa == "karsec":
		_sayfa_kur("ana")
		satir = maxi(0, ids.find("gorunum"))
		_guncelle()
		return
	if sayfa == "ayar2":
		_sayfa_kur("ayar")
		satir = maxi(0, ids.find("ayar2"))
		_guncelle()
		return
	if sayfa == "uyari":
		_sayfa_kur("giris")
		return
	if sayfa == "isik":
		var onceki := isik_donus
		_sayfa_kur(onceki)
		if onceki != "giris":
			satir = maxi(0, ids.find("isik"))
			_guncelle()
		return
	var donus := "modlar" if sayfa == "modlar" else "ayarlar" if sayfa == "ayar" else ("jenerik" if sayfa == "jenerik" else ("enler" if sayfa == "enler" else "kontrol"))
	_sayfa_kur("ana")
	satir = maxi(0, ids.find(donus))
	_guncelle()


## Esc: back from a sub page (true), or not handled on the main page.
func esc() -> bool:
	if cikis > 0:
		return true
	if sayfa == "giris":
		return false
	if sayfa != "ana":
		_geri()
		return true
	return false


func _cikis_adim() -> void:
	cikis -= 1
	var yanan: Yazi = secim2 if ids[satir] == "basla" and secim2 and Ayar.oyuncu_sayisi == 2 else etiketler[satir]
	yanan.visible = Erisim.bit(cikis, 2) == 0
	karanlik.color.a = clampf((30 - cikis) / 30.0, 0.0, 1.0)
	if cikis == 0:
		secim.emit(_ozel if _ozel != "" else "basla")
