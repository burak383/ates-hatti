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
	"Her canda 2 vuruş, hızlı mermiler,\ngüçlü patronlar, tek devam hakkı.",
]

var input_source: Callable
var level_adlari: Array = []    # names of the levels that can be picked
const KARAKTER_ACIKLAMA := {
	"komando": "Lazer yaylımı • 2 sn aşırı güç",
	"hayalet": "Güdümlü salvo • %25 hızlı atılma yenileme",
	"muhendis": "Roket desteği • Takıma 2 sn kalkan",
	"mavi": "Sektir veya soğut • Isı ve atılma sıfırlanır",
	"kamuflaj": "Sektir veya soğut • 3,25 sn korunma",
	"mor": "Sektir veya soğut • Takıma 2,25 sn kalkan",
	"oncu07": "Sektir veya soğut • Ek atılma",
	"kizil": "Sektir veya soğut • 3,6 sn aşırı güç",
}
var _kar_ptr := [0, 0]              # KARAKTER SEÇ: oyuncu başına gösterilen görünümün sırası
var _kar_spr: Array = []            # [Sprite2D, Sprite2D] önizleme
var pickable := 0               # last level index that can be picked
var level_i := 0
const Sefer := preload("res://oyun/dunya/sefer.gd")
const YanHat := preload("res://oyun/dunya/yan_hat.gd")
var hat_i := 0
var meydan_i := 0               # v5.21: MEYDAN OKUMA satırında seçili görev (Meydan.LISTE)
var surum := ""

var acilis_sayfa := ""          # v5.59: açılışta doğrudan bu sayfa (MAĞAZA dönüşü)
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
var satir_ikonlu := false
var ofs := 0                       # kaydırmalı sayfalarda ilk görünen satır
var gor := 99                      # görünen satır sayısı
var top0 := 0.0                    # ilk görünen satırın üstü
var adim_y := 27.0                 # satır adımı
var satir_x := 0.0
var satir_w := 200.0
var ekler: Array = []              # satır başına [[düğüm, plaka köşesine göre ofset]]
var _kar_ad: Array = []            # OPERASYON HAZIRLIĞI: oyuncu başına isim yazısı
var _kar_mat: Array = []           # oyuncu başına malzeme imzası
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
uniform bool hd = false;
void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float d = (px.x + px.y * 0.6) / (size.x + size.y * 0.6) - sweep;
	vec4 c = texture(TEXTURE, UV);
	float band = step(abs(d), 0.018) + 0.5 * step(abs(d - 0.04), 0.008);
	if (hd) {
		vec2 dd = TEXTURE_PIXEL_SIZE;
		vec3 nx = texture(TEXTURE,UV-vec2(dd.x,0.)).rgb - texture(TEXTURE,UV+vec2(dd.x,0.)).rgb;
		vec3 ny = texture(TEXTURE,UV-vec2(0.,dd.y)).rgb - texture(TEXTURE,UV+vec2(0.,dd.y)).rgb;
		vec3 grey = vec3(0.28,0.58,0.14);
		vec3 n = normalize(vec3(dot(nx,grey),dot(ny,grey),0.7));
		float rim = max(0.,dot(n,normalize(vec3(-0.48,-0.76,0.42))));
		float glint = (1.-smoothstep(0.,0.13,abs(d)))*0.46;
		vec3 foil = c.rgb*vec3(1.06,1.0,0.97) + vec3(1.,0.84,0.58)*(rim*0.37+glint)*smoothstep(0.06,0.45,dot(c.rgb,grey));
		COLOR = vec4(foil,c.a);
	} else {
		if (size.x > 800.0) band = 1.0 - smoothstep(0.0, 0.05, abs(d));
		COLOR = vec4(mix(c.rgb, vec3(1.0, 0.98, 0.85), band * 0.75 * c.a), c.a) * COLOR;
	}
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
	"para": ["..#####..", ".##...##.", "##.###.##", "##.#...##", "##.###.##", "##...#.##", "##.###.##", ".##...##.", "..#####.."],
	"yildiz": ["....#....", "....#....", "...###...", "#########", ".#######.", "..#####..", "..##.##..", ".##...##.", ".#.....#."],
}
## Ana menü satırı -> ikon
const IKON_SATIR := {
	"basla": "oynat", "ayarlar": "disli", "diger": "liste", "modlar": "yildiz", "cikis": "guc", "premium": "para",
}
const CELIK_YAZI := Color("e6dfcf")
## v5.43 (2. tur): plaka ölçüleri. Yazı (KUCUK): büyük harf yüksekliği 10, aksan üstte 3-4 (İ Ö Ü: 3, Ğ: 4),
## çengel altta 4 (Ş Ç). Plaka 24 yüksek, büyük harfler üstten 7 piksel: aksanın üstünde >= 3, çengelin
## altında >= 3 piksel plaka kalır (kenar çizgisi dahil en az 2 gerçek piksel boşluk).
const PH := 24.0                 # plaka yüksekliği
const YAZI_DY := 7.0             # büyük harflerin plaka üstünden uzaklığı
const SATIR_ADIM := 27.0         # alt sayfalarda satır adımı (plaka 24 + boşluk 3)
const ANA_ADIM := 28.0           # ana menüde (plaka 24 + boşluk 4)
const ANA_UST := 77.0            # ana menünün ilk plakasının üstü
const LOGO_Y := 33.0             # logonun merkezi (logo %10 küçüldü, yukarı alındı)
const LOGO_OLCEK := 0.80
const SLOGAN_Y := 57.0           # slogan şeridinin üstü
const YARDIM_RENK := Color("dde5f8")
const ALT_BANT := 222.0          # alttaki koyu bandın üstü (tek satır yardım yazısı)
var MOBIL := OS.has_feature("mobile")   # v5.52: iOS / Android (ÇIKIŞ, TAM EKRAN, TEST BOTU satırları yok)
const GORUNUR_SATIR := 5         # alt sayfalarda aynı anda görünen satır (fazlası kayar)


static func _bit(c: CanvasItem, ad: String, p: Vector2, renk: Color) -> void:
	if Ayar.evren == 64:
		preload("res://game/ikon13.gd").ciz(c,ad,p,renk)
		return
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
static func _dovme(c: CanvasItem, r: Rect2, sicak: bool, secili: bool, isik: float) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	var kenar := Color("ffda93") if secili else (Color("ff8459") if sicak else Color("7796a6"))
	var yuz := Color("bc3b1a") if secili else (Color("7b2b28") if sicak else Color("25384d").lightened(isik))
	CizHD.levha(c, Rect2(p + Vector2(0, 1), r.size), Color("02060bbb"), Color("02060bbb"), 2.0, Color.TRANSPARENT, 0.0)
	CizHD.levha(c, r, kenar, kenar.darkened(0.7), 2.0, Color("070d17"), 0.8)
	var ic := Rect2(p + Vector2(0.9, 0.9), r.size - Vector2(1.8, 1.8))
	CizHD.levha(c, ic, yuz.lerp(kenar, 0.2), yuz.darkened(0.46), 1.5, Color.TRANSPARENT, 0.0)
	CizHD.levha(c, Rect2(ic.position, Vector2(ic.size.x, ic.size.y * 0.42)), Color(kenar, 0.2), Color(kenar, 0.05), 1.5, Color.TRANSPARENT, 0.0)
	if secili:
		for i in 3:
			c.draw_line(p + Vector2(w - 14 + i * 4, h * 0.7), p + Vector2(w - 10 + i * 4, h * 0.3), kenar, 1.35, true)
		CizHD.cokgen(c, PackedVector2Array([p + Vector2(4, h * 0.5 - 3.5), p + Vector2(8.4, h * 0.5), p + Vector2(4, h * 0.5 + 3.5)]),
				Color("fff5c7"), Color("ffd67b"), Color.TRANSPARENT, 0.0)
	else:
		for x in [5.0, w - 5.0]:
			CizHD.pul(c, p + Vector2(x, 5.5), 1.0, kenar)

static func _yuvarlak(c: CanvasItem, r: Rect2, renk: Color) -> void:
	c.draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), renk)
	c.draw_rect(Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), renk)


## Sarı-siyah tehlike şeridi (taralı, "/" yönünde), `r` içine.
static func _serit(c: CanvasItem, r: Rect2, sari := Color("f4c01c"), siyah := Color("1c1208")) -> void:
	if Ayar.evren == 64:
		c.draw_rect(r, siyah)
		var dik := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		for i in range(-ceili(r.size.y / 6.0), ceili(r.size.x / 6.0) + 1):
			var x0 := r.position.x + i * 6.0
			for g in Geometry2D.intersect_polygons(dik, PackedVector2Array([Vector2(x0, r.position.y), Vector2(x0 + 3, r.position.y),
					Vector2(x0 + 3 + r.size.y, r.end.y), Vector2(x0 + r.size.y, r.end.y)])):
				CizHD.cokgen(c, g, sari.lightened(0.15), sari.darkened(0.15), Color.TRANSPARENT, 0.0)
		return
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
	var ok_ust := false         # kaydırma okları (satırlar sığmıyorsa)
	var ok_alt := false

	func _draw() -> void:
		if not cizilsin:
			return
		var w := boyut.x
		var h := boyut.y
		if Ayar.evren == 64:
			_hd(w, h)
			return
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
			draw_rect(Rect2(x0 - 1, -11, tw + 2, 23), koyu)
			draw_rect(Rect2(x0, -10, tw, 21), Color(0.2, 0.21, 0.25))
			draw_rect(Rect2(x0, -10, tw, 1), ust)
			draw_rect(Rect2(x0 + 12, -9, tw - 24, 19), Color(0.08, 0.08, 0.11))
			BaslikEkrani._serit(self, Rect2(x0 + 1, -9, 10, 19))
			BaslikEkrani._serit(self, Rect2(x0 + tw - 11, -9, 10, 19))
		var oc := Color("ffc860")
		if ok_ust or ok_alt:
			# Sağ kenardaki düğmeler sayfa sayfa ilerler.
			for yon in [-1, 1]:
				var aktif := ok_ust if yon < 0 else ok_alt
				var r := Rect2(w + 5, h * 0.5 - 15 + yon * 18, 26, 30)
				draw_rect(r.grow(1), Color("100e1d"))
				draw_rect(r, Color("29354d") if aktif else Color("171928"))
				draw_rect(Rect2(r.position, Vector2(26, 1)), Color("6a819b"))
				var c := oc if aktif else Color("50576b")
				for i in 6:
					for x in [-1, 1]:
						draw_rect(Rect2(r.get_center() + Vector2(x * i - 1, yon * (2 - i)), Vector2(3, 3)), c)
		for k in 4:
			if ok_ust:
				draw_rect(Rect2(w - 20 - k, 2 + k, 1 + 2 * k, 1), oc)
			if ok_alt:
				draw_rect(Rect2(w - 35 + k, 2 + k, 7 - 2 * k, 1), oc)


	func _hd(w: float, h: float) -> void:
		var koyu := Color(0.02, 0.02, 0.04)
		CizHD.levha(self, Rect2(2.5, 3, w, h), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.4), 3.0, Color.TRANSPARENT, 0.0)
		CizHD.levha(self, Rect2(0, 0, w, h), Color("a9aebd"), Color("2a2c36"), 3.0, koyu, 1.0)
		CizHD.levha(self, Rect2(1.2, 1.2, w - 2.4, h - 2.4), Color("2b2e36"), Color("12121a"), 2.2, Color.TRANSPARENT, 0.0)
		for p in [Vector2(5.5, 5.5), Vector2(w - 5.5, 5.5), Vector2(5.5, h - 5.5), Vector2(w - 5.5, h - 5.5)]:
			CizHD.pul(self, p, 1.3, Color("8d93a5"))
		if baslik != "":
			var tw := Yazi.width_of(baslik) + 30
			var x0 := floorf((w - tw) / 2.0)
			CizHD.levha(self, Rect2(x0 - 0.5, -10.5, tw + 1, 22), Color("7a8090"), Color("23252e"), 2.0, koyu, 1.0)
			CizHD.levha(self, Rect2(x0 + 12, -9, tw - 24, 19), Color("1b1c25"), Color("0d0d13"), 1.0, koyu, 0.4)
			BaslikEkrani._serit(self, Rect2(x0 + 1.5, -9, 9.5, 19))
			BaslikEkrani._serit(self, Rect2(x0 + tw - 11, -9, 9.5, 19))
		if not (ok_ust or ok_alt):
			return
		for yon in [-1.0, 1.0]:      # sağ kenardaki sayfa düğmeleri
			var aktif := ok_ust if yon < 0.0 else ok_alt
			var r := Rect2(w + 5, h * 0.5 - 15 + yon * 18, 26, 30)
			CizHD.levha(self, r, Color("3b4c6b") if aktif else Color("1d2030"), Color("1c2537") if aktif else Color("131522"), 2.5, Color("6a819b") if aktif else Color("2c3143"), 0.7)
			var m := r.get_center()
			CizHD.isik(self, m + Vector2(-6, -yon * 3), m + Vector2(0, yon * 3), Color("ffc860") if aktif else Color("50576b"), 2.0)
			CizHD.isik(self, m + Vector2(6, -yon * 3), m + Vector2(0, yon * 3), Color("ffc860") if aktif else Color("50576b"), 2.0)


## Seçili olmayan satırların koyu metal plakaları ve (katman 1) satır ikonları.
## `d`: {rects: Array[Rect2], ikon: Array[String], secili: int, ana: bool, yarim: int}
class Plakalar extends Node2D:
	var d: Dictionary = {}
	var katman := 0             # 0: plakalar (seçim plakasının altında), 1: ikonlar (üstünde)

	static func yarimlar(r: Rect2) -> Array:
		var w1 := floorf(r.size.x / 2.0) - 1.0
		return [Rect2(r.position, Vector2(w1, r.size.y)),
			Rect2(r.position.x + w1 + 2.0, r.position.y, r.size.x - w1 - 2.0, r.size.y)]

	func _plaka(r: Rect2, isik: float, kirmizi := false) -> void:
		if Ayar.evren==64:
			BaslikEkrani._dovme(self,r,kirmizi,false,isik)
			return
		var x := r.position.x
		var y := r.position.y
		var w := r.size.x
		var h := r.size.y
		var koyu := Color(0.02, 0.02, 0.04)
		BaslikEkrani._yuvarlak(self, r, koyu)
		var ust := Color(0.58, 0.6, 0.66).lightened(isik)
		var a := Color(0.34, 0.35, 0.4).lightened(isik)
		var b := Color(0.17, 0.17, 0.21).lightened(isik)
		if kirmizi:      # OPERASYONU BAŞLAT: seçili değilken bile kırmızı (daha koyu); seçilince SecimSeridi parlatır
			ust = Color("c0584a")
			a = Color("8e241c")
			b = Color("4a0e0b")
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
		var kirmizi: Array = d.get("kirmizi", [])
		for i in rects.size():
			var r: Rect2 = rects[i]
			if r.size.x <= 0.0:
				continue          # kaydırmada görünmeyen satır
			if katman == 0:
				if ana and i == 0:
					var yl: Array = yarimlar(r)
					for hh in 2:
						_plaka(yl[hh], 0.05 if (hh == yarim and secili != 0) else (0.0 if hh == yarim else -0.04))
				else:
					_plaka(r, 0.0, i in kirmizi)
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
		if Ayar.evren==64:
			BaslikEkrani._dovme(self,Rect2(0,0,w,h),true,true,0.0)
			return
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


## Slogan (v5.43 2. tur): plaka yok, yalnız yazının iki yanında sarı-siyah şerit (aksan taşması olmasın,
## kalabalık azalsın). Yazı dış çizgili.
class SloganPlaka extends Node2D:
	var yazi: Yazi

	func _draw() -> void:
		if yazi == null:
			return
		var tw := Yazi.width_of(yazi.text, Yazi.KUCUK, 1, 1)
		var koyu := Color(0.02, 0.02, 0.04)
		for yon in [-1, 1]:
			var x := floorf(Level.VIEW.x / 2.0) + (-(tw / 2.0) - 8.0 - 15.0 if yon < 0 else (tw / 2.0) + 8.0)
			draw_rect(Rect2(x - 1, 3, 17, 10), koyu)
			BaslikEkrani._serit(self, Rect2(x, 4, 15, 8))


## Operasyon hazırlığı sol panel: içe gömülü koyu vitrin, altta zemin plakası.
class Vitrin extends Node2D:
	var boyut := Vector2(160, 150)
	var zemin_y := 130.0
	var x_ler: Array = []       # zemin plakası altında durak yerleri (oyuncu başına)

	func _draw() -> void:
		var w := boyut.x
		var h := boyut.y
		var koyu := Color(0.02, 0.02, 0.04)
		draw_rect(Rect2(0, 0, w, h), koyu)
		for y in range(1, int(h) - 1):
			var k := float(y) / h
			draw_rect(Rect2(1, y, w - 2, 1), Color(0.07, 0.07, 0.1).lerp(Color(0.12, 0.09, 0.12), k))
		draw_rect(Rect2(1, 1, w - 2, 1), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(1, h - 2, w - 2, 1), Color(0.5, 0.52, 0.58, 0.5))
		for y in range(3, int(h) - 3, 3):
			draw_rect(Rect2(2, y, w - 4, 1), Color(1, 1, 1, 0.02))
		# zemin: çelik şerit + tehlike şeridi
		draw_rect(Rect2(2, zemin_y, w - 4, 1), Color(0.6, 0.62, 0.68))
		draw_rect(Rect2(2, zemin_y + 1, w - 4, 4), Color(0.22, 0.23, 0.28))
		BaslikEkrani._serit(self, Rect2(2, zemin_y + 5, w - 4, 4))


## Button hints: coloured buttons with their letters, then what they do.
class Ipucu extends Node2D:
	var ogeler: Array = []      # [button text, colour, label]
	var yazilar: Array = []

	var _ham: Array = []

	func _enter_tree() -> void:
		Dil.izle(_yenile)

	func _yenile() -> void:
		if not _ham.is_empty():
			kur(_ham)

	func kur(liste: Array) -> void:
		_ham = liste
		ogeler = []
		for o in liste:
			var c: Color = o[1]
			# v5.56: düğme simgesi / tuş kapağı kendi çizilir: sarı kutu yalnız düz metinde
			if Dil.cevir(o[0]).unicode_at(0) >= TusIpucu.TABAN:
				c.a = 0.0
			ogeler.append([o[0], c, o[2]])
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


class TelsizEkrani extends Node2D:
	var an := 0
	func _draw() -> void:
		var c := Color("73dfefa8")
		for x in [5,420]:
			var yon := 1 if x<200 else -1
			for y in [12,227]:
				draw_line(Vector2(x,y),Vector2(x+yon*14,y),c,1)
				draw_line(Vector2(x,y),Vector2(x,y+(10 if y==12 else -10)),c,1)
			for k in 12:
				var h := sin(k*0.71+an*0.07)
				var u := 2+roundi(5*absf(h))
				draw_line(Vector2(x,99+k*4),Vector2(x+yon*u,99+k*4),Color(c,0.5))
		# Açılışta sinemaskop perdesi yavaşça geri çekilir.
		var w := roundi(30.0*(1.0-smoothstep(0.0,44.0,float(an))))
		if w>0 and not Erisim.sakin():
			draw_rect(Rect2(0,0,426,w),Color("071021"))
			draw_rect(Rect2(0,240-w,426,w),Color("071021"))

var _telsiz: TelsizEkrani
# Işık hüzmeleri arka planda kalır. Menüye ve erişilebilirlik
# tercihlerine bağlı animasyon zamanı motorun 60 Hz sayacından gelir.
var _hd_fon: ColorRect
var _sahne12: Node2D
var _asker12: Sprite2D
var _ufuk12: Sprite2D
var _menu12: Sprite2D
static var _ufuk_doku: Array[Texture2D] = []      # menüye her dönüşte yeniden çözülmesin

func _hd_sahne_kur() -> void:
	_sahne12 = Node2D.new()
	add_child(_sahne12)
	if _ufuk_doku.is_empty():
		_ufuk_doku = [CizHD.ufuk(1, (W+14.0)/(H+4)), CizHD.ufuk(4, (W+14.0)/(H+4))]
	for i in 2:
		var kat := Sprite2D.new()
		kat.texture = _ufuk_doku[i]
		kat.centered = false
		kat.scale = Vector2.ONE*(H+4)/kat.texture.get_height()
		kat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		kat.position = Vector2(-7,-2)
		_sahne12.add_child(kat)
		if i==0:
			_ufuk12 = kat
		else:
			_menu12 = kat
	_sahne12.add_child(_gradyan(Color("030a1bb8"), Color("02081400"), Rect2(0,0,W,115)))
	_sahne12.add_child(_gradyan(Color("03071900"), Color("020713ed"), Rect2(0,106,W,H-106)))
	_asker12 = preload("res://oyun/oyuncu/hd_komando.gd").new()
	_sahne12.add_child(_asker12)
	_asker12._ara_poz(2,true)
	_asker12.scale = Vector2.ONE*0.196
	_asker12.position = Vector2(W-53,215)

func _hd_sahne_adim() -> void:
	_sahne12.visible = _hd_fon.visible
	if not _sahne12.visible:
		return
	var an := 0.0 if Erisim.sakin() else float(t)/60.0
	_menu12.modulate.a = 1.0-giris_alfa
	_menu12.position.x = -7.0+6.0*sin(an*0.23)
	_ufuk12.position.x = -7.0-6.0*sin(an*0.23)
	_asker12.visible = _kahraman_gorunur()
	_asker12.position.y = 215.0+sin(an*3.2)*0.65
	var kim := Gorunum.secili(1)
	if _asker12.kim != kim:
		_asker12.kim = kim
		_asker12.material.set_shader_parameter("ton",Color(_asker12.COLOURS.get(kim,"ff392b")))
		_asker12.material.set_shader_parameter("ozgun",kim=="kizil")

const FON_HD := """
shader_type canvas_item;
uniform float faz = 0.;
void fragment(){
	vec2 p = UV - vec2(0.5);
	float edge = smoothstep(0.28,0.73,length(p));
	float g = UV.x + 0.27 * UV.y;
	float beam = (1.0 - smoothstep(0.,0.12,abs(g-0.34-faz))) * (1.0-UV.y);
	float beam2 = (1.0 - smoothstep(0.,0.054,abs(g-0.44-faz))) * (1.0-UV.y);
	float glow = max(0.,1.0-length(p*vec2(1.95,2.75)+vec2(0.,1.0)));
	float haze = (beam*0.14+beam2*0.08+glow*0.18);
	vec3 col = mix(vec3(0.017,0.037,0.099),vec3(0.97,0.59,0.23),clamp(haze*5.6,0.,1.));
	COLOR = vec4(col,0.085+edge*0.48+haze*0.6);
}
"""

var _logo_hd: Sprite2D

func _ready() -> void:
	_sahne()
	_hd_sahne_kur()
	_hd_fon = ColorRect.new()
	_hd_fon.size = Vector2(W,H)
	_hd_fon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cam_mat := ShaderMaterial.new()
	cam_mat.shader = Shader.new()
	cam_mat.shader.code = FON_HD
	_hd_fon.material = cam_mat
	add_child(_hd_fon)
	_telsiz = TelsizEkrani.new()
	_telsiz.z_index = 4
	add_child(_telsiz)
	amblem = Amblem.new()
	amblem.position = Vector2(ORTA, -60)
	amblem.scale = Vector2(LOGO_OLCEK, LOGO_OLCEK)
	add_child(amblem)
	logo = Sprite2D.new()
	logo.texture = load("res://assets/baslik.png")
	logo.position = Vector2(ORTA, -60)
	logo.scale = Vector2(LOGO_OLCEK, LOGO_OLCEK)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = LOGO_SHADER
	logo.material = sm
	_logo_hd = Sprite2D.new()
	_logo_hd.texture = load("res://assets/hd/logo_hd.png")
	_logo_hd.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_logo_hd.scale = Vector2.ONE / 5.0
	_logo_hd.material = sm
	logo.add_child(_logo_hd)
	add_child(logo)
	# v5.43: slogan çelik, şeritli bir plakanın içinde (SloganPlaka)
	slogan_plaka = SloganPlaka.new()
	slogan_plaka.position = Vector2(0, SLOGAN_Y)
	add_child(slogan_plaka)
	slogan = _yazi("MAKİNE ORDUSUNA KARŞI", Vector2(ORTA, 4), Color("ffe3c0"), slogan_plaka)
	slogan.hiza = Yazi.Hiza.ORTA
	slogan.aralik = 1
	slogan_plaka.yazi = slogan
	var ver := _yazi(surum, Vector2(W - 5, 227), Color("9caec5"))
	ver.hiza = Yazi.Hiza.SAG
	var bant := ColorRect.new()
	bant.color = Color(0.03, 0.02, 0.07, 0.62)
	bant.position = Vector2(0, ALT_BANT)
	bant.size = Vector2(W, H - ALT_BANT)
	add_child(bant)
	bant.color = Color(0.03, 0.02, 0.07, 0.72)
	var cizgi := ColorRect.new()
	cizgi.color = Color(1.0, 0.7, 0.4, 0.5)
	cizgi.position = Vector2(0, ALT_BANT)
	cizgi.size = Vector2(W, 1)
	add_child(cizgi)
	bilgi = _yazi("", Vector2(ORTA, 227), YARDIM_RENK)
	bilgi.hiza = Yazi.Hiza.ORTA
	ipucu = Ipucu.new()
	ipucu.position = Vector2(ORTA, 227)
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
	var a := OS.get_cmdline_user_args()
	# test (v5.43): --baslik-iki 2 OYUNCU'yu seçer (kaydedilmez); sayfalar kurulmadan önce okunur
	if a.has("--baslik-iki"):
		Ayar.oyuncu_sayisi = 2
	_sayfa_kur("uyari" if uyari_goster else ("ana" if giris_atla else "giris"))
	if acilis_sayfa != "":
		_sayfa_kur(acilis_sayfa)    # v5.59: MAĞAZA'dan dönünce geldiği sayfa
	# test: --baslik-sayfa ana|diger|hazir|ayar|kontrol|jenerik|isik|uyari|modlar|magaza|enler açar
	var bi := a.find("--baslik-sayfa")
	if bi >= 0 and bi + 1 < a.size():
		_sayfa_kur(a[bi + 1])
		# v5.44 test: --enler-sekme N başarım sayfası (5 = ilk başarım sayfası)
		var ei := a.find("--enler-sekme")
		if ei >= 0 and ei + 1 < a.size() and a[bi + 1] == "enler":
			enler_sekme = int(a[ei + 1])
			_enler_goster()
	# test: --baslik-satir N seçili satırı belirler, --baslik-esc Esc'e basılmış gibi davranır
	var si := a.find("--baslik-satir")
	if si >= 0 and si + 1 < a.size() and not ids.is_empty():
		satir = clampi(int(a[si + 1]), 0, ids.size() - 1)
		serit.ilk = true
		_guncelle()
	if a.has("--baslik-esc"):
		esc()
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
	var arma := OyuncuGorunum.Ekipman.new()
	arma.name = "Arma"
	arma.position.y = 12
	arma.scale.x = -1
	kahraman.add_child(arma)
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
		var arma = kahraman.get_node("Arma")
		arma.kim = Gorunum.secili(1)
		arma.visible = on=="pg" and arma.kim in ["komando","hayalet","muhendis"]
		arma.queue_redraw()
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


func _kahraman_gorunur() -> bool:
	return sayfa in ["ana", "giris", "diger"]


var gunluk_secim := {}
func gunluk_ac() -> void:
	if is_instance_valid(_atlas):
		return
	_atlas = preload("res://game/gunluk.gd").new()
	_atlas.ayril.connect(_gunluk_don)
	add_child(_atlas)

func _gunluk_don(g: Dictionary) -> void:
	_atlas_kapat(-1)
	if not g.is_empty():
		gunluk_secim = g
		secim.emit("gunluk")

var _atlas
var _afis

func _atlas_ac() -> void:
	if is_instance_valid(_atlas):
		return
	_atlas = preload("res://game/menu_operasyon.gd").new()
	_atlas.n = level_i+1
	_atlas.acik = mini(21,pickable+1)
	_atlas.kapat.connect(_atlas_kapat)
	add_child(_atlas)
	Ses.play("menu")

func _atlas_kapat(i: int) -> void:
	_atlas.queue_free()
	_atlas = null
	dokunma_hit = 0
	if i<0:
		return
	level_i = clampi(i,0,pickable)
	if sayfa!="hazir":
		_sayfa_kur("hazir")
	satir = maxi(0,ids.find("baslat"))
	serit.ilk = true
	_guncelle()

func _sayfa_kur(ad: String) -> void:
	_afis = null
	sayfa = ad
	satir = 0
	ofs = 0
	# geniş / içerik dolu sayfalarda logo yok (yer açılır)
	var logo_yok := ad in ["modlar", "kontrol", "jenerik", "enler", "uyari", "hazir"]
	kahraman.visible = _kahraman_gorunur()
	logo.visible = not logo_yok
	amblem.visible = logo.visible
	if slogan:
		slogan_plaka.visible = ad == "ana" or ad == "giris"
		slogan_plaka.queue_redraw()
	for c in sayfa_kok.get_children():
		c.queue_free()
	acilis = 0
	serit = null
	basbar.visible = ad == "giris"
	ids.clear()
	etiketler.clear()
	degerler.clear()
	cubuklar.clear()
	ekler.clear()
	_kar_spr.clear()
	_kar_ad.clear()
	if ad == "giris":
		bilgi.text = "Ölümsüz makine ordusu sınırı geçti..."
		bilgi.position.y = 209
		ipucu.visible = true
		ipucu.kur([["{start}", Color("ffc060"), "BAŞLA"]])
		return
	# v5.43 (2. tur): düğme ipucu satırı kalktı; alttaki tek satır seçili satırı anlatır
	ipucu.kur([])
	ipucu.visible = false
	var satirlar: Array = []
	var genislik := 230.0
	var ust := 64.0
	var yuk := 0
	var alt_dayali := false        # satırlar panelin altına dayalı (içerik üstte)
	match ad:
		"ana":
			# v5.43 (2. tur): 5 satır; TEK OYUNCU | İKİ OYUNCU yan yana yarım plakalar (sol / sağ seçer)
			satirlar = [["basla", "TEK OYUNCU"], ["lan","AĞ OYUNU"], ["modlar", "ÖZEL MODLAR"], ["ayarlar", "AYARLAR"],
				["diger", "DİĞER"]]
			# v5.59: Google Play MAĞAZASI (Android): tam sürüm, kredi, karakterler
			if Satin.gerekli():
				satirlar.insert(2, ["premium", "MAĞAZA"])
			if not MOBIL:      # v5.52: iOS'ta çıkış yok
				satirlar.append(["cikis", "ÇIKIŞ"])
		"diger":
			satirlar = [["enler", "EN İYİLER"], ["kontrol", "KONTROLLER"], ["jenerik", "JENERİK"], ["geri", "GERİ"]]
		"hazir":
			genislik = 414.0
			satirlar = [["bolum", "LEVEL MAP" if Dil.ingilizce() else "BÖLÜM HARİTASI"], ["zorluk", "ZORLUK"]]
			if Ayar.oyuncu_sayisi == 2:
				satirlar += [["k1", "KARAKTER 1P"], ["k2", "KARAKTER 2P"]]
			else:
				satirlar += [["k1", "KARAKTER"]]
			satirlar += [["baslat", "OPERASYONU BAŞLAT"], ["geri", "GERİ"]]
			ust = 18.0
			yuk = 180
			alt_dayali = true
		"ayar":
			genislik = 258.0
			# v4.0: two pages - the game, then picture and sound
			satirlar = [["dil", "DİL / LANGUAGE"], ["karakter", "KARAKTER"], ["isi", "ISI SİSTEMİ"], ["telsiz", "TELSİZ"],
				["otoates", "OTOMATİK ATEŞ"], ["dmermi", "DÜŞMAN MERMİSİ"], ["egitim", "EĞİTİM"],
				["ayar2", "GÖRÜNTÜ VE SES >"], ["isik", "IŞIK HASSASİYETİ >"], ["geri", "GERİ"]]
			satirlar.insert(1, ["tempo", "KOŞU HIZI"])
			if Dokunmatik.kullanilabilir():
				satirlar.insert(1, ["dokun", "DOKUNMATİK >"])
				satirlar.insert(3, satirlar.pop_at(6))
		"ince":
			genislik = 264.0
			satirlar = [["profil","PROFİL"],["okos","ATEŞTE KOŞ"],["yardim","NİŞAN DESTEĞİ"],["cap0","ATEŞ BOYUTU"],["cap1","ZIPLA BOYUTU"],["cap2","ATIL BOYUTU"],["geri","GERİ"]]
		"dokun":
			genislik = 258.0
			satirlar = [["ince","HAZIR AYARLAR >"], ["koltip", "YÖN KOLU"], ["esik", "HASSASİYET"], ["kaydir", "ATEŞİ KORU"],
				["hedefleme", "NİŞAN"], ["otohedef","HEDEFTE ATEŞ"], ["solak", "SOLAK MODU"], ["dboyut", "DÜĞME BOYUTU"], ["dalfa", "GÖRÜNÜRLÜK"], ["geri", "GERİ"]]
		"ayar2":
			genislik = 258.0
			satirlar = [["evren", "EVREN"], ["muzik", "MÜZİK"], ["efekt", "EFEKT"], ["telses","TELSİZ SESİ"], ["mermi", "MERMİLER"], ["grafik", "GRAFİK"], ["kalite", "GÖRÜNTÜ KALİTESİ"], ["ekranhizi", "EKRAN HIZI"],
				["olcek", "GÖRÜNTÜ"], ["cozunurluk", "ÇÖZÜNÜRLÜK"], ["oran", "EKRAN ORANI"], ["tamekran", "TAM EKRAN"], ["titresim", "TİTREŞİM"], ["donma", "KISA DONMA"], ["fpsgoster", "FPS GÖSTER"], ["geri", "GERİ"]]
			if MOBIL:
				satirlar = satirlar.filter(func(r: Array) -> bool: return not r[0] in ["tamekran", "cozunurluk", "oran"])
		"isik":
			# v5.32: ışığa duyarlı epilepsi için ayrı sayfa (Erisim)
			genislik = 262.0
			satirlar = [["epimod", "EPİLEPSİ GÜVENLİ MOD"], ["flas", "EKRAN FLAŞLARI"], ["yanip", "YANIP SÖNME"],
				["sarsinti", "EKRAN SARSINTISI"], ["parlak", "PARLAK IŞIKLAR"], ["arka", "ARKA PLAN EFEKTLERİ"],
				["geri", "GERİ"]]
		"uyari":
			# v5.32: ilk açılış uyarısı; satırlar altta, metin üstte
			genislik = 394.0
			satirlar = [["uyari_devam", "DEVAM"], ["uyari_ayar", "IŞIK HASSASİYETİ AYARLARI"]]
			ust = 12.0
			yuk = 172
			alt_dayali = true
		"modlar":
			# ÖZEL MODLAR: ana menüdeki TEST BOTU da buraya taşındı (v5.43: ZORLUK da, arcade için).
			genislik = 250.0
			satirlar = [["atlas", "MISSION MAP" if Dil.ingilizce() else "BÖLÜM HARİTASI"], ["gunluk","DAILY MISSIONS" if Dil.ingilizce() else "GÜNLÜK GÖREVLER"], ["arcade", "ARCADE"], ["konvoy", "VEHICLE OPS" if Dil.ingilizce() else "ARAÇ GÖREVLERİ"], ["meydan", "MEYDAN OKUMA"], ["hat","SECRET LINES" if Dil.ingilizce() else "GİZLİ HATLAR"],
				["tur","BOSS RUSH" if Dil.ingilizce() else "PATRON MARATONU"], ["savun","LAST STAND" if Dil.ingilizce() else "SON MEVZİ"], ["magaza", "MAĞAZA"], ["tekvurus", "TEK VURUŞ"],
				["zorluk", "ZORLUK"], ["testbotu", "TEST BOTU"], ["geri", "GERİ"]]
			if MOBIL:
				satirlar = satirlar.filter(func(r: Array) -> bool: return r[0] != "testbotu")
		"magaza":
			# Her yetenek için bir satır; satır kimliği "y_" + yetenek kimliğidir.
			genislik = 260.0
			for y in Magaza.LISTE:
				satirlar.append(["y_" + str(y.id), str(y.ad)])
			# v5.41: görünümler de buradan alınır (OPERASYON HAZIRLIĞI'nda seçilir)
			for g in Gorunum.LISTE:
				if str(g.kilit) == "magaza":
					satirlar.append(["g_" + str(g.id), "KARAKTER: " + str(g.ad)])
			if Satin.gerekli():
				satirlar.append(["premium", "KREDİ SATIN AL"])
			satirlar.append(["geri", "GERİ"])
		"kontrol", "jenerik":
			genislik = 380.0
			satirlar = [["geri", "GERİ"]]
			ust = 40.0
			yuk = 137
			alt_dayali = true
		"enler":
			genislik = 380.0
			satirlar = [["geri", "GERİ"]]
			ust = 30.0
			yuk = 168
			alt_dayali = true
	var n := satirlar.size()
	var ana_sayfa := ad == "ana"
	if ad=="modlar":
		genislik = 384.0
		ust = 15.0
	if ana_sayfa:
		gor = n
		adim_y = 25.0 if n>=6 else ANA_ADIM
		top0 = ALT_BANT-PH-3-(n-1)*adim_y if n>=6 else ANA_UST
		slogan_plaka.visible = n<6
		yuk = 0
	else:
		adim_y = SATIR_ADIM
		if alt_dayali:
			gor = n
			top0 = ust + yuk - 6.0 - PH - (n - 1) * adim_y
		else:
			gor = mini(n, 7 if ad=="modlar" else GORUNUR_SATIR)
			top0 = ust + 14.0
			yuk = roundi(17.0 + gor * adim_y)
	kutu = Kutu.new()
	kutu.boyut = Vector2(genislik, yuk)
	kutu.position = Vector2(floorf(ORTA - genislik / 2), ust)
	if ad=="modlar":
		kutu.position.x = 8.0
	kutu.baslik = {"ince":"DOKUNMATİK • İNCE AYAR", "dokun": "DOKUNMATİK", "ayar": "AYARLAR", "ayar2": "GÖRÜNTÜ VE SES", "isik": "IŞIK HASSASİYETİ", "uyari": "IŞIK UYARISI",
		"kontrol": "KONTROLLER", "jenerik": "JENERİK", "diger": "DİĞER", "hazir": "OPERASYON HAZIRLIĞI",
		"enler": "EN İYİLER", "modlar": "ÖZEL MODLAR", "magaza": "MAĞAZA"}.get(ad, "")
	kutu.cizilsin = not ana_sayfa
	sayfa_kok.add_child(kutu)
	if kutu.baslik != "":
		var bt := _yazi(kutu.baslik, Vector2(kutu.position.x+floorf(kutu.boyut.x*0.5), ust - 4), Color("ffe6b0"), sayfa_kok)
		bt.hiza = Yazi.Hiza.ORTA
	var x0 := kutu.position.x
	# satır sütunu: ana menüde panelsiz, geniş; hazırlıkta sağ yarı; öbürlerinde panelin içi
	satir_ikonlu = ana_sayfa
	if ana_sayfa:
		satir_x = floorf(ORTA - genislik / 2)
		satir_w = genislik
	elif ad=="modlar":
		satir_x = x0+131
		satir_w = genislik-136
	elif ad == "hazir":
		satir_x = x0 + 176.0
		satir_w = genislik - 176.0 - 6.0
	else:
		satir_x = x0 + 4.0
		satir_w = genislik - 8.0
	satir_rect = []
	var ikonlar: Array = []
	var kirmizi: Array = []
	for i in n:
		satir_rect.append(Rect2(satir_x, top0 + i * adim_y, satir_w, PH))
		ikonlar.append(IKON_SATIR.get(satirlar[i][0], "") if ana_sayfa else "")
		if satirlar[i][0] == "baslat":
			kirmizi.append(i)
	plaka_veri = {"rects": satir_rect, "ikon": ikonlar, "secili": 0, "ana": ana_sayfa, "yarim": 0, "kirmizi": kirmizi}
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
		_kontrol_yazilari(x0, ust + 10.0)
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
			var jy := _yazi("", Vector2(ORTA, ust + 14 + i * 16), SARI if i == 0 else SOLUK, sayfa_kok)
			jy.hiza = Yazi.Hiza.ORTA
			jenerik_yazilar.append(jy)
		_jenerik_goster()
	if ad == "hazir":
		_onizleme_kur(x0, ust, yuk)
	if ad == "enler":
		enler_kok = Node2D.new()
		sayfa_kok.add_child(enler_kok)
		_enler_goster()
	for i in n:
		var rc: Rect2 = satir_rect[i]
		ids.append(satirlar[i][0])
		var et := _yazi(satirlar[i][1], rc.position, CELIK_YAZI, sayfa_kok)
		et.cerceve = false
		etiketler.append(et)
		var d := _yazi("", rc.position, DEGER, sayfa_kok)
		d.cerceve = false
		d.hiza = Yazi.Hiza.SAG
		degerler.append(d)
		var ek: Array = []
		# v5.42: silahla ilgili yeteneklerin yanında silah resmi (SilahIkon, assets/v543/silah/*_s.png)
		if ad == "magaza" and MAGAZA_SILAH.has(satirlar[i][0]):
			var mt: Texture2D = load("res://assets/v543/silah/%s_s.png" % MAGAZA_SILAH[satirlar[i][0]])
			var ms := Sprite2D.new()
			ms.texture = mt
			ms.centered = false
			sayfa_kok.add_child(ms)
			ek.append([ms, Vector2(164 + floorf((24.0 - mt.get_width()) / 2.0), floorf((PH - mt.get_height()) / 2.0))])
		if satirlar[i][0] in ["muzik", "efekt"]:
			var parcalar: Array = []
			for k in 10:
				var c := ColorRect.new()
				c.size = Vector2(5, 8)
				sayfa_kok.add_child(c)
				parcalar.append(c)
				ek.append([c, Vector2(satir_w - 96.0 + k * 7, floorf((PH - 8.0) / 2.0))])
			cubuklar.append([i, parcalar])
		ekler.append(ek)
	if ana_sayfa:
		# the second choice of the start row, in the middle of the panel
		secim2 = _yazi("İKİ OYUNCU", Vector2.ZERO, CELIK_YAZI, sayfa_kok)
		secim2.cerceve = false
	else:
		secim2 = null
	if ad in ["ana","modlar"]:
		_afis = preload("res://game/menu_vitrin.gd").new()
		_afis.ana = ad=="ana"
		_afis.acik = clampi(pickable+1,1,21)
		_afis.position = Vector2(16,92) if _afis.ana else Vector2(x0+5,ust+12)
		sayfa_kok.add_child(_afis)
	_guncelle()


# --------------------------------------------- v5.43: satır yerleşimi ----

## i. satırın dikdörtgeni (kaydırmada görünmeyen satır: genişlik 0).
func _satir_rect(i: int) -> Rect2:
	var vr := i - ofs
	if vr < 0 or vr >= gor:
		return Rect2(satir_x, -100.0, 0.0, PH)
	return Rect2(satir_x, roundf(top0 + vr * adim_y), satir_w, PH)


## Kaydırmayı seçili satıra göre ayarlar, tüm satırların (yazı, değer, ekler) yerini günceller.
func _yerlestir() -> void:
	if satir < ofs:
		ofs = satir
	elif satir >= ofs + gor:
		ofs = satir - gor + 1
	for i in ids.size():
		var rc := _satir_rect(i)
		satir_rect[i] = rc
		var gorunur := rc.size.x > 0.0
		etiketler[i].visible = gorunur
		degerler[i].visible = gorunur
		var lx := rc.position.x + (24.0 if satir_ikonlu else 12.0)
		if sayfa == "ana" and i == 0:
			lx = Plakalar.yarimlar(rc)[0].position.x + 24.0
		etiketler[i].position = Vector2(lx, rc.position.y + YAZI_DY)
		degerler[i].position = Vector2(rc.end.x - 19.0, rc.position.y + YAZI_DY)
		for e in ekler[i]:
			e[0].visible = gorunur
			e[0].position = rc.position + e[1]
	if secim2 and not ids.is_empty():
		var yl: Array = Plakalar.yarimlar(satir_rect[0])
		secim2.position = Vector2(yl[1].position.x + 24.0, satir_rect[0].position.y + YAZI_DY)
	kutu.ok_ust = ofs > 0
	kutu.ok_alt = ofs + gor < ids.size()
	kutu.queue_redraw()


# --------------------------------------------- v5.43: OPERASYON HAZIRLIĞI ----

func _onizleme_kur(x0: float, ust: float, yuk: int) -> void:
	_kar_spr.clear()
	_kar_ad.clear()
	_kar_mat.clear()
	_kar_ptr = [Gorunum.sira(str(Ayar.gorunum[0])), Gorunum.sira(str(Ayar.gorunum[1]))]
	for _i in 2:  # kilitli kayıtlı görünüm hazırlıkta MAVİ'ye düşer (oyun da öyle başlatırdı)
		if not Gorunum.acik_mi(str(Gorunum.LISTE[_kar_ptr[_i]].id)):
			_kar_ptr[_i] = 0
	var vit := Vitrin.new()
	vit.boyut = Vector2(160, yuk - 20)
	vit.zemin_y = 110.0
	vit.position = Vector2(x0 + 10, ust + 14)
	sayfa_kok.add_child(vit)
	var kisi := Ayar.oyuncu_sayisi
	for i in kisi:
		var cx := vit.position.x + (80.0 if kisi == 1 else (40.0 + 80.0 * i))
		var sp := Sprites.make_sprite()
		sp.scale = Vector2(2, 2)
		sp.position = Vector2(cx, vit.position.y + vit.zemin_y - 18.0 * 2.0)
		sayfa_kok.add_child(sp)
		var aksesuar := OyuncuGorunum.Ekipman.new()
		aksesuar.name = "Ekipman"
		aksesuar.position.y = 18
		sp.add_child(aksesuar)
		_kar_spr.append(sp)
		_kar_mat.append("")
		var ad_y := _yazi("", Vector2(cx, vit.position.y + vit.zemin_y + 13.0), CELIK_YAZI, sayfa_kok)
		ad_y.hiza = Yazi.Hiza.ORTA
		_kar_ad.append(ad_y)
		if kisi == 2:
			var et := _yazi("%dP" % (i + 1), Vector2(cx, vit.position.y + 8.0), Color("ffe6b0"), sayfa_kok)
			et.hiza = Yazi.Hiza.ORTA
	_onizleme_guncelle()


## Önizleme: seçili görünümlerin 2x bekleme animasyonu (kilitliyse gri siluet, adı yerine KİLİTLİ).
func _onizleme_guncelle() -> void:
	if _kar_spr.is_empty():
		return
	for i in _kar_spr.size():
		var g: Dictionary = Gorunum.LISTE[_kar_ptr[i]]
		var sp: Sprite2D = _kar_spr[i]
		var on := str(g.onek)
		var anahtar := ""
		if on in ["o7", "km"]:
			anahtar = "%s_%s" % [on, "bekle_1" if (t / 30) % 2 == 1 else "dur"]
		else:
			anahtar = "pg_bekle_%d" % ((t / 10) % OyuncuGorunum.BEKLE_N)
		var acik := Gorunum.acik_mi(str(g.id))
		if acik and not Erisim.sakin() and t%240>=170:
			var poz := "%s_kosa_f_%d_0"%[on,int(t/3)%8]
			if Sprites.has(poz):
				anahtar = poz
		var kos := acik and not Erisim.sakin() and t%240>=170
		var nefes := 0.0 if Erisim.sakin() or kos or not acik else sin(t*0.055)*0.012
		var boy := 43.0 if _kar_spr.size() == 1 else 34.0
		if preload("res://game/sahne/vitrin13.gd").goster(sp,str(g.id),(t/4)%8 if kos else 8,false,boy,not acik,nefes):
			sp.show()
			sp.get_node("Ekipman").hide()
		else:
			var imza := str(g.id) + str(acik)
			if _kar_mat[i] != imza:
				_kar_mat[i] = imza
				var m := ShaderMaterial.new()
				m.shader = preload("res://oyun/oyuncu/silah_boya.gdshader")
				Gorunum.boya_id(m, str(g.id))
				m.set_shader_parameter("siluet", not acik)
				sp.material = m
			Sprites.show(sp, anahtar)
			var aksesuar = sp.get_node("Ekipman")
			aksesuar.visible = acik and g.id in ["komando","hayalet","muhendis"]
			if aksesuar.visible:
				aksesuar.position = Vector2(0,18)+OyuncuGorunum.Ekipman.bag(anahtar)
				aksesuar.kim = g.id
				aksesuar.faz = 0 if Erisim.sakin() else (t/9)%8
				aksesuar.queue_redraw()
		sp.modulate = Color.WHITE
		var secili_oy: bool = satir < ids.size() and ids[satir] == ("k1" if i == 0 else "k2")
		var isim := Dil.cevir(str(g.ad) if acik else "KİLİTLİ")
		if _kar_spr.size() == 2:
			isim = isim.replace(" ", "\n")      # iki oyuncuda isimler alt alta, yan yana sığmaz
		_kar_ad[i].text = isim
		_kar_ad[i].color = SARI if secili_oy else (CELIK_YAZI if acik else Color(0.55, 0.52, 0.62))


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
	var b := _yazi("< %s >" % baslik, Vector2(ORTA, ust + 14), SARI, enler_kok)    # v5.37: +6 -> +8 (sekme başlığına değmesin)
	b.hiza = Yazi.Hiza.ORTA
	var sayfa_no := _yazi("%d / %d" % [enler_sekme + 1, _enler_sekme_sayisi()], Vector2(x0 + kutu.boyut.x - 10, ust + 14), SOLUK, enler_kok)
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
			var y := ust + 30 + (i - bas) * 21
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
		sat.position = Vector2(0, ust + 26 + i * 11)
		enler_kok.add_child(sat)
		var renk := SARI if i == 0 else (Color.WHITE if i < 3 else SOLUK)
		sat.kur(i + 1, str(k.get("ad", "?")), int(k.get("puan", 0)), int(k.get("bolum", 1)), renk,
			str(k.get("zorluk", "")), kutu.position.x + 20)


func _enler_not(t: String, ust: float) -> void:
	var y := _yazi(t, Vector2(ORTA, ust + 64), SOLUK, enler_kok)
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
	if Dil.dokunmatik:
		# v5.53: dokunmatik: ekran düğmeleri
		_yazi("DOKUNMATİK", Vector2(sol, ust + 6), SARI, sayfa_kok)
		var d := ["Joystick: hareket, yat, merdiven", "Ateş: ateş et   Zıpla: zıpla", "Atıl: mermiden kaç",
			"Silah: silah değiştir (basılı tut: aşırı yükleme)", "Duraklat: duraklat, devam"]
		for i in d.size():
			_yazi(d[i], Vector2(sol, ust + 20 + i * 12), SOLUK, sayfa_kok)
		return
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
		var y := _yazi(UYARI_SATIRLARI[i], Vector2(ORTA, ust + 17 + i * 12.0), SOLUK if i < 6 else Color("bfe8c8"), sayfa_kok)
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
		if Gorunum.acik_mi(id.substr(2)):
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
		"hat":
			return "< %d / 3 >" % (hat_i+1)
		"meydan":
			return "< %d / %d >" % [meydan_i + 1, Meydan.LISTE.size()]
		"tekvurus":
			return "< AÇIK >" if Ayar.tek_vurus else "< KAPALI >"
		"muzik":
			return "%d" % Ayar.ses_muzik
		"telses":
			return ("< B >" if Ayar.telsiz_swap else "< A >") if Ayar.telsiz_sesi else "< KAPALI >"
		"efekt":
			return "%d" % Ayar.ses_efekt
		"mermi":
			return "< PARLAK >" if Ayar.mermi_parlak else "< KLASİK >"
		"otoates":
			return "< AÇIK >" if Ayar.otomatik_ates else "< KAPALI >"
		"olcek":
			return "< TAM KAT >" if Ayar.olcek_tam else "< KESKİN >"
		"evren":
			return "< HD >" if Ayar.evren_modu in [0,64] else "< %s >" % (("RETRO %d" if Dil.ingilizce() else "ÖZEL %d") % Ayar.evren_modu)
		"grafik":
			return ("< FX + >" if Ayar.grafik_hd else "< FX - >") if Ayar.evren_modu==64 else ("< HD-2D >" if Ayar.grafik_hd else "< KLASİK >")
		"cozunurluk":
			return "< %s >" % Ayar.COZUNURLUK_ADLARI[Ayar.cozunurluk]
		"oran":
			return "< 16:10 >" if Ayar.oran_1610 else "< 16:9 >"
		"tamekran":
			return "< AÇIK >" if Ayar.tam_ekran else "< KAPALI >"
		"tempo":
			return "< SERİ >" if Ayar.seri_kosu else "< KLASİK >"
		"koltip":
			return "< SABİT >" if Ayar.sabit_kol else "< KAYAN >"
		"esik":
			return ["< DÜŞÜK >", "< ORTA >", "< YÜKSEK >"][Ayar.hassasiyet]
		"kaydir":
			return "< AÇIK >" if Ayar.kaydir_ates else "< KAPALI >"
		"profil":
			return ["< ARCADE >","< MODERN >","< AKILLI >"][Ayar.hedefleme] if Ayar.profil_uyuyor() else "< ÖZEL >"
		"okos":
			return "< AÇIK >" if Ayar.oto_kos else "< KAPALI >"
		"yardim":
			return ["< AZ >","< ORTA >","< GÜÇLÜ >"][Ayar.yardim]
		"cap0","cap1","cap2":
			return "< %%%d >" % Ayar.yari_cap[int(id.right(1))]
		"otohedef":
			return "< AÇIK >" if Ayar.hedef_ates else "< KAPALI >"
		"hedefleme":
			return ["< KLASİK >", "< SERBEST >", "< DESTEKLİ >"][Ayar.hedefleme]
		"solak":
			return "< AÇIK >" if Ayar.solak else "< KAPALI >"
		"dboyut":
			return "< %%%d >" % Ayar.dokunmatik_boyut
		"dalfa":
			return "< %%%d >" % Ayar.dokunmatik_alfa
		"kalite":
			if Ayar.pil:
				return "< BATTERY >" if Dil.ingilizce() else "< PİL >"
			return "< OTOMATİK >" if Ayar.uyarlanir else "< %s >" % Ayar.KALITE_ADLARI[Ayar.kalite]
		"ekranhizi":
			return "< %s >" % EkranHizi.ADLAR[Ayar.ekran_hizi]
		"fpsgoster":
			return "< AÇIK >" if Ayar.fps_goster else "< KAPALI >"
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
	if id=="gunluk":
		return "Daily missions and device rankings." if Dil.ingilizce() else "Günün üç görevi ve bu cihazdaki en iyi dereceler."
	if id=="atlas":
		return "Plot your route across both acts." if Dil.ingilizce() else "İki perdede görev seç, en iyi notunu gör."
	# Mağaza satırında yeteneğin açıklaması, kredi ve kaç yuva dolu.
	if id.begins_with("g_"):
		var gg := Gorunum.bul(id.substr(2))
		return "%s\nKREDİ %d" % [KARAKTER_ACIKLAMA.get(str(gg.id), ""), Ayar.kredi]
	if id == "k1" or id == "k2":
		var gk: Dictionary = Gorunum.LISTE[_kar_ptr[0 if id == "k1" else 1]]
		if not Gorunum.acik_mi(str(gk.id)):
			return "AÇILMA KOŞULU: %s" % Gorunum.kilit_yazisi(str(gk.id))
		var adim := ("WEAPON" if Dil.ingilizce() else "SİLAH") if Dil.dokunmatik else "SELECT"
		var tus := "DASH" if Dil.ingilizce() else "ATIL"
		return "%s + %s  /  12 s\n%s" % [adim,tus,preload("res://oyun/oyuncu/uzmanlik.gd").tanim(str(gk.id))]
	if id.begins_with("y_"):
		return "%s\nKREDİ %d, TAKILI %d / %d" % [str(Magaza.bul(id.substr(2)).aciklama), Ayar.kredi,
			Ayar.yetenek_takili.size(), Magaza.TAKILI_SINIR]
	match id:
		"tempo":
			return "Seri modda %25 daha hızlı koşarsın."
		"dokun":
			return "Düğmeleri ve yön kolunu ayarla."
		"koltip":
			return "Kayan kol parmağını takip eder."
		"esik":
			return "Yüksek ayarda küçük hareketler yeter."
		"kaydir":
			return "Ateşten zıplama veya atılmaya kaydır."
		"profil":
			return ["Sekiz yönlü kol ve ayrı ateş tuşu.","Ateşi sürükle. Koşarken geriye nişan al.","Hedef desteği ve otomatik ateş."][Ayar.hedefleme]
		"okos":
			return "Kolu bırakıp ateşe basınca sağa koş."
		"yardim":
			return "Destekli nişanda hedefe çekim miktarı."
		"cap0","cap1","cap2":
			return "Düğmeler çakışırsa normal boyut kullanılır."
		"otohedef":
			return "Nişan hattında düşman varsa ateş eder."
		"hedefleme":
			return "Ateşi sürükleyerek koşudan bağımsız nişan al.\nDestekli mod yakındaki hedefe yardım eder."
		"solak":
			return "Kolu sağa alır. Düğmeleri taşımak için\noyunu duraklat."
		"dboyut":
			return "Ekrandaki düğmelerin büyüklüğü."
		"dalfa":
			return "Düğmelerin saydamlığı. Yüksek değer: daha belirgin."
		"kalite":
			if Ayar.pil:
				return "Low effects. Auto refresh caps at 60.\nManual refresh stays unchanged." if Dil.ingilizce() else "Az efekt. Otomatik hız en çok 60 Hz.\nElle seçilen hız değişmez."
			if Ayar.uyarlanir:
				return "Auto adjusts quality to frame rate." if Dil.ingilizce() else "Akıcılık düşünce kalite azalır,\nhız sabitlenince yeniden yükselir."
			return "DÜŞÜK: ışık ve parlama kapalı, en akıcı; zayıf telefon.\nORTA: HD çözünürlük + ışık. YÜKSEK: parlama da açık."
		"ekranhizi":
			return "OTOMATİK: ekranın hızı (120 Hz telefonlarda 120).\nOyun mantığı hep 60; hızlı ekranda görüntü daha akıcı."
		"fpsgoster":
			return "Sol üstte FPS ve kare süresi göstergesi (test için)."
		"tekvurus":
			return "Klasik retro tarzı: her zorlukta tek vuruşta ölürsün.\nKarşılığında bölüm kredisi 1,5 kat."
		"magaza":
			return "Kazandığın krediyle kalıcı yetenek ve karakter al.\nKREDİ %d" % Ayar.kredi
		"premium":
			return "Tam sürüm, kredi paketleri ve tüm karakterler.\nÖdeme App Store ile." if OS.get_name() == "iOS" else "Tam sürüm, kredi paketleri ve tüm karakterler.\nÖdeme Google Play ile."
		"gorunum":
			return "Oyuncu başına karakter seç.\nBazıları kilitli; mağazadan ya da oyunu bitirince açılır."
		"basla":
			if Ayar.oyuncu_sayisi == 2:
				return "1P: ok tuşları + Z X C   2P: I J K L + U O P (ya da kollar)"
			return "Tek başına oyna. Sağ tuş: İKİ OYUNCU."
		"diger":
			return "En iyiler, kontroller ve jenerik."
		"baslat":
			if _kilitli_secili():
				return "Kilitli karakter seçili. Önce açık bir karakter seç."
			return "Seçimlerinle göreve çık."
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
		"lan":
			return "Wi-Fi veya internet üzerinden birlikte oyna."
		"modlar":
			return "Arcade, meydan okuma görevleri ve test botu."
		"konvoy":
			return "Eight missions. Solo or local driver and gunner." if Dil.ingilizce() else "Sekiz araç görevi. Tek kişi veya yerel sürücü ve nişancı."
		"arcade":
			return "Hikâyesiz, 21 bölüm arka arkaya, devam hakkı yok.\nVurulmadan öldürdükçe puan çarpanı büyür."
		"tur", "savun":
			return Sefer.bilgi(id)
		"hat":
			return YanHat.bilgi(hat_i)
		"meydan":
			# Görevin bölümü henüz açılmadıysa uyarır; açıksa en iyi madalya ve süre.
			var g: Dictionary = Meydan.sec(meydan_i)
			if Meydan.kilit(g)==22:
				return "YENİ OYUN +\nÖnce hikâyeyi tamamla."
			if Meydan.kilit(g) > Ayar.acik_bolum:
				return "%s\nÖnce %d. bölüme ulaş." % [str(g.ad), Meydan.kilit(g)]
			var ust: String = str(g.ad)
			if Ayar.madalyalar.has(g.id):
				var e: Dictionary = Ayar.madalyalar[g.id]
				ust += ", %s, %s" % [Meydan.MADALYA_AD[str(e.m)], Meydan.sure_yazi(int(e.sure))]
			return ust + "\n" + str(g.aciklama)
		"testbotu":
			return "Bot oyunu senin yerine baştan sona oynar ve\nbulduğu hataları raporlar (Select: durdur)."
		"muzik":
			return "Müzik sesi (0 = kapalı)."
		"telses":
			return "A/B swaps the two hero voices.\nRequires a system voice." if Dil.ingilizce() else "A/B, Kızıl ve Mavi’nin seslerini değiştirir.\nCihazda iki ses varsa fark duyulur."
		"efekt":
			return "Efekt sesi (0 = kapalı)."
		"mermi":
			return "PARLAK: yeni parlayan mermiler\nKLASİK: eski küçük mermiler"
		"otoates":
			return "AÇIK: ateş tuşunu basılı tut, silah\nkendi hızında sürekli ateş etsin"
		"evren":
			return "HD campaign. Retro modes keep one fixed style." if Dil.ingilizce() else "Ana oyun HD. Özel modlar tüm bölümlerde sabit."
		"grafik":
			if Ayar.evren_modu==64:
				return "Extra lighting and depth effects." if Dil.ingilizce() else "Ek ışık ve derinlik efektlerini ayarlar."
			return "HD-2D: ışık, parlama, derinlik, HD efektler\nKLASİK: sadece pikseller, efektsiz"
		"olcek":
			return "KESKİN: ekranı doldurur, pikseller net\nTAM KAT: sadece tam katlarla büyütür"
		"cozunurluk":
			return "Yüksek değer daha net, ekran kartını daha çok yorar.\nOTOMATİK: ekranının kendi çözünürlüğü."
		"oran":
			return "Pencerenin biçimi. Tam ekranda monitörün oranı\ngeçerlidir; görüntü hiç esnetilmez."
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
			return "Geri dön."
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
	_yerlestir()
	var rc: Rect2 = satir_rect[satir]
	var iki := Ayar.oyuncu_sayisi == 2
	# the start row: iki yarım plaka (TEK OYUNCU | İKİ OYUNCU); seçilen yarım parlak, öteki sönük
	if secim2 and ids[0] == "basla":
		var yl: Array = Plakalar.yarimlar(satir_rect[0])
		var on0 := satir == 0
		etiketler[0].text = "TEK OYUNCU"
		etiketler[0].color = (SARI if (on0 and not iki) else (CELIK_YAZI if not iki else CELIK_YAZI.darkened(0.45)))
		secim2.color = (SARI if (on0 and iki) else (CELIK_YAZI if iki else CELIK_YAZI.darkened(0.45)))
		if satir == 0:
			rc = yl[1 if iki else 0]
	if is_instance_valid(_afis):
		_afis.sec(ids[satir],etiketler[satir].text,satir,ids.size())
	plaka_veri["secili"] = satir
	plaka_veri["yarim"] = 1 if iki else 0
	plaka_a.queue_redraw()
	plaka_b.queue_redraw()
	serit.hedef_ayarla(rc)
	bilgi.text = _tek_satir(_aciklama(ids[satir]))
	bilgi.position.y = 227
	_onizleme_guncelle()


## Alttaki yardım yazısı tek satır olsun: çok satırlı açıklama boşlukla birleştirilir, sığmazsa ilk satır kalır.
func _tek_satir(txt: String) -> String:
	if not txt.contains("\n"):
		return txt
	var cev := Dil.cevir(txt)
	var parcalar: Array = []
	for ln in cev.split("\n"):
		parcalar.append(Dil.cevir(ln))
	var birlesik := " ".join(parcalar)
	if Yazi.width_of(birlesik) <= 360:
		return birlesik
	return str(parcalar[0]).rstrip(",:;") + ("." if str(parcalar[0]).ends_with(",") else "")


# ------------------------------------------------------------------ input --

func _physics_process(_delta: float) -> void:
	_hd_fon.visible = Ayar.evren==64 and Ayar.hd_etkin()
	_hd_sahne_adim()
	(logo.material as ShaderMaterial).set_shader_parameter("hd",false)
	_logo_hd.visible = _hd_fon.visible
	logo.self_modulate.a = 0.0 if _hd_fon.visible else 1.0
	amblem.self_modulate.a = logo.self_modulate.a
	if _hd_fon.visible and t%2==0:
		(_hd_fon.material as ShaderMaterial).set_shader_parameter("faz",0.0 if Erisim.sakin() else 0.06*sin(t*0.012))
	_telsiz.visible = sayfa in ["ana","giris","karakter"]
	if t%4==0 and _telsiz.visible:
		_telsiz.an = 28 if Erisim.sakin() else t
		_telsiz.queue_redraw()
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
	var sw := -1.0 if Erisim.sakin() else float(t % 240) / 60.0 - 0.6
	(logo.material as ShaderMaterial).set_shader_parameter("sweep", sw if t > 50 else -1.0)
	if serit:
		serit.t = t
		serit.adim()
	if basbar.visible:
		basbar.modulate.a = 1.0 if Erisim.sakin() else 0.82+0.18*sin(t*TAU/80.0)
	flas.color.a = maxf(0.0, flas.color.a - 0.05)
	# a panel slides up into place when it opens
	acilis += 1
	sayfa_kok.position.y = floorf(maxf(0.0, 12.0 - acilis * 2.0))
	sayfa_kok.modulate.a = clampf(acilis / 6.0, 0.0, 1.0)
	# logo drops in, then glows softly
	var k := 1.0 if Erisim.sakin() else clampf(t / 40.0, 0.0, 1.0)
	var e := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)
	logo.position.y = floorf(lerpf(-60.0, LOGO_Y, e))
	amblem.position.y = logo.position.y
	var parla := 0.95 + 0.05 * sin(t * 0.05)
	logo.modulate = Color(parla, parla, parla)
	kahraman.position.y = ZEMIN - 30 - 18 + kahraman_dy + (1 if (t / 40) % 2 == 1 else 0)
	_kahraman_kare()
	if sayfa == "hazir":
		_onizleme_guncelle()
	kahraman.visible = _kahraman_gorunur()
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
	hit |= dokunma_hit      # v5.52: dokunma / fare tıklaması
	dokunma_hit = 0
	if is_instance_valid(_atlas):
		_atlas.tus(hit)
		return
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
	elif step != 0:
		_degistir(ids[satir], step)
	if hit & (Girdi.START | Girdi.ZIPLA):
		_sec(ids[satir])
	elif hit & (Girdi.SELECT | Girdi.ATES):
		_geri()


## v5.52: dokunma / fare. `p` oyun resmi koordinatı (426x240). Satıra dokun = seç; seçili
## satıra tekrar dokun = onayla; değer satırında soldaki / sağdaki < > bölgesi değeri değiştirir.
## Eylem bir sonraki fizik karesinde normal tuş basışı gibi işlenir (dokunma_hit).
var dokunma_hit := 0


func kaydirilabilir() -> bool:
	return not is_instance_valid(_atlas) and sayfa != "giris" and ids.size() > gor and cikis == 0


func kaydir(adim: int) -> void:
	if not kaydirilabilir():
		return
	var yeni := clampi(ofs + adim, 0, ids.size() - gor)
	if yeni != ofs:
		ofs = yeni
		satir = clampi(satir, ofs, ofs + gor - 1)
		serit.ilk = true
		Ses.play("menu")
		_guncelle()


func tikla(p: Vector2) -> bool:
	if is_instance_valid(_atlas):
		_atlas.tikla(p)
		return true
	if sayfa=="ana" and cikis==0 and t>=12 and Rect2(16,92,70,105).has_point(p-sayfa_kok.position):
		_atlas_ac()
		return true
	if cikis > 0 or t < 12:
		return true
	if sayfa == "giris":
		if t > 20:
			dokunma_hit |= Girdi.START
		return true
	var q := p - sayfa_kok.position
	if kaydirilabilir():
		var rel := q - kutu.position - Vector2(kutu.boyut.x + 18.0, kutu.boyut.y * 0.5)
		if absf(rel.x) <= 17.0 and absf(rel.y) <= 36.0:
			kaydir(-gor if rel.y < 0 else gor)
			return true
	for i in ids.size():
		var rc: Rect2 = satir_rect[i]
		if rc.size.x <= 0.0 or not rc.has_point(q):
			continue
		var id: String = ids[i]
		if id=="gunluk":
			satir = i
			_guncelle()
			gunluk_ac()
			return true
		if id=="atlas" or (id=="bolum" and q.x<rc.position.x+130 and q.x>rc.position.x+20):
			_atlas_ac()
			return true
		var degerli: bool = degerler[i].text.begins_with("<") or id in ["muzik", "efekt"]
		if sayfa == "ana" and i == 0:
			# TEK OYUNCU | İKİ OYUNCU yarım plakaları
			var iki_mi := q.x >= rc.position.x + rc.size.x / 2.0
			if (Ayar.oyuncu_sayisi == 2) != iki_mi:
				satir = 0
				_degistir("basla", 1)
				return true
		if degerli and q.x >= degerler[i].position.x - Yazi.width_of(degerler[i].text) - 6:
			# Değeri gösteren gerçek okların her ikisi de dokunulabilir.
			satir = i
			_guncelle()
			var orta: float = degerler[i].position.x - Yazi.width_of(degerler[i].text) * 0.5
			dokunma_hit |= Girdi.SOL if q.x < orta else Girdi.SAG
			return true
		if i != satir:
			satir = i
			Ses.play("menu")
			_guncelle()
			if id in ["konvoy","lan","basla", "baslat", "ayarlar", "ayar2", "dokun", "ince", "modlar", "diger", "kontrol", "isik", "enler", "geri", "jenerik", "magaza"]:
				dokunma_hit |= Girdi.START
				return true
			if not (degerli and (q.x < rc.position.x + 26.0 or q.x > rc.end.x - 26.0)):
				return true
		if degerli and q.x < rc.position.x + 26.0:
			dokunma_hit |= Girdi.SOL
		elif degerli and q.x > rc.end.x - 26.0:
			dokunma_hit |= Girdi.SAG
		else:
			dokunma_hit |= Girdi.START
		return true
	if sayfa == "enler" or sayfa == "jenerik":
		if p.x < ORTA - 70.0:
			dokunma_hit |= Girdi.SOL
		elif p.x > ORTA + 70.0:
			dokunma_hit |= Girdi.SAG
	return true


## Yukarı / aşağı: bir sonraki satır (sarar).
func _komsu(yon: int) -> int:
	return wrapi(satir + yon, 0, ids.size())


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
		"hat":
			hat_i = wrapi(hat_i+step,0,3)
		"meydan":
			meydan_i = wrapi(meydan_i + step, 0, Meydan.LISTE.size())
		"tekvurus":
			Ayar.tek_vurus = not Ayar.tek_vurus
		"muzik":
			Ayar.ses_muzik = clampi(Ayar.ses_muzik + step, 0, 10)
			Ayar.ayar_degisti()
		"telses":
			var secim := wrapi((2 if Ayar.telsiz_swap else 1) + (step if step != 0 else 1),0,3) if Ayar.telsiz_sesi else (2 if step < 0 else 1)
			Ayar.telsiz_sesi = secim != 0
			Ayar.telsiz_swap = secim == 2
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
		"evren":
			var secim := wrapi(Ayar.EVRENLER.find(Ayar.evren_modu) + (step if step != 0 else 1),0,Ayar.EVRENLER.size())
			Ayar.evren_modu = Ayar.EVRENLER[secim]
			Ayar.evren_sec(1)
			Ayar.ayar_degisti()
		"grafik":
			Ayar.grafik_hd = not Ayar.grafik_hd
			Ayar.ayar_degisti()
		"cozunurluk":
			Ayar.cozunurluk = wrapi(Ayar.cozunurluk + (step if step != 0 else 1), 0, Ayar.COZUNURLUK.size())
			Ayar.ayar_degisti()
		"oran":
			Ayar.oran_1610 = not Ayar.oran_1610
			Ayar.ayar_degisti()
		"tamekran":
			Ayar.tam_ekran = not Ayar.tam_ekran
			Ayar.ayar_degisti()
		"tempo":
			Ayar.seri_kosu = not Ayar.seri_kosu
			Ayar.ayar_degisti()
		"koltip":
			Ayar.sabit_kol = not Ayar.sabit_kol
			Ayar.ayar_degisti()
		"esik":
			Ayar.hassasiyet = wrapi(Ayar.hassasiyet + step, 0, 3)
			Ayar.ayar_degisti()
		"kaydir":
			Ayar.kaydir_ates = not Ayar.kaydir_ates
			Ayar.ayar_degisti()
		"profil":
			Ayar.profil_sec(wrapi(Ayar.hedefleme+step,0,3))
			Ayar.ayar_degisti()
		"yardim":
			Ayar.yardim = wrapi(Ayar.yardim+step,0,3)
			Ayar.hedefleme = 2
			Ayar.ayar_degisti()
		"okos":
			Ayar.oto_kos = not Ayar.oto_kos
			Ayar.ayar_degisti()
		"cap0","cap1","cap2":
			var ci := int(id.right(1))
			Ayar.yari_cap[ci] = clampi(Ayar.yari_cap[ci]+step*5,75,105)
			Ayar.ayar_degisti()
		"otohedef":
			Ayar.hedef_ates = not Ayar.hedef_ates
			Ayar.ayar_degisti()
		"hedefleme":
			Ayar.hedefleme = wrapi(Ayar.hedefleme + step,0,3)
			Ayar.ayar_degisti()
		"solak":
			Ayar.solak = not Ayar.solak
			Ayar.ayar_degisti()
		"dboyut":
			Ayar.dokunmatik_boyut = clampi(Ayar.dokunmatik_boyut + step * 10, 60, 130)
			Ayar.ayar_degisti()
		"dalfa":
			Ayar.dokunmatik_alfa = clampi(Ayar.dokunmatik_alfa + step * 5, 15, 80)
			Ayar.ayar_degisti()
		"kalite":
			var sec := wrapi((4 if Ayar.pil else (3 if Ayar.uyarlanir else Ayar.kalite)) + (step if step != 0 else 1),0,5)
			Ayar.pil = sec == 4
			Ayar.uyarlanir = sec == 3
			Ayar.anlik_kalite = -1
			if not Ayar.pil:
				Ayar.kalite = (1 if OS.has_feature("mobile") else 2) if Ayar.uyarlanir else sec
			Ayar.ayar_degisti()
		"ekranhizi":
			Ayar.ekran_hizi = wrapi(Ayar.ekran_hizi + (step if step != 0 else 1), 0, EkranHizi.ADLAR.size())
			Ayar.ayar_degisti()
		"fpsgoster":
			Ayar.fps_goster = not Ayar.fps_goster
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
	if id=="gunluk":
		gunluk_ac()
		return
	if id in ["atlas","bolum"]:
		_atlas_ac()
		return
	if id=="konvoy":
		Ses.play("menu")
		secim.emit("konvoy")
		return
	if id=="lan":
		secim.emit("lan")
		return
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
		"premium":
			Ses.play("menu")
			secim.emit("premium")
		"magaza":
			Ses.play("menu")
			_sayfa_kur("magaza")
		"basla":
			# v5.43 (2. tur): oyuncu sayısı seçildi -> OPERASYON HAZIRLIĞI (bölüm, zorluk, karakter)
			Ses.play("menu")
			_sayfa_kur("hazir")
		"diger":
			Ses.play("menu")
			_sayfa_kur("diger")
		"baslat":
			# kilitli karakter seçiliyse başlamaz (eski KARAKTER SEÇ'te seçim yalnız açıkken kaydedilirdi)
			if _kilitli_secili():
				Ses.play("hit")
				return
			Ses.play("start")
			Ses.stop_song()
			flas.color.a = 0.85 * GeriBildirim.flas_olcek()
			cikis = 32 if Dil.dokunmatik else 50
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
		"arcade", "hat", "meydan", "tur", "savun":
			if id=="tur" and Ayar.acik_bolum<21:
				Ses.play("menu")
				return
			if id=="hat" and not YanHat.acik(hat_i):
				Ses.play("menu")
				return
			if id == "meydan" and Meydan.kilit(Meydan.LISTE[meydan_i]) > Ayar.acik_bolum:
				Ses.play("menu")
				return
			_ozel = id
			Ses.play("start")
			Ses.stop_song()
			flas.color.a = 0.85 * GeriBildirim.flas_olcek()
			cikis = 32 if Dil.dokunmatik else 50
		"ayar2", "dokun", "ince":
			Ses.play("menu")
			_sayfa_kur(id)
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


## OPERASYON HAZIRLIĞI'nda kilitli bir karakter gösteriliyor mu?
func _kilitli_secili() -> bool:
	for k in Ayar.oyuncu_sayisi:
		if not Gorunum.acik_mi(str(Gorunum.LISTE[_kar_ptr[k]].id)):
			return true
	return false


## Hangi sayfadan hangisine dönülür (ve dönülen sayfada hangi satır seçili olur).
const GERI_SAYFA := {
	"ince": ["dokun","ince"], "dokun": ["ayar", "dokun"],
	"magaza": ["modlar", "magaza"], "ayar2": ["ayar", "ayar2"], "uyari": ["giris", ""],
	"enler": ["diger", "enler"], "kontrol": ["diger", "kontrol"], "jenerik": ["diger", "jenerik"],
	"diger": ["ana", "diger"], "hazir": ["ana", "basla"], "modlar": ["ana", "modlar"], "ayar": ["ana", "ayarlar"],
}


func _geri() -> void:
	if is_instance_valid(_atlas):
		_atlas_kapat(-1)
		return
	Ses.play("menu")
	# Ana menüde geri tuşu: imleç ÇIKIŞ satırına atlar (oyundan çıkmaz; çıkış için A / START gerekir)
	if sayfa == "ana":
		satir = ids.size() - 1
		_guncelle()
		return
	if sayfa == "isik":
		var onceki := isik_donus
		_sayfa_kur(onceki)
		if onceki != "giris":
			satir = maxi(0, ids.find("isik"))
			_guncelle()
		return
	var g: Array = GERI_SAYFA.get(sayfa, ["ana", ""])
	_sayfa_kur(g[0])
	if g[1] != "":
		satir = maxi(0, ids.find(g[1]))
		_guncelle()


## Esc: back from a sub page (true); ana sayfada imleç ÇIKIŞ'a atlar (true, oyun kapanmaz);
## Giriş ekranında Esc ana menüyü açar.
func esc() -> bool:
	if cikis > 0:
		return true
	if sayfa == "giris":
		_sayfa_kur("ana")
		return true
	_geri()
	return true


func _cikis_adim() -> void:
	cikis -= 1
	var yanan: Yazi = etiketler[satir]
	yanan.visible = Erisim.bit(cikis, 2) == 0
	karanlik.color.a = clampf((30 - cikis) / 30.0, 0.0, 1.0)
	if cikis == 0:
		secim.emit(_ozel if _ozel != "" else "basla")
