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
const SARI := Color("ffe6a6")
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
	"hayalet": "Susturuculu tüfek • Atılınca görünmez",
	"muhendis": "İkiz perçin • Kurulan taret",
	"mavi": "Sektir veya soğut • Isı ve atılma sıfırlanır",
	"kamuflaj": "Sektir veya soğut • 3,25 sn korunma",
	"mor": "Sektir veya soğut • Takıma 2,25 sn kalkan",
	"oncu07": "Sektir veya soğut • Ek atılma",
	"kizil": "Enerji kılıcı ve kısa menzilli saçma • Atılınca devirir",
}
const RAF_ACIKLAMA := {
	"r": "Komando'nun kıyafeti. Yalnız görünümü değişir.",
	"b": "Mermilerinin ve namlu ışığının rengi. Hasarı değişmez.",
	"s": "Tüfeğinin kaplaması. Gücü değişmez.",
	"z": "Atılınca arkanda kalan gölgelerin rengi.",
	"d": "Yardımcı dronunun rengi. Gücü değişmez.",
	"v": "Kendine özgü saldırır. Yanındayken düşmanları yendikçe büyür ve ışıklanır, gücü değişmez.",
}
var _kar_ptr := [0, 0]              # KARAKTER SEÇ: oyuncu başına gösterilen görünümün sırası
var _kar_spr: Array = []            # oyuncu başına [kahraman resmi, adı]
var _gosteri: Tanitim
var _urun_not: Yazi                 # ürün sayfasındaki fiyat ya da durum
var _urun_uyari := ""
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

var logo: Sprite2D
var slogan: Yazi
var kutu: Kutu
var bilgi: Yazi
var sayfa_kok: Node2D
var karanlik: ColorRect
var kivilcim: Kivilcim
var basbar: Yazi                # "START'A BAS" on the first page
var ipucu: Ipucu                # button hints in the bottom band
var serit: SecimSeridi                # the selection bar
var slogan_plaka: SloganPlaka
var plaka_veri := {}               # v5.43: Plakalar'ın ortak verisi
var satir_rect: Array = []         # her satırın plaka dikdörtgeni
var ofs := 0                       # kaydırmalı sayfalarda ilk görünen satır
var gor := 99                      # görünen satır sayısı
var top0 := 0.0                    # ilk görünen satırın üstü
var adim_y := 27.0                 # satır adımı
var ekler: Array = []              # satır başına [[düğüm, plaka köşesine göre ofset]]
var plaka_a: Plakalar
var plaka_b: Plakalar
var giris_atla := false         # main.gd: --menu skips the START page
## v5.32: ilk açılışta ışığa duyarlılık uyarısı (main.gd; test koşularında kapalı) ve
## IŞIK HASSASİYETİ sayfasından geri dönülecek sayfa ("ana", "ayar" ya da "giris")
var uyari_goster := false
var kartlar: Array = []            # MODLAR sayfasının kartları
var _isiktan := false           # IŞIK sekmesi ilk açılış uyarısından açıldı
var _cokmeden := false          # TEŞHİS, beklenmedik kapanmadan sonra kendiliğinden açıldı
var acilis := 0                 # frames since the panel was opened (slide in)
var flas: ColorRect
var jenerik_t := 0

## v4.0: the credits (the CC-BY / OGA-BY art needs its authors named in the
## game); pages turn by themselves, left / right turns them too
const JENERIK := [
	["ATEŞ HATTI", "Tasarım, kod, bölümler, müzik ve ses: bu oyun için yapıldı",
		"Motor: Godot Engine (MIT)", "Yazı tipleri: Saira, Jersey, Tiny5, Changa,", "Sofia Sans, Noto Sans CJK (OFL 1.1)"],
	["KAHRAMAN VE ÇİZİMLER", "KOMANDO: \"Open Gunner\" - Master484 (CC-BY 3.0)",
		"Gaz bulutu: CraftPix.net (ücretsiz)",
		"Endüstri karoları: CraftPix.net (OGA-BY 3.0)",
		"Mermiler: Wenrexa (CC0)  -  Askeri üs: Chasersgaming (CC0)"],
	["ANSIMUZ (LUIS ZUNO)", "Sideview Sci-Fi, Warped, Gothicvania, SunnyLand,",
		"Cyberpunk City 2, Living Tissue, MegaBot, Underwater Diving,",
		"Space Background, Industrial Parallax - CC0 / serbest",
		"Altı şarkı CC0, dördüncü bölümünki serbest"],
	["OPENGAMEART.ORG", "Dark Fantasy Platformer Bestiary - derleyen Emcee Flesher;",
		"Stephen Challener (Redshrike), Balmer, Calciumtrice, surt, Evert,",
		"Puffalotti, William.Thompsonj (CC-BY / OGA-BY)",
		"Reaperbot, Spidbot, Cyber-Tooth, Space Merc - Emcee Flesher"],
	["TEŞEKKÜRLER", "Dark Winter Background - dlsxjvb1 (CC0)",
		"Ağ: libdatachannel, libjuice, libsrtp, usrsctp, mbed TLS, plog", "Ayrıntılı liste: KAYNAKLAR.txt", "Oynadığın için teşekkürler!"],
]

# Logonun üstünden geçen ışık şeridi: `sweep` 0..1 arası ilerledikçe çapraz
# bir bant piksel piksel logoyu aydınlatır.
const LOGO_SHADER := """
shader_type canvas_item;
uniform float sweep = -1.0;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float d = (px.x + px.y * 0.6) / (size.x + size.y * 0.6) - sweep;
	vec4 c = texture(TEXTURE, UV);
	float band = 1.0 - smoothstep(0.0, 0.05, abs(d));
	COLOR = vec4(mix(c.rgb, vec3(1.0, 0.98, 0.85), band * 0.75 * c.a), c.a) * tint;
}
"""


## v5.43: metal plaka stili. Koyu çelik plakalar, perçinler, eğimli kenarlar;
## seçili satır kırmızı plaka + sarı-siyah tehlike şeridi + ▶. Ana menü ve alt
## sayfalar aynı çizimi kullanır (Plakalar + SecimSeridi). Yanıp sönme yok:
## seçim değişince kırmızı plaka 2-3 karede yumuşakça kayar.

## Ana menü satırı -> ikon
const IKON_SATIR := {"modlar": "yildiz", "lan": "ag", "arkadas": "kisiler", "sezon": "hediye", "enler": "kupa", "magaza": "para", "ayar": "disli", "kontrol": "kumanda", "hakkinda": "liste", "promo": "hediye", "cikis": "guc"}
const CELIK_YAZI := Color("ebe5d8")
const PH := 24.0                 # düğme yüksekliği
const LOGO_Y := 33.0             # logonun merkezi
const SLOGAN_Y := 73.0           # slogan şeridinin üstü
const YARDIM_RENK := Color("dde5f8")
const ALT_BANT := 222.0          # alttaki koyu bandın üstü (tek satır yardım yazısı)
var MOBIL := OS.has_feature("mobile")   # v5.52: iOS / Android (ÇIKIŞ, TAM EKRAN, TEST BOTU satırları yok)


static func _bit(c: CanvasItem, ad: String, p: Vector2, renk: Color) -> void:
	preload("res://game/ikon13.gd").ciz(c,ad,p,renk)


## 12.30: HD menünün çizilmiş levhaları (araclar/grafik/hd_oto/menu1230.py, 9 piksel = 1 birim).
class Cizim:
	const PX := 9.0
	## ad -> [köşe payları (sol, üst, sağ, alt; piksel), dikdörtgenin dışına taşma (sol, üst, sağ, alt; birim)]
	const LEVHA := {"satir": [Vector4(320, 70, 560, 80), Vector4(1.4, 1.4, 1.4, 1.4)],
		"secili": [Vector4(330, 60, 60, 60), Vector4(0.4, 0, 1.2, 0)], "yarim": [Vector4(110, 60, 270, 80), Vector4(0.4, 0, 1.6, 0)],
		"kutu": [Vector4(330, 130, 330, 110), Vector4(3, 2.2, 3, 0.6)]}
	static var _s := {}

	static func stil(ad: String) -> StyleBoxTexture:
		if not _s.has(ad):
			var sb := StyleBoxTexture.new()
			var k: Vector4 = LEVHA[ad][0]
			sb.texture = load("res://assets/hd/menu/%s.webp" % ad)
			sb.texture_margin_left = k.x
			sb.texture_margin_top = k.y
			sb.texture_margin_right = k.z
			sb.texture_margin_bottom = k.w
			_s[ad] = sb
		return _s[ad]

	static func ciz(c: CanvasItem, ad: String, r: Rect2, renk := Color.WHITE) -> void:
		var kutu := stil(ad)
		kutu.modulate_color = renk
		var t: Vector4 = LEVHA[ad][1]
		r = r.grow_individual(t.x, t.y, t.z, t.w)
		c.draw_set_transform(r.position, 0.0, Vector2.ONE / PX)
		c.draw_style_box(kutu, Rect2(Vector2.ZERO, r.size * PX))
		c.draw_set_transform(Vector2.ZERO)


static func _dovme(c: CanvasItem, r: Rect2, sicak: bool, secili: bool, isik: float) -> void:
	if not secili:
		Cizim.ciz(c, "yarim" if r.size.x < 140.0 else "satir", r, Color.WHITE.darkened(-isik * 6.0))
		if sicak:
			Cizim.ciz(c, "secili", r, Color(0.7, 0.55, 0.55))
		return
	Cizim.ciz(c, "secili", r)
	var p := r.position
	var h := r.size.y
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(5, h * 0.5 - 3.8), p + Vector2(9.6, h * 0.5), p + Vector2(5, h * 0.5 + 3.8)]), Color("fff3d0"))

## Sarı-siyah tehlike şeridi (taralı, "/" yönünde), `r` içine.
static func _serit(c: CanvasItem, r: Rect2, sari := Color("f4c01c"), siyah := Color("1c1208")) -> void:
	c.draw_rect(r, siyah)
	var dik := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for i in range(-ceili(r.size.y / 6.0), ceili(r.size.x / 6.0) + 1):
		var x0 := r.position.x + i * 6.0
		for g in Geometry2D.intersect_polygons(dik, PackedVector2Array([Vector2(x0, r.position.y), Vector2(x0 + 3, r.position.y),
				Vector2(x0 + 3 + r.size.y, r.end.y), Vector2(x0 + r.size.y, r.end.y)])):
			CizHD.cokgen(c, g, sari.lightened(0.15), sari.darkened(0.15), Color.TRANSPARENT, 0.0)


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
		_hd(w, h)


	func _hd(w: float, h: float) -> void:
		Cizim.ciz(self, "kutu", Rect2(0, 0, w, h))
		if baslik != "":
			var tw := Yazi.width_of(baslik) + 34
			Cizim.ciz(self, "yarim", Rect2(floorf((w - tw) / 2.0), -11.5, tw, 24))
		if not (ok_ust or ok_alt):
			return
		for yon in [-1.0, 1.0]:      # sağ kenardaki sayfa düğmeleri
			var aktif := ok_ust if yon < 0.0 else ok_alt
			var r := Rect2(w + 5, h * 0.5 - 15 + yon * 18, 26, 30)
			CizHD.levha(self, r, Color("3b4c6b") if aktif else Color("1d2030"), Color("1c2537") if aktif else Color("131522"), 2.5, Color("6a819b") if aktif else Color("2c3143"), 0.7)
			var m := r.get_center()
			CizHD.isik(self, m + Vector2(-6, -yon * 3), m + Vector2(0, yon * 3), Color("ffc860") if aktif else Color("50576b"), 2.0)
			CizHD.isik(self, m + Vector2(6, -yon * 3), m + Vector2(0, yon * 3), Color("ffc860") if aktif else Color("50576b"), 2.0)


## Seçili olmayan düğmelerin çelik levhaları ve (katman 1) ikonları. `d`: {rects, ikon, secili, kirmizi}
class Plakalar extends Node2D:
	var d: Dictionary = {}
	var katman := 0             # 0: levhalar (seçim levhasının altında), 1: ikonlar (üstünde)

	func _draw() -> void:
		for i in mini(d.rects.size(), d.ikon.size()):      # sekme değişirken eski sayfa yeni satırlarla çizilebilir
			var r: Rect2 = d.rects[i]
			if r.size.x <= 0.0:
				continue          # kaydırmada görünmeyen satır
			if katman == 0:
				BaslikEkrani._dovme(self, r, i in d.kirmizi, false, 0.0)
			elif d.ikon[i] != "" and i != d.secili:
				BaslikEkrani._bit(self, d.ikon[i], Vector2(r.position.x + 10, r.position.y + floorf((r.size.y - 9.0) / 2.0)), BaslikEkrani.CELIK_YAZI)


## Seçili satır: kırmızı plaka, sağ ucunda sarı-siyah tehlike şeridi, solda ▶.
## Hedef değişince 2-3 karede yumuşakça kayar (flaş yok).
class SecimSeridi extends Node2D:
	var boyut := Vector2(100, 11)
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
		BaslikEkrani._dovme(self,Rect2(0,0,w,h),true,true,0.0)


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


## HAZIRLIK'ın sol yanı: kahramanın durduğu ışıklı sahne.
class Vitrin extends Node2D:
	const BOY := Vector2(158, 164)
	const AYAK := 110.0            # kahramanın ayak çizgisi; altı özel atışın gösterisi

	func _draw() -> void:
		CizHD.levha(self, Rect2(Vector2.ZERO, BOY), Color("1b2a45"), Color("0b1120"), 5.0, Color("4d6488"), 0.8)
		HudHD.cizgi(self, PackedVector2Array([Vector2(6, AYAK + 5), Vector2(BOY.x - 6, AYAK + 5)]), Color("4d6488"), 0.6)
		CizHD.bulut(self, Vector2(BOY.x * 0.5, 70), 78.0, Color(0.35, 0.6, 1.0, 0.20))
		draw_set_transform(Vector2(BOY.x * 0.5, AYAK), 0.0, Vector2(1.0, 0.16))
		CizHD.bulut(self, Vector2.ZERO, 70.0, Color(1.0, 0.72, 0.4, 0.55))
		draw_set_transform(Vector2.ZERO)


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

	var sus := Sezon.sus()      # 13.7: özel günde kıvılcım yerine kar ya da konfeti yağar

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
			p[3] += 0.05
			if not sus.is_empty():
				p[1] += p[2] * (0.5 if Erisim.sakin() else 1.3)
				if p[1] > Level.VIEW.y + 4:
					parca[i] = _yeni(-4)
				continue
			p[1] -= p[2]
			if p[1] < 30:
				parca[i] = _yeni(Level.VIEW.y + 4)
		queue_redraw()

	func _draw() -> void:
		for p: Array in parca if not sus.is_empty() else []:
			var yer := Vector2(p[0] + sin(p[3] * 0.4) * 6.0, p[1])
			var ton: Color = sus[p[5] % sus.size()]
			if sus[0] == Color.WHITE:      # kar
				CizHD.bulut(self, yer, 1.2 + p[4], ton)
			else:
				var d: Vector2 = Vector2.from_angle(p[3] * 0.8) * (1.6 + 0.7 * p[4])
				var en: Vector2 = d.orthogonal() * 0.6 * cos(p[3])
				if absf(cos(p[3])) > 0.05:
					draw_colored_polygon(PackedVector2Array([yer - d - en, yer + d - en, yer + d + en, yer - d + en]), Color(ton, 0.85))
		if not sus.is_empty():
			return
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
	_patron_gec()
	_asker12 = _asker_yap()
	_asker12.position = Vector2(W - _asker12.texture.get_width() / Cizim.PX, ASKER_Y)
	_sahne12.add_child(_asker12)


## Ana menünün arkasında, sisin içinden koyu bir patron gölgesi geçer. Her açılışta başka patron.
const GOLGELER := [["tepegoz", 188], ["karakoncolos", 134], ["kar_mekanigi", 146], ["son_muhafiz", 146], ["yuruyen_kovan", 154], ["demir_zihin", 208], ["arcura", 176]]

func _patron_gec() -> void:
	var g: Array = GOLGELER[Time.get_ticks_usec() % GOLGELER.size()]
	_patron = IskeletSerit.olustur("res://assets/v57/patron/" + g[0], g[1], 1.0, Vector2(g[1] * 0.5, g[1] - 1))
	_patron.scale = Vector2.ONE * (150.0 / g[1])
	_patron.modulate = Color(0.035, 0.06, 0.15, 0.62)
	_sahne12.add_child(_patron)
	_sahne12.move_child(_patron, 2)      # şehrin önünde, karartmanın arkasında


## Menünün çizilmiş askeri; rengi _asker_boya ile kahramana uyar.
func _asker_yap() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/hd/menu/asker.webp")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered = false
	s.offset.y = -s.texture.get_height()
	s.scale = Vector2.ONE / Cizim.PX
	s.material = ShaderMaterial.new()
	s.material.shader = preload("res://game/menu_asker.gdshader")
	s.material.set_shader_parameter("pelerin", load("res://assets/hd/menu/pelerin.webp"))
	return s


func _asker_boya(s: Sprite2D, kim: String, acik := true, silah := Gorunum.takili("s")) -> void:
	var kendi := Kahraman.LISTE.has(kim)      # 12.57: kendi çizimi olan kahraman
	var yol := "res://assets/hd/menu/asker_%s.webp" % kim if kendi else "res://assets/hd/menu/asker.webp"
	if s.texture.resource_path != yol:
		s.texture = load(yol)
		s.material.set_shader_parameter("pelerin", _pelerin_egimi(kim) if kendi else load("res://assets/hd/menu/pelerin.webp"))
	Gorunum.giydir(s.material, "cizim" if kendi else kim)
	Gorunum.silah_giydir(s.material, yol, silah)
	s.material.set_shader_parameter("acik", 1.0 if acik else 0.0)


## Çizilmiş kahramanın pelerini: ucu en çok dalgalanır. Mühendis'in pelerini yok.
func _pelerin_egimi(kim: String) -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.BLACK, Color.BLACK if kim == "muhendis" else Color.WHITE])
	g.fill_from = Vector2(0.66, 0.5)
	g.fill_to = Vector2(1.05, 0.1)
	return g


const ASKER_Y := 213.0          # ayak hizası

func _hd_sahne_adim() -> void:
	var an := 0.0 if Erisim.sakin() else float(t)/60.0
	_menu12.modulate.a = 1.0-giris_alfa
	_menu12.position.x = -7.0+6.0*sin(an*0.23)
	_ufuk12.position.x = -7.0-6.0*sin(an*0.23)
	_patron.visible = sayfa == "ana" and not Erisim.sakin()
	if _patron.visible:
		var yol := fposmod(t * 0.22, 760.0)
		_patron.position = Vector2(W + 120.0 - yol, 214.0 + sin(t * 0.09) * 1.2)
		_patron.goster("Walk", int(t / 6) % 8)
	_asker12.visible = _kahraman_gorunur()
	_asker12.position.y = ASKER_Y + sin(an * 1.6) * 0.3
	_asker12.material.set_shader_parameter("an", an)
	_asker_boya(_asker12, Gorunum.secili(1))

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

func _ready() -> void:
	_hd_sahne_kur()
	kivilcim = Kivilcim.new()
	_sahne12.add_child(kivilcim)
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
	logo = Sprite2D.new()
	logo.position = Vector2(ORTA, -60)
	logo.scale = Vector2.ONE / Cizim.PX
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = LOGO_SHADER
	logo.material = sm
	add_child(logo)
	_logo_sec()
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
	geri_plaka = GeriPlaka.new()
	add_child(geri_plaka)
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
	# test: --baslik-sayfa ana|hazir|ayar|modlar|enler|magaza|kontrol|hakkinda|teshis|meydanlar|hatlar|uyari açar
	var bi := a.find("--baslik-sayfa")
	if bi >= 0 and bi + 1 < a.size():
		var ui := a.find("--baslik-urun")      # test: --baslik-sayfa urun --baslik-urun z_atl_gok
		if ui >= 0:
			urun = a[ui + 1]
		_sayfa_kur(a[bi + 1])
		# test: --baslik-sekme N (sayfanın sekmesi), --baslik-yaprak N
		var ei := a.find("--baslik-sekme")
		if ei >= 0:
			_sekme_son[sayfa] = int(a[ei + 1])
			_sayfa_kur(sayfa)
		ei = a.find("--baslik-yaprak")
		if ei >= 0:
			_yaprak(int(a[ei + 1]))
	# test: --baslik-satir N seçili satırı belirler, --baslik-esc Esc'e basılmış gibi davranır
	var si := a.find("--baslik-satir")
	if si >= 0 and si + 1 < a.size() and not ids.is_empty():
		satir = clampi(int(a[si + 1]), -1, ids.size() - 1)
		if serit:
			serit.ilk = true
		_guncelle()
	if a.has("--baslik-esc"):
		esc()


## Logo dile göre değişir: ATEŞ HATTI ya da LINE OF FIRE.
func _logo_sec() -> void:
	var ad := "res://assets/hd/menu/logo_%s.webp" % ("tr" if Dil.turkce() else "en")
	if logo.texture == null or logo.texture.resource_path != ad:
		logo.texture = load(ad)


func _yazi(s: String, p: Vector2, c := Color.WHITE, parent: Node = null) -> Yazi:
	var y := Yazi.new()
	y.text = s
	y.position = p
	y.color = c
	(parent if parent else self).add_child(y)
	return y


var giris_alfa := 1.0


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


# ------------------------------------------------------------------ pages --

## 12.34: menü düzeni. Ana sayfadan her ekrana en çok iki dokunuşla varılır:
##   ana: büyük OYNA, dört büyük düğme (MODLAR, AĞ OYUNU, EN İYİLER, MAĞAZA), altta AYARLAR, TUŞLAR, HAKKINDA, ÇIKIŞ
##   modlar: üç sekmede resimli kartlar (MenuKart)      ayar: beş sekme (AyarTablosu)
##   liste sayfaları: satırlar sığmazsa kayar            hazir: büyük kahraman ve seçimler
## Yeni sayfa: _sayfa_verisi'ne ekle. Yeni mod: MODLAR tablosuna kart, _sec'e iş ekle.
const MODLAR := [
	["hikaye", "HİKÂYE", ["atlas", "gunluk", "arcade", "konvoy", "hatlar", "arti"]],
	["yaris", "YARIŞ", ["kosu", "gunkosu", "meydanlar", "idman", "tur", "savun"]],
	["birlikte", "BİRLİKTE", ["iki", "lan", "duzen"]]]
const MOD_AD := {"kosu": "RASTGELE KOŞU", "gunkosu": "GÜNÜN KOŞUSU", "atlas": "BÖLÜM HARİTASI", "gunluk": "GÜNLÜK GÖREVLER", "arcade": "ARCADE", "konvoy": "ARAÇ GÖREVLERİ", "hatlar": "GİZLİ HATLAR",
	"arti": "YENİ OYUN +", "meydanlar": "MEYDAN OKUMA", "idman": "PATRON İDMANI", "tur": "PATRON MARATONU", "savun": "SON MEVZİ", "iki": "AYNI EKRANDA", "lan": "AĞ OYUNU", "duzen": "BÖLÜM DÜZENLEYİCİ"}
## 12.42: mağaza: karta basınca ürün sayfası (urun) açılır; orada denenir, alınır, takılır.
const MAGAZA := [["p", "FIRSATLAR"], ["y", "YETENEKLER"], ["g", "KAHRAMANLAR"], ["r", "RENKLER"], ["s", "SİLAH"], ["bz", "İZLER"], ["vd", "DRONLAR"]]      # [raflar, sekmenin adı]
static var urun := ""               # ürün sayfasındaki ürün: y_<yetenek>, g_<kahraman> ya da bir raftan (Gorunum.RAF) r_, b_, z_, d_, v_, s_
const BASLIKLAR := {"ayar": "AYARLAR", "modlar": "MODLAR", "hazir": "HAZIRLIK", "enler": "EN İYİLER", "magaza": "MAĞAZA", "sezon": "SEZON", "kontrol": "TUŞLAR",
	"hakkinda": "HAKKINDA", "teshis": "TEŞHİS", "uyari": "IŞIK UYARISI", "meydanlar": "MEYDAN OKUMA", "hatlar": "GİZLİ HATLAR", "idman": "PATRON İDMANI"}
const IDMAN := [["patron", "PATRONLAR"], ["ara", "ARA PATRONLAR"]]
var _tus_bekle := false
var molada := false                # mola menüsünden açıldı: yalnız AYARLAR, GERİ bölüme döner
var idman_g := []                  # seçilen patron: DusmanDosyasi.idman satırı
## Geri dönülen sayfa ve orada seçili olacak düğme
const GERI_SAYFA := {"modlar": ["ana", "modlar"], "ayar": ["ana", "ayar"], "hazir": ["ana", "oyna"], "enler": ["ana", "enler"], "magaza": ["ana", "magaza"], "sezon": ["ana", "sezon"],
	"kontrol": ["ana", "kontrol"], "hakkinda": ["ana", "hakkinda"], "teshis": ["hakkinda", "teshis"], "meydanlar": ["modlar", "meydanlar"],
	"hatlar": ["modlar", "hatlar"], "idman": ["modlar", "idman"], "urun": ["magaza", ""]}
const ENLER := [["kariyer", "KARİYER"], ["puan", "PUANLAR"], ["basarim", "BAŞARIMLAR"], ["dosya", "DÜŞMANLAR"]]
## Dokunuşla hemen çalışmayan, önce açıklaması okunan satırlar (para harcanır)
const ONAYLI := ["premium", "al"]

var sekmeler: Array = []            # [kimlik, ad, ...]
var sekme := 0
static var _sekme_son := {}                # sayfa -> en son açık sekme
var serit_sekme: SekmeSeridi
var geri_plaka: GeriPlaka
var izgara := false                 # düğmeler satır değil: dört yönde gezilir
var alt_sayfa := 0                  # EN İYİLER içindeki yaprak
var icerik: Node2D                  # EN İYİLER ve HAKKINDA'nın yazıları
var _patron: Node2D                 # ana menünün arkasından geçen patron gölgesi


## Sekme şeridi: seçili sekme sıcak, ötekiler çelik.
class SekmeSeridi extends Node2D:
	var rects: Array = []
	var adlar: Array = []
	var secili := 0
	var odak := false

	func kur(liste: Array, x: float, y: float, w: float) -> void:
		# Sekme çoksa genişliği yazısına göre: uzun adlar okunur kalır
		var esit := (w - (liste.size() - 1) * 3.0) / liste.size()
		var enler := liste.map(func(s: Array) -> float: return maxf(24.0, Yazi.width_of(s[1])) + 10.0)
		var toplam: float = enler.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
		var sikisik := enler.any(func(e: float) -> bool: return e > esit)
		for i in liste.size():
			var en: float = enler[i] / toplam * esit * liste.size() if sikisik else esit
			var r := Rect2(x, y, en, 20)
			x += en + 3.0
			rects.append(r)
			var ad := Yazi.new()
			ad.text = liste[i][1]
			ad.hiza = Yazi.Hiza.ORTA
			ad.cerceve = false
			ad.golge = true
			ad.scale = Vector2.ONE * minf(1.0, (en - 10.0) / maxf(1.0, Yazi.width_of(liste[i][1])))
			ad.position = Vector2(r.get_center().x, y + 5.0)
			add_child(ad)
			adlar.append(ad)

	func _draw() -> void:
		for i in rects.size():
			var on := i == secili
			adlar[i].color = BaslikEkrani.SARI if on else BaslikEkrani.CELIK_YAZI.darkened(0.2)
			BaslikEkrani.Cizim.ciz(self, "secili" if on else "yarim", rects[i], Color.WHITE if on else Color(0.75, 0.75, 0.8))
			if on and odak:
				HudHD.cizgi(self, PackedVector2Array([rects[i].position + Vector2(6, 18), rects[i].position + Vector2(rects[i].size.x - 6, 18)]), Color("fff2a0"), 1.4)


## FIRSATLAR sekmesinin altı: kaç ürün toplandı, sıradaki ödül ne?
class KoleksiyonCubugu extends Node2D:
	const EN := 398.0

	func _ready() -> void:
		var n := Magaza.koleksiyon()
		var kalan := Magaza.ODUL.filter(func(o: Array) -> bool: return o[0] > n)
		_yaz("KOLEKSİYON %d / %d" % [n, Magaza.satilanlar(Magaza.TUMU).size()], 6.0, Yazi.Hiza.SOL)
		if not kalan.is_empty():
			var o: Array = kalan[0]
			_yaz("%d ÜRÜNDE: %s" % [o[0], Dil.cevir("%d KREDİ" % o[1] if o[1] is int else str(Magaza.bilgi(o[1]).ad))], EN - 6.0, Yazi.Hiza.SAG)

	func _yaz(metin: String, x: float, hiza: int) -> void:
		var y := Yazi.new()
		y.text = metin
		y.hiza = hiza
		y.scale = Vector2.ONE * 0.8
		y.position = Vector2(x, 2.5)
		y.golge = true
		y.color = BaslikEkrani.CELIK_YAZI if hiza == Yazi.Hiza.SOL else BaslikEkrani.SARI
		add_child(y)

	func _draw() -> void:
		CizHD.levha(self, Rect2(0, 0, EN, 13), Color("16223a"), Color("0b1120"), 3.0, Color("4d6488"), 0.6)
		var oran := Magaza.koleksiyon() / float(Magaza.satilanlar(Magaza.TUMU).size())
		if oran > 0.0:
			CizHD.levha(self, Rect2(1, 1, (EN - 2.0) * oran, 11), Color("c8641e"), Color("7a3410"), 2.5, Color.TRANSPARENT, 0.0)
		for o in Magaza.ODUL:
			var x: float = EN * o[0] / Magaza.satilanlar(Magaza.TUMU).size() - 1.0
			HudHD.cizgi(self, PackedVector2Array([Vector2(x, 10), Vector2(x, 12.5)]), Color("ffc868"), 1.2)


## Sol üstteki GERİ düğmesi (alt sayfaların hepsinde aynı yerde).
class GeriPlaka extends Node2D:
	const ALAN := Rect2(6, 5, 58, 20)

	func _ready() -> void:
		var y := Yazi.new()
		y.text = "GERİ"
		y.position = ALAN.position + Vector2(20, 5)
		y.color = BaslikEkrani.CELIK_YAZI
		y.cerceve = false
		y.golge = true
		add_child(y)
		Dil.izle(queue_redraw)

	func _draw() -> void:
		var y: Yazi = get_child(0)      # uzun dillerde (ZURÜCK, INDIETRO) yazı düğmeye sığar
		y.scale = Vector2.ONE * minf(1.0, 34.0 / maxf(1.0, Yazi.width_of(y.text)))
		y.position.y = ALAN.position.y + 10.0 - 5.0 * y.scale.y
		BaslikEkrani.Cizim.ciz(self, "yarim", ALAN)
		var m := ALAN.position + Vector2(11, 10)
		HudHD.cizgi(self, PackedVector2Array([m + Vector2(3, -4), m + Vector2(-2, 0), m + Vector2(3, 4)]), Color("ffd98f"), 1.8)


## Sağ üstteki kredi (mağazada). Mağaza sürümünde kredi paketlerini açan düğmedir.
class KrediPlaka extends Node2D:
	const ALAN := Rect2(330, 5, 90, 20)
	var alinir := false
	var secili := false:
		set(yeni):
			secili = yeni
			queue_redraw()

	func _ready() -> void:
		var y := Yazi.new()
		y.text = "KREDİ %d" % Ayar.kredi
		y.position = Vector2(ALAN.end.x - (20.0 if alinir else 8.0), ALAN.position.y + 5.0)
		y.hiza = Yazi.Hiza.SAG
		y.color = Color("ffd98f")
		y.cerceve = false
		y.golge = true
		y.scale = Vector2.ONE * minf(1.0, (ALAN.size.x - 30.0) / maxf(1.0, Yazi.width_of(y.text)))
		add_child(y)

	func _draw() -> void:
		BaslikEkrani.Cizim.ciz(self, "secili" if secili else "yarim", ALAN)
		if alinir:
			var m := ALAN.end - Vector2(11, 10)
			for v in [Vector2(3.4, 0), Vector2(0, 3.4)]:
				HudHD.cizgi(self, PackedVector2Array([m - v, m + v]), Color("8cf0a0"), 1.8)


## Sayfanın düğmeleri: [[kimlik, ad], ...]
func _sayfa_verisi(ad: String) -> Array:
	match ad:
		"ana":
			var s := [["oyna", "OYNA"], ["modlar", "MODLAR"], ["magaza", "MAĞAZA"], ["lan", "AĞ OYUNU"], ["arkadas", "ARKADAŞLAR"], ["sezon", "%s %d" % [Dil.cevir("SEZON"), Sezon.adim()]],
				["enler", "EN İYİLER"], ["ayar", "AYARLAR"], ["kontrol", "TUŞLAR"], ["hakkinda", "HAKKINDA"]] \
				+ ([["promo", "PROMO KOD"]] if Satin.gerekli() else [])
			if not Surdur.al().is_empty():      # 12.63: yarım kalan oyun
				s[0][1] = "YENİ OYUN"
				s.push_front(["devam", "DEVAM ET"])
			return s if MOBIL else s + [["cikis", "ÇIKIŞ"]]
		"modlar":
			return MODLAR[sekme][2].map(func(k: String) -> Array: return [k, MOD_AD[k]])
		"ayar":
			return sekmeler[sekme][2].map(func(k: String) -> Array: return [k, {"tuslar": "TUŞLAR >", "kayit": "KAYIT >"}.get(k, "") if not AyarTablosu.T.has(k) else AyarTablosu.ad(k)])
		"hazir":
			var s := [["bolum", "BÖLÜM"], ["zorluk", "ZORLUK"], ["kisi", "OYUNCU"], ["k1", "KAHRAMAN"]]
			if Ayar.oyuncu_sayisi == 2:
				s = s.slice(0, 3) + [["k1", "KAHRAMAN 1P"], ["k2", "KAHRAMAN 2P"]]
			return s + [["baslat", "BAŞLA"]]
		"meydanlar":
			return range(Meydan.LISTE.size() - 1).map(func(i: int) -> Array: return ["m_%d" % i, str(Meydan.LISTE[i].ad)])
		"idman":
			return range(DusmanDosyasi.idman(sekme == 0).size()).map(func(i: int) -> Array: return ["i_%d" % i, DusmanDosyasi.idman(sekme == 0)[i][2]])
		"hatlar":
			return range(3).map(func(i: int) -> Array: return ["h_%d" % i, str(YanHat.HATLAR[i].ad)])
		"magaza":
			var on: String = MAGAZA[sekme][0]
			var s := []
			for raf in on:
				var liste: Array = Gorunum.RAF[raf][1] if Gorunum.RAF.has(raf) else {"p": Magaza.PAKETLER, "y": Magaza.LISTE, "g": Gorunum.LISTE}[raf]
				s.append_array(liste.filter(func(g: Dictionary) -> bool: return not g.has("yol") or Gorunum.renk_acik(g.id) or raf + "_" + g.id in Sezon.gorunen()).map(func(g: Dictionary) -> Array: return [raf + "_" + str(g.id), str(g.ad)]))
			if on == "p":
				s = Magaza.gunun().map(func(u: String) -> Array: return [u, str(Magaza.bilgi(u).ad)]) + s
			return s + ([["premium", "KREDİ AL"]] if Satin.gerekli() else [])
		"urun":
			return [["dene", "DENE"], ["al", ""]]
		"hakkinda":
			return [["teshis", "TEŞHİS"], ["puan", "PUAN VER"] if MOBIL else ["testbotu", "TEST BOTU"]]
		"kontrol":
			return [] if Dil.dokunmatik else Tuslar.ADLAR.keys().map(func(e: String) -> Array: return ["t_" + e, Tuslar.ADLAR[e]]) + [["t_", "VARSAYILANA DÖN"]]
		"teshis":
			return [["rapor_gonder", "RAPORU GÖNDER"], ["rapor_kopya", "RAPORU KOPYALA"]]
		"uyari":
			return [["uyari_devam", "DEVAM"], ["uyari_ayar", "IŞIK AYARLARI"]]
	return []


func _sayfa_kur(ad: String) -> void:
	_afis = null
	sayfa = ad
	satir = 0
	ofs = 0
	izgara = ad in ["ana", "modlar", "magaza"]
	logo.visible = ad in ["ana", "giris"]
	slogan_plaka.visible = logo.visible
	geri_plaka.visible = GERI_SAYFA.has(ad)
	for c in sayfa_kok.get_children():
		c.queue_free()
	acilis = 0
	serit = null
	serit_sekme = null
	icerik = null
	basbar.visible = ad == "giris"
	for l in [ids, etiketler, degerler, cubuklar, ekler, satir_rect, _kar_spr, kartlar]:
		l.clear()
	ipucu.visible = ad == "giris"
	if ad == "giris":
		bilgi.text = "Ölümsüz makine ordusu sınırı geçti..."
		bilgi.position.y = 209
		ipucu.kur([["{start}", Color("ffc060"), "BAŞLA"]])
		return
	sekmeler = {"modlar": MODLAR, "idman": IDMAN, "sezon": SezonSayfasi.SEKMELER, "magaza": MAGAZA, "enler": ENLER, "ayar": AyarTablosu.sekmeler(Dokunmatik.kullanilabilir(), MOBIL, molada)}.get(ad, [])
	sekme = clampi(_sekme_son.get(ad, 0), 0, maxi(0, sekmeler.size() - 1))
	var satirlar := _sayfa_verisi(ad)
	# panel
	kutu = Kutu.new()
	kutu.cizilsin = ad != "ana"
	kutu.boyut = Vector2(414, 186) if ad != "uyari" else Vector2(394, 200)
	kutu.position = Vector2(floorf(ORTA - kutu.boyut.x / 2.0), 32 if ad != "uyari" else 14)
	kutu.baslik = BASLIKLAR.get(ad, "") if ad != "urun" else _urun_adi()
	sayfa_kok.add_child(kutu)
	var p := kutu.position
	if kutu.baslik != "":
		_yazi(kutu.baslik, Vector2(ORTA, p.y - 4), Color("ffe6b0"), sayfa_kok).hiza = Yazi.Hiza.ORTA
	if not sekmeler.is_empty():
		serit_sekme = SekmeSeridi.new()
		serit_sekme.kur(sekmeler, p.x + 8, p.y + 15, kutu.boyut.x - 16)
		serit_sekme.secili = sekme
		sayfa_kok.add_child(serit_sekme)
	_yerlesim(ad, satirlar.size(), p)
	plaka_veri = {"rects": satir_rect, "secili": 0, "kirmizi": [satirlar.size() - 1] if ad in ["hazir", "urun"] else [], "ikon": satirlar.map(func(s: Array) -> String: return IKON_SATIR.get(s[0], "") if ad == "ana" else "")}
	if not ad in ["modlar", "magaza"]:
		plaka_a = Plakalar.new()
		plaka_a.d = plaka_veri
		sayfa_kok.add_child(plaka_a)
		serit = SecimSeridi.new()
		sayfa_kok.add_child(serit)
		plaka_b = Plakalar.new()
		plaka_b.d = plaka_veri
		plaka_b.katman = 1
		sayfa_kok.add_child(plaka_b)
	for i in satirlar.size():
		_satir_ekle(i, satirlar[i])
	match ad:
		"ana":
			_afis = preload("res://game/menu_vitrin.gd").new()
			_afis.position = Vector2(16, 92)
			_afis.acik = clampi(pickable + 1, 1, Hikaye.SON)
			sayfa_kok.add_child(_afis)
		"hazir":
			_onizleme_kur(p)
		"magaza":
			_odul_goster()
			if sekme == 0:
				var c := KoleksiyonCubugu.new()
				c.position = p + Vector2(8, 168)
				sayfa_kok.add_child(c)
			if not Satin.gerekli():
				sayfa_kok.add_child(KrediPlaka.new())
		"urun":
			_urun_kur(p)
		"sezon":
			var s := SezonSayfasi.new()
			s.gun = sekme == 1
			s.position = p + Vector2(6, 38)
			sayfa_kok.add_child(s)
			var u := s.odul()
			var k := _kart_yap(u, str(Magaza.bilgi(u).ad), Rect2(s.position + s.KART.position, s.KART.size), "SENİN" if Magaza.sahip(u) else "")
			k.secili = true
		"enler", "hakkinda":
			icerik = Node2D.new()
			sayfa_kok.add_child(icerik)
			alt_sayfa = 0
			jenerik_t = 0
			_icerik_goster()
		"kontrol":
			if Dil.dokunmatik:
				_kontrol_yazilari(p.x + 12.0, p.y + 22.0)
		"teshis":
			_teshis_yazilari(p.x + 16.0, p.y + 22.0)
		"uyari":
			_uyari_yazilari(p.y + 4.0)
			if not Ayar.isik_uyarisi_goruldu:      # bir kez gösterilir
				Ayar.isik_uyarisi_goruldu = true
				Ayar.kaydet()
	_guncelle()


## Düğmelerin yerleri. Liste sayfalarında `gor` satır görünür, fazlası kayar.
func _yerlesim(ad: String, n: int, p: Vector2) -> void:
	gor = n
	match ad:
		"ana":
			var yarim := int(not Surdur.al().is_empty())
			satir_rect.append(Rect2(98, 90, 230 - yarim * 82, 42))
			if yarim:
				satir_rect.append(Rect2(248, 90, 80, 42))
			for i in 4:
				satir_rect.append(Rect2(98 + (i % 2) * 116, 137 + (i / 2) * 27, 114, 24))
			satir_rect.append(Rect2(334, 84, 84, 20))      # SEZON: askerin üstünde
			var m := n - 6 - yarim
			for i in m:
				satir_rect.append(Rect2(15 + i * (315.0 / m), 199, 315.0 / m - 2.0, 20))
		"modlar", "magaza":
			var kredi := ad == "magaza" and Satin.gerekli()      # sonuncusu sağ üstteki kredi düğmesi
			n -= int(kredi)
			var sutun := (3 if n > 2 else 2) if ad == "modlar" else (5 if n > 12 else (4 if n > 4 else 2))
			var kat := ceili(n / float(sutun))
			var en := (398.0 - (sutun - 1) * 6.0) / sutun
			var boy := (141.0 - (kat - 1) * 6.0 - (15.0 if ad == "magaza" and sekme == 0 else 0.0)) / kat      # FIRSATLAR: altta koleksiyon çubuğu
			for i in n:
				satir_rect.append(Rect2(p.x + 8 + (i % sutun) * (en + 6.0), p.y + 40 + (i / sutun) * (boy + 6.0), en, boy))
			if kredi:
				satir_rect.append(KrediPlaka.ALAN)
		"urun":
			satir_rect.append(Rect2(p.x + 172, p.y + 122, 236, 28))
			satir_rect.append(Rect2(p.x + 172, p.y + 153, 236, 28))
		"hazir":
			for i in n:
				satir_rect.append(Rect2(p.x + 172, p.y + 15 + i * 27.0, 236, PH))
			satir_rect[n - 1] = Rect2(p.x + 172, p.y + 153, 236, 28)
		"hakkinda", "teshis", "uyari":      # düğmeler altta yan yana
			var en := (kutu.boyut.x - 12.0) / n
			for i in n:
				satir_rect.append(Rect2(p.x + 6 + i * en, kutu.position.y + kutu.boyut.y - 32, en - 2.0, PH))
			izgara = true
		_:
			top0 = p.y + (40.0 if not sekmeler.is_empty() else 16.0)
			gor = mini(n, 5 if not sekmeler.is_empty() else 6)
			adim_y = 28.5
			for i in n:
				satir_rect.append(_satir_yeri(i))


func _satir_yeri(i: int) -> Rect2:
	if i < ofs or i >= ofs + gor:
		return Rect2()
	return Rect2(kutu.position.x + 6, top0 + (i - ofs) * adim_y, kutu.boyut.x - 12, PH)


func _kart_yap(id: String, ad: String, r: Rect2, kisa: String) -> MenuKart:
	var kart := MenuKart.new()
	var asker: Sprite2D = null
	if sayfa != "modlar":
		var urunler: Array = Magaza.bilgi(id).get("urunler", [id])
		for u in urunler:
			if u.left(2) in ["g_", "r_"]:
				asker = _asker_yap()
				asker.flip_h = true
				_asker_boya(asker, u.substr(2), true)
			elif u.left(2) in ["b_", "z_", "d_"]:
				kart.tur = u.left(1)
				kart.ton = Magaza.bilgi(u).ton
			elif u.begins_with("s_") and not asker:      # kahraman yakından: tüfeği görünsün
				kart.tur = "s"
				asker = _asker_yap()
				_asker_boya(asker, Gorunum.secili(1), true, u.substr(2))
			elif u.begins_with("v_"):
				kart.tur = "d"
				kart.govde = u.substr(2)
		if urunler.size() > 1:
			kart.tur = "p"
			kart.resimler = urunler.filter(func(u: String) -> bool: return u.begins_with("y_"))
		if sayfa == "magaza" and not Magaza.sahip(id):
			kart.indirim = Magaza.indirim(id)
	sayfa_kok.add_child(kart)      # önce ağaca: kahraman çizimi _ready içinde kurulur
	kart.kur(id, ad, r, kisa, asker)
	return kart


func _satir_ekle(i: int, s: Array) -> void:
	ids.append(s[0])
	if s[0] == "premium" and sayfa == "magaza":
		var plaka := KrediPlaka.new()
		plaka.alinir = true
		sayfa_kok.add_child(plaka)
		kartlar.append(plaka)
		return
	if sayfa in ["modlar", "magaza"]:
		kartlar.append(_kart_yap(s[0], s[1], satir_rect[i], _deger(s[0]) if sayfa == "magaza" else _kart_notu(s[0])))
		return
	var et := _yazi(s[1], Vector2.ZERO, CELIK_YAZI, sayfa_kok)
	et.cerceve = false
	et.golge = true
	etiketler.append(et)
	var d := _yazi("", Vector2.ZERO, DEGER, sayfa_kok)
	d.cerceve = false
	d.hiza = Yazi.Hiza.SAG
	degerler.append(d)
	if i == 0 and s[0] in ["oyna", "devam"]:
		et.boyut = Yazi.BUYUK
	var ek: Array = []
	if s[0] in ["muzik", "efekt"]:
		var parcalar: Array = []
		for k in 10:
			var c := ColorRect.new()
			c.size = Vector2(9, 9)
			sayfa_kok.add_child(c)
			parcalar.append(c)
			ek.append([c, Vector2(240 + k * 12, 7.5)])
		cubuklar.append([i, parcalar])
	ekler.append(ek)


## Kartın köşesindeki kısa not: kilit ya da ilerleme.
func _kart_notu(id: String) -> String:
	match id:
		"tur", "arti":
			return "" if Ayar.acik_bolum >= 21 else "KİLİTLİ"
		"meydanlar":
			return "%d / %d" % [Ayar.madalyalar.size(), Meydan.LISTE.size()]
		"hatlar":
			return "" if YanHat.acik(0) else "KİLİTLİ"
		"atlas":
			return "%d / %d" % [clampi(pickable + 1, 1, Hikaye.SON), Hikaye.SON]
	return ""


func _sekme_sec(yeni: int) -> void:
	_sekme_son[sayfa] = wrapi(yeni, 0, sekmeler.size())
	Ses.play("menu")
	var odak := satir < 0
	_sayfa_kur(sayfa)
	acilis = 6          # aynı sayfa: panel yeniden kayıp gelmesin
	if odak or ids.is_empty():
		satir = -1
		_guncelle()


## Kaydırma sonrası yazıların yeri.
func _yerlestir() -> void:
	if not izgara and not sayfa in ["hazir", "urun"]:
		if satir >= 0:
			ofs = clampi(ofs, satir - gor + 1, satir)
		for i in ids.size():
			satir_rect[i] = _satir_yeri(i)
	for i in etiketler.size():
		var rc: Rect2 = satir_rect[i]
		var gorunur := rc.size.x > 0.0
		etiketler[i].visible = gorunur
		degerler[i].visible = gorunur
		var ikonlu: bool = plaka_veri.ikon[i] != ""
		if ids[i] == "devam":
			etiketler[i].scale = Vector2.ONE * minf(1.0, (rc.size.x - 44.0) / maxf(1.0, Yazi.width_of(etiketler[i].text, Yazi.BUYUK)))
			etiketler[i].position = rc.position + Vector2(34, 7)
			degerler[i].position = rc.position + Vector2(34.0 + Yazi.width_of(degerler[i].text), 27)
		elif ids[i] == "oyna" and i == 0:
			etiketler[i].position = rc.position + Vector2(34, 13)
			degerler[i].position = Vector2(rc.end.x - 22, rc.position.y + 16)
		else:
			var orta := rc.position.y + rc.size.y * 0.5
			var yer := rc.size.x - (32.0 if ikonlu else 24.0) - (Yazi.width_of(degerler[i].text) + 12.0 if degerler[i].text != "" else 0.0)
			var k := minf(1.0, yer / maxf(1.0, Yazi.width_of(etiketler[i].text)))
			var alt := 6 + int(ids[0] == "devam")
			if sayfa == "ana" and i >= alt:      # alt sıranın yazıları aynı boyda
				for j in range(alt, ids.size()):
					k = minf(k, yer / maxf(1.0, Yazi.width_of(etiketler[j].text)))
			etiketler[i].scale = Vector2.ONE * k
			etiketler[i].position = Vector2(rc.position.x + (24.0 if ikonlu else 14.0), roundf(orta - 5.0 * k))
			degerler[i].position = Vector2(rc.end.x - 19.0, roundf(orta - 5.0))
		for e in ekler[i]:
			e[0].visible = gorunur
			e[0].position = rc.position + e[1]
	var kayar := not izgara and gor < ids.size()
	kutu.ok_ust = kayar and ofs > 0
	kutu.ok_alt = kayar and ofs + gor < ids.size()
	kutu.queue_redraw()


# --------------------------------------------- HAZIRLIK ----

## Solda büyük kahraman: menünün askeri, seçilen kahramanın renginde. Kilitliyse koyu gölge.
func _onizleme_kur(p: Vector2) -> void:
	_kar_ptr = [Gorunum.sira(str(Ayar.gorunum[0])), Gorunum.sira(str(Ayar.gorunum[1]))]
	for i in 2:      # kilitli kayıtlı görünüm hazırlıkta MAVİ'ye düşer (oyun da öyle başlatırdı)
		if not Gorunum.acik_mi(str(Gorunum.LISTE[_kar_ptr[i]].id)):
			_kar_ptr[i] = 0
	var vit := Vitrin.new()
	vit.position = p + Vector2(8, 15)
	sayfa_kok.add_child(vit)
	var kisi := Ayar.oyuncu_sayisi
	for i in kisi:
		var s := _asker_yap()
		s.flip_h = true
		s.scale *= 0.92 if kisi == 1 else 0.7
		var en := s.texture.get_width() * s.scale.x
		s.position = Vector2(vit.position.x + (80.0 if kisi == 1 else 42.0 + 78.0 * i) - en * 0.5, vit.position.y + Vitrin.AYAK)
		sayfa_kok.add_child(s)
		var ad := _yazi("", Vector2(vit.position.x + (79.0 if kisi == 1 else 40.0 + 78.0 * i), vit.position.y + 3.0), CELIK_YAZI, sayfa_kok)
		ad.hiza = Yazi.Hiza.ORTA
		_kar_spr.append([s, ad])
	# 12.36: seçili kahramanın özel atışı altta kendi kendine oynar
	_gosteri = Tanitim.new("ozel", Rect2(vit.position + Vector2(4, Vitrin.AYAK + 5), Vector2(150, Vitrin.BOY.y - Vitrin.AYAK - 9)))
	_gosteri.zaferli = true
	sayfa_kok.add_child(_gosteri)
	if kisi == 1:
		_kart = KahramanKart.new()
		_kart.position = Vector2(179, 155)
		sayfa_kok.add_child(_kart)
	_onizleme_guncelle()


var _kart: KahramanKart

func _onizleme_guncelle() -> void:
	if sayfa != "hazir":
		return
	_gosteri.goster(str(Gorunum.LISTE[_kar_ptr[1 if satir >= 0 and satir < ids.size() and ids[satir] == "k2" else 0]].id))
	if _kar_spr.size() == 1:
		_kart.goster(str(Gorunum.LISTE[_kar_ptr[0]].id), true)
	for i in _kar_spr.size():
		var g: Dictionary = Gorunum.LISTE[_kar_ptr[i]]
		var acik := Gorunum.acik_mi(str(g.id))
		_asker_boya(_kar_spr[i][0], str(g.id), acik, Gorunum.taktigi("s", i + 1))
		var ad: Yazi = _kar_spr[i][1]
		ad.text = str(g.ad) if acik else "KİLİTLİ"
		ad.color = CELIK_YAZI if acik else Color(0.6, 0.58, 0.68)
		ad.scale = Vector2.ONE * minf(1.0, (150.0 if _kar_spr.size() == 1 else 72.0) / maxf(1.0, Yazi.width_of(ad.text)))


# --------------------------------------------- MAĞAZA ----

func _urun_adi() -> String:
	return str(Magaza.bilgi(urun).ad)


## Ürün sayfası: solda resim ya da özel atışını gösteren kahraman, sağda ne işe yaradığı ve fiyatı.
func _urun_kur(p: Vector2) -> void:
	var vit := Vitrin.new()
	vit.position = p + Vector2(8, 15)
	sayfa_kok.add_child(vit)
	var icindeki: Array = Magaza.bilgi(urun).get("urunler", [urun])
	if not icindeki[0].begins_with("y_"):
		var s := _asker_yap()
		s.flip_h = true
		s.scale *= 0.92
		s.position = vit.position + Vector2(80.0 - s.texture.get_width() * s.scale.x * 0.5, Vitrin.AYAK)
		var giyilen: String = icindeki[0].substr(2) if icindeki[0].left(2) in ["g_", "r_"] else Gorunum.secili(1)
		var kaplama := Gorunum.takili("s")
		for u in icindeki:
			if u.begins_with("s_"):
				kaplama = u.substr(2)
		var dronlu := urun.left(2) in ["v_", "d_"]
		if dronlu:      # dron ürününde vitrinde dronun kendisi durur
			s.free()
		else:
			_asker_boya(s, giyilen, true, kaplama)
			sayfa_kok.add_child(s)
		_gosteri = Tanitim.new({"z_": "iz", "d_": "dron", "v_": "dron", "p_": "dron"}.get(urun.left(2), "ozel"), Rect2(vit.position + Vector2(4, Vitrin.AYAK + 5), Vector2(150, Vitrin.BOY.y - Vitrin.AYAK - 9)))
		_gosteri.kim = "mavi" if urun.begins_with("b_") else giyilen
		_gosteri.ton = Magaza.bilgi(icindeki[-1]).get("ton", Color.TRANSPARENT)
		_gosteri.govde = urun.substr(2) if urun.begins_with("v_") else Gorunum.takili("v")
		_gosteri.silah = kaplama
		_gosteri.zaferli = urun.begins_with("g_")
		_gosteri.takim = icindeki.size() > 1
		sayfa_kok.add_child(_gosteri)
		if dronlu:
			_gosteri.buyuk = Tanitim.dron(sayfa_kok, vit.position + Vector2(76, Vitrin.AYAK - 52), 4.2, _gosteri.ton, _gosteri.govde).get_child(0)
	else:
		var r := _kart_yap(urun, "", Rect2(vit.position + Vector2(5, 5), Vitrin.BOY - Vector2(10, 10)), "")
		r.secili = true
	var y := p.y + 22.0
	if urun.begins_with("p_"):
		for u in icindeki:
			_yazi(str(Magaza.bilgi(u).ad), Vector2(p.x + 176, y), CELIK_YAZI, sayfa_kok)
			var not_ := _yazi("SENİN" if Magaza.sahip(u) else "MERMİLER" if u.begins_with("b_") else MAGAZA.filter(func(s: Array) -> bool: return u.left(1) in s[0])[0][1], Vector2(p.x + 404, y), SOLUK, sayfa_kok)
			not_.hiza = Yazi.Hiza.SAG
			not_.scale = Vector2.ONE * 0.8
			y += 15.5
	else:
		var metin := Yazi.sar(Dil.cevir(_urun_aciklama(urun)).replace("\n", " "), 228.0)
		for satir_ in metin:
			_yazi(satir_, Vector2(p.x + 176, y), CELIK_YAZI, sayfa_kok)
			y += 15.0 if metin.size() < 4 else 13.6
	if urun.begins_with("v_"):
		var n := int(Ayar.dron_tecrube.get(urun.substr(2), 0))
		var sv := DronGovde.seviye_bul(urun.substr(2))
		var hedef: int = DronGovde.TECRUBE[mini(sv, DronGovde.TECRUBE.size() - 1)]
		_yazi(Dil.cevir("SEVİYE %d / 5") % sv, Vector2(p.x + 176, p.y + 82), DEGER, sayfa_kok).scale = Vector2.ONE * 0.8
		var sayi := _yazi("%d / %d" % [n, hedef], Vector2(p.x + 404, p.y + 82), SOLUK, sayfa_kok)
		sayi.hiza = Yazi.Hiza.SAG
		sayi.scale = Vector2.ONE * 0.8
		for g in [[1.0, Color("26324c")], [clampf(n / float(hedef), 0.0, 1.0), Color("ffc868")]]:
			var c := ColorRect.new()
			c.color = g[1]
			c.position = Vector2(p.x + 176, p.y + 96)
			c.size = Vector2(228.0 * g[0], 3)
			sayfa_kok.add_child(c)
	_urun_not = _yazi("", Vector2(p.x + 176, p.y + 102), DEGER, sayfa_kok)
	if Magaza.indirim(urun) > 0 and not Magaza.sahip(urun):
		var rozet := MenuKart.Rozet.new()
		rozet.yuzde = Magaza.indirim(urun)
		rozet.position = Vector2(p.x + 368, p.y + 100)
		sayfa_kok.add_child(rozet)
	sayfa_kok.add_child(KrediPlaka.new())


## Hak edilen koleksiyon ödülünü verir ve altta yazar.
func _odul_goster() -> void:
	for o in Magaza.odul_ver():
		_urun_uyari = "KOLEKSİYON ÖDÜLÜ: +%d KREDİ" % o[1] if o[1] is int else "KOLEKSİYON ÖDÜLÜ: %s" % Dil.cevir(Magaza.bilgi(o[1]).ad)
		Ses.play("gorev")


func _urun_aciklama(id: String) -> String:
	match id.left(2):
		"p_":
			return "Birlikte alınca ucuz. Sahip olduklarının parası istenmez."
		"y_":
			return Magaza.bilgi(id).aciklama
		"g_":
			return KARAKTER_ACIKLAMA.get(id.substr(2), "")
	return RAF_ACIKLAMA[id.left(1)]


## AL düğmesinin yazısı: fiyat, sahipse tak / çıkar / seç.
func _urun_durumu() -> Array:
	var takili := Magaza.takili(urun)
	if not Magaza.sahip(urun):
		var f := Magaza.fiyat(urun)
		return ["SATIN AL", "%d KREDİ" % f] if f > 0 else ["KİLİTLİ", Gorunum.kilit_yazisi(urun.substr(2)) if urun.begins_with("g_") else str(Magaza.bilgi(urun).yol) if Magaza.bilgi(urun).has("yol") else "KOLEKSİYON %d / %d" % [Magaza.koleksiyon(), Magaza.ODUL.filter(func(o: Array) -> bool: return o[1] is String and o[1] == urun)[0][0]]]
	if urun.begins_with("y_"):
		return ["SENİN" if urun == "y_yuva" else ("ÇIKAR" if takili else "TAK"), "TAKILI %d / %d" % [Ayar.yetenek_takili.size(), Magaza.sinir()]]
	return ["SEÇİLİ" if takili else "SEÇ", "SENİN"]


func _urun_al() -> void:
	var ne := Magaza.tak(urun) if Magaza.sahip(urun) else Magaza.al(urun)
	Ses.play("weapon" if ne == "alindi" else ("menu" if ne in ["takildi", "cikti"] else "hit"))
	if ne == "alindi":
		_odul_goster()
		flas.color.a = 0.3 * GeriBildirim.flas_olcek()
		var s := satir
		_sayfa_kur("urun")
		satir = s
	_urun_uyari = "" if ne != "alindi" else _urun_uyari
	_urun_uyari = {"yetmez": "Kredin yetmiyor. Bölüm bitirerek kazanırsın.", "dolu": "Yetenek yerin dolu. Önce birini çıkar."}.get(ne, _urun_uyari)
	_guncelle()


# --------------------------------------------- EN İYİLER, HAKKINDA ----

const PUAN_LISTE := [["1P", "TEK OYUNCU"], ["2P", "İKİ OYUNCU"], ["A1P", "ARCADE, TEK OYUNCU"], ["A2P", "ARCADE, İKİ OYUNCU"]]
const YAPRAK := 5                  # bir yapraktaki başarım


func _yaprak_sayisi() -> int:
	if sayfa == "hakkinda":
		return JENERIK.size()
	return [2, PUAN_LISTE.size(), ceili(Basarimlar.TANIM.size() / float(YAPRAK)), ceili(DusmanDosyasi.DOSYA.size() / float(YAPRAK))][sekme]


func _icerik_goster() -> void:
	for c in icerik.get_children():
		c.queue_free()
	var p := kutu.position
	var ust := p.y + (42.0 if sayfa == "enler" else 20.0)
	var n := _yaprak_sayisi()
	if n > 1:      # yaprak okları ve sırası
		_yazi("< %d / %d >" % [alt_sayfa + 1, n], Vector2(p.x + kutu.boyut.x - 14, ust), SOLUK, icerik).hiza = Yazi.Hiza.SAG
	if sayfa == "hakkinda":
		var sf: Array = JENERIK[alt_sayfa]
		for i in sf.size():
			var y := _yazi(sf[i], Vector2(ORTA, ust + 14 + i * 18), SARI if i == 0 else SOLUK, icerik)
			y.hiza = Yazi.Hiza.ORTA
			y.scale = Vector2.ONE * minf(1.0, 390.0 / maxf(1.0, Yazi.width_of(sf[i])))
		return
	match sekmeler[sekme][0]:
		"kariyer":
			if alt_sayfa == 0:
				_kariyer(p.x + 18.0, ust)
			else:
				_karne(p.x + 18.0, ust)
		"puan":
			_yazi(PUAN_LISTE[alt_sayfa][1], Vector2(p.x + 16, ust), SARI, icerik)
			var l: Array = Skor.liste(PUAN_LISTE[alt_sayfa][0])
			if l.is_empty():
				_yazi("Henüz kayıt yok. Bir oyun bitir!", Vector2(ORTA, ust + 60), SOLUK, icerik).hiza = Yazi.Hiza.ORTA
			for i in l.size():
				var k: Dictionary = l[i]
				var sat := SkorSatiri.new()
				sat.position = Vector2(0, ust + 18 + i * 12)
				icerik.add_child(sat)
				sat.kur(i + 1, str(k.get("ad", "?")), int(k.get("puan", 0)), int(k.get("bolum", 1)), SARI if i == 0 else (Color.WHITE if i < 3 else SOLUK),
						str(k.get("zorluk", "")), p.x + 30)
		"basarim":
			_yazi("BAŞARIMLAR %d / %d" % [Skor.acik_sayisi(), Basarimlar.TANIM.size()], Vector2(p.x + 16, ust), SARI, icerik)
			var hepsi: Array = Basarimlar.TANIM.keys()
			for i in YAPRAK:
				var no := alt_sayfa * YAPRAK + i
				if no >= hepsi.size():
					break
				var id: String = hepsi[no]
				var b: Dictionary = Basarimlar.TANIM[id]
				var acik := Skor.acik(id)
				var gizli: bool = Basarimlar.gizli_mi(id) and not acik
				var y := ust + 17 + i * 25
				var ik := IkonCiz.new()
				ik.ikon = str(b.simge) if acik else ""
				ik.scale = Vector2.ONE * 1.5
				ik.position = Vector2(p.x + 18, y + 1)
				icerik.add_child(ik)
				_yazi("???" if gizli else str(b.ad), Vector2(p.x + 42, y), SARI if acik else Color(0.78, 0.72, 0.9), icerik)
				var ac := _yazi("???" if gizli else str(b.aciklama), Vector2(p.x + 42, y + 12), DEGER if acik else Color(0.62, 0.58, 0.72), icerik)
				ac.scale = Vector2.ONE * 0.85
		"dosya":
			for i in mini(YAPRAK, DusmanDosyasi.DOSYA.size() - alt_sayfa * YAPRAK):
				var s: Array = DusmanDosyasi.DOSYA[alt_sayfa * YAPRAK + i]
				var b: Array = DusmanDosyasi.DUSMAN[s[1]]
				var av := DusmanDosyasi.sayi(s, "av:")
				var dus := DusmanDosyasi.sayi(s, "dus:")
				var y := ust + 13 + i * 25
				var r := DosyaResmi.new()
				r.oge = s[0]
				r.acik = av + dus > 0
				r.position = Vector2(p.x + 14, y)
				icerik.add_child(r)
				_yazi(b[0] if r.acik else "???", Vector2(p.x + 50, y), SARI if r.acik else Color(0.78, 0.72, 0.9), icerik)
				if r.acik:
					var say := _yazi("VURDUN %d   DÜŞÜRDÜ %d" % [av, dus] if av > 0 else "DÜŞÜRDÜ %d" % dus, Vector2(p.x + 396, y), DEGER, icerik)
					say.hiza = Yazi.Hiza.SAG
					say.scale = Vector2.ONE * 0.85
				var og := _yazi(b[1] if r.acik else "Karşılaşınca açılır.", Vector2(p.x + 50, y + 12), Color(0.8, 0.8, 0.9) if r.acik else Color(0.62, 0.58, 0.72), icerik)
				og.scale = Vector2.ONE * minf(0.85, 346.0 / maxf(1.0, Yazi.width_of(og.text)))


## KARİYER'in ikinci yaprağı: bütün oyunların toplamı.
func _karne(x: float, y: float) -> void:
	var t := func(k: String) -> int: return int(Skor.sayac.get(k, 0))
	var dk: int = t.call("t:sure") / 3600
	var satirlar := [["Oynama süresi", Dil.cevir("%d sa %d dk") % [dk / 60, dk % 60]], ["Yenilen patron", str(t.call("patron"))], ["Can kaybı", str(t.call("t:olum"))],
		["Alınan vuruş", str(t.call("t:vurulma"))], ["Atılan mermi", str(t.call("t:atis"))],
		["İsabet", ("%%%d" if Dil.turkce() else "%d%%") % roundi(100.0 * t.call("t:isabet") / maxf(1.0, t.call("t:atis")))], ["Seni en çok düşüren", DusmanDosyasi.bas_belasi()]]
	for i in satirlar.size():
		_yazi(satirlar[i][0], Vector2(x, y + 16 + i * 15), SOLUK, icerik)
		_yazi(satirlar[i][1] if satirlar[i][1] != "" else "-", Vector2(x + 372, y + 16 + i * 15), SARI, icerik).hiza = Yazi.Hiza.SAG


## Düşman simgesi; karşılaşılmamışsa siyah gölge.
class DosyaResmi extends Node2D:
	var oge := ""
	var acik := false

	func _draw() -> void:
		CizHD.levha(self, Rect2(0, 0, 32, 23), Color("2a3450"), Color("171d30"), 1.5, Color("4a5a80"), 0.6)
		if not acik:
			self_modulate = Color(0.25, 0.25, 0.35)
		DuzenSimge.ciz(self, oge, null, Rect2(2, 1.5, 28, 20))


## KARİYER: ilk açılışta da dolu görünen kişisel özet.
func _kariyer(x: float, y: float) -> void:
	var en_iyi := 0
	for m in PUAN_LISTE:
		var l: Array = Skor.liste(m[0])
		if not l.is_empty():
			en_iyi = maxi(en_iyi, int(l[0].puan))
	var satirlar := [["Açılan bölüm", "%d / %d" % [clampi(pickable + 1, 1, Hikaye.SON), Hikaye.SON]], ["En yüksek puan", "%d" % en_iyi],
		["Öldürülen düşman", "%d" % int(Skor.sayac.get("dusman", 0))], ["Meydan okuma madalyası", "%d / %d" % [Ayar.madalyalar.size(), Meydan.LISTE.size()]],
		["Başarım", "%d / %d" % [Skor.acik_sayisi(), Basarimlar.TANIM.size()]], ["Kredi", "%d" % Ayar.kredi]]
	for i in satirlar.size():
		_yazi(satirlar[i][0], Vector2(x, y + 2 + i * 15), SOLUK, icerik)
		_yazi(satirlar[i][1], Vector2(x + 210, y + 2 + i * 15), SARI, icerik).hiza = Yazi.Hiza.SAG
	# bölüm notları: bölüm başına bir kare, en iyi harf içinde
	for n in Hikaye.SON:
		var harf := str(Ayar.dereceler.get(n + 1, ""))
		var yer := Vector2(x + 232 + (n % 7) * 21, y - 2 + (n / 7) * 25)
		var k := NotKare.new()
		k.position = yer
		k.renk = {"S": Color("ffd34a"), "A": Color("8fe07a"), "B": Color("7ac0f0"), "C": Color("c9a27a")}.get(harf, Color("39445c"))
		k.dolu = harf != ""
		icerik.add_child(k)
		var h := _yazi(harf if harf != "" else str(n + 1), yer + Vector2(9, 5), Color("12182a") if harf != "" else Color("7d89a6"), icerik)
		h.hiza = Yazi.Hiza.ORTA
		h.cerceve = false


class NotKare extends Node2D:
	var renk := Color.WHITE
	var dolu := false

	func _draw() -> void:
		CizHD.levha(self, Rect2(0, 0, 18, 22), renk.lightened(0.15) if dolu else Color("222b40"), renk.darkened(0.2) if dolu else Color("161d2e"), 2.0, renk, 0.8)


## Başarım simgesi (kilitliyse kilit).
class IkonCiz extends Node2D:
	var ikon := ""

	func _draw() -> void:
		CizHD.levha(self, Rect2(-1, -1, 13, 13), Color("3a3154") if ikon != "" else Color("232034"), Color("241d3a") if ikon != "" else Color("171524"), 1.5, Color("6b5f92"), 0.5)
		if ikon != "":
			SilahIkon.ciz(self, ikon, Vector2(1, 1), Color(1.0, 0.82, 0.35), 1.0, false)
		else:
			HudHD.yay(self, Vector2(5.5, 5), 2.0, PI, TAU, Color(0.55, 0.52, 0.64), 1.0)
			CizHD.levha(self, Rect2(2.7, 5, 5.6, 4.2), Color(0.55, 0.52, 0.64), Color(0.4, 0.38, 0.5), 0.6, Color.TRANSPARENT, 0.0)




func _kahraman_gorunur() -> bool:
	return sayfa in ["ana", "giris"]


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

## 12.43: günün koşusu ve dünya sıralaması (game/siralama.gd)
var gun_kosu_secim := {}
func gun_kosu_ac(son := {}) -> void:
	if is_instance_valid(_atlas):
		return
	_atlas = preload("res://game/siralama.gd").new()
	_atlas.son = son
	_atlas.ayril.connect(func(g: Dictionary) -> void:
		_atlas_kapat(-1)
		if not g.is_empty():
			gun_kosu_secim = g
			secim.emit("gunkosu"))
	add_child(_atlas)

var _atlas
var _afis
var _ozel := ""                 # başlangıç canlandırması bitince yayılacak mod ("" = hikâye)

func _atlas_ac() -> void:
	if is_instance_valid(_atlas):
		return
	_atlas = preload("res://game/menu_operasyon.gd").new()
	_atlas.n = level_i+1
	_atlas.acik = mini(Hikaye.SON,pickable+1)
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
	_guncelle()

## TUŞLAR: dokunmatikte ekran düğmeleri, değilse klavye ve oyun kolu yan yana.
const TUS_BILGI := {"down": "Yat; suda dal; zıpla ile köprüden in.", "select": "Basılı tut: aşırı yükleme.", "turbo": "Basılı tut: silah kendi hızında ateş eder.",
	"dash": "Atılırken mermilerin içinden geçersin.", "": "Bütün tuşları ilk haline getirir."}
const DOKUNMALAR := [["Hareket, tırmanma", "Sol taraftaki kol"], ["Ateş", "ATEŞ, basılı tut"], ["Zıpla", "ZIPLA"], ["Atıl", "ATIL"], ["Silah değiştir", "SİLAH"],
	["Aşırı yükleme", "SİLAH basılı"], ["Duraklat", "Üstteki DURAKLAT"]]

func _kontrol_yazilari(x: float, y: float) -> void:
	for i in DOKUNMALAR.size():
		_yazi(DOKUNMALAR[i][0], Vector2(x, y + i * 16.0), Color.WHITE, sayfa_kok)
		_yazi(DOKUNMALAR[i][1], Vector2(x + 150, y + i * 16.0), SOLUK, sayfa_kok)
	_yazi("Aşağı: yat  •  suda aşağı: dal  •  aşağı + zıpla: köprüden in", Vector2(ORTA, kutu.position.y + kutu.boyut.y - 18), Color("bfe8c8"), sayfa_kok).hiza = Yazi.Hiza.ORTA


## 12.32: cihazda ölçülen hız, bellek ve beklenmedik kapanmaların özeti (TelefonOlcum).
func _teshis_yazilari(x: float, y: float) -> void:
	var o := TelefonOlcum.ornek.ozet() if TelefonOlcum.ornek else {"say": 0, "cokme": 0}
	var satirlar := []
	if TelefonOlcum.cokme_var:
		satirlar.append(["Oyun geçen sefer beklenmedik biçimde kapandı.", ""])
		TelefonOlcum.cokme_var = false
	if o.say == 0:
		satirlar.append(["Henüz ölçüm yok. Bir bölüm oyna.", ""])
	else:
		satirlar += [["Ölçülen oyun", "%d" % o.say], ["Ortalama hız", "%d FPS" % roundi(o.fps)],
				["En yavaş bölüm", "%d  •  %d FPS" % [o.yavas, roundi(o.yavas_fps)]], ["En çok bellek", "%d MB" % o.mb]]
	satirlar.append(["Beklenmedik kapanma", "%d" % o.cokme])
	for i in satirlar.size():
		_yazi(satirlar[i][0], Vector2(x, y + i * 15.0), SOLUK, sayfa_kok)
		_yazi(satirlar[i][1], Vector2(x + 200.0, y + i * 15.0), SARI, sayfa_kok)


## v5.32: ilk açılış ışık hassasiyeti uyarısının metni (her satır ayrı çevrilir).
const UYARI_SATIRLARI := [
	"Bazı kişiler, ışık flaşlarına ya da belirli görüntü desenlerine",
	"maruz kalınca nöbet geçirebilir; daha önce hiç nöbet",
	"geçirmemiş olanlar için de bu geçerlidir.",
	"Bu oyunda patlamalar, yanıp sönen ışıklar ve şimşek vardır.",
	"Baş dönmesi, görme bozukluğu, kas seğirmesi ya da bilinç",
	"kaybı hissedersen oyunu hemen bırak ve doktoruna danış.",
	"Işığa duyarlıysan EPİLEPSİ GÜVENLİ MOD'u şimdi açabilirsin;",
	"ayarlar sonra da AYARLAR > GÖRME bölümünde durur.",
]


func _uyari_yazilari(ust: float) -> void:
	for i in UYARI_SATIRLARI.size():
		_yazi(UYARI_SATIRLARI[i], Vector2(ORTA, ust + 14 + i * 17.0), SOLUK if i < 6 else Color("bfe8c8"), sayfa_kok).hiza = Yazi.Hiza.ORTA


# ----------------------------------------------------- değerler, açıklamalar --

func _kahraman(id: String) -> Dictionary:
	return Gorunum.LISTE[_kar_ptr[0 if id == "k1" else 1]]


func _meydan(id: String) -> Dictionary:
	return Meydan.sec(Meydan.LISTE.size() - 1 if id == "arti" else int(id.substr(2)))


func _deger(id: String) -> String:
	if AyarTablosu.T.has(id):
		return AyarTablosu.deger(id)
	match id.left(2):
		"g_", "r_", "b_", "z_", "d_", "v_", "s_", "y_", "p_":
			if Magaza.sahip(id):
				return ("TAKILI" if id.begins_with("y_") else "SEÇİLİ") if Magaza.takili(id) else ("ALINDI" if id.begins_with("y_") else "SENİN")
			return "%d KR" % Magaza.fiyat(id) if Magaza.fiyat(id) > 0 else "KİLİTLİ"
		"m_":
			var g := _meydan(id)
			if Meydan.kilit(g) > Ayar.acik_bolum:
				return "%d. BÖLÜM" % Meydan.kilit(g)
			var e: Dictionary = Ayar.madalyalar.get(g.id, {})
			return "%s  %s" % [Dil.cevir(Meydan.MADALYA_AD[str(e.m)]), Meydan.sure_yazi(int(e.sure))] if e else "YENİ"
		"t_":
			var e := id.substr(2)
			if e == "":
				return ""
			return "YENİ TUŞA BAS" if e == Tuslar.bekleyen else TusIpucu.satir(e)
		"i_":
			return DusmanDosyasi.idman_yazisi(DusmanDosyasi.idman(sekme == 0)[int(id.substr(2))])
		"h_":
			return "" if YanHat.acik(int(id.substr(2))) else "KİLİTLİ"
	match id:
		"devam":
			return "%d. BÖLÜM" % Surdur.al().n
		"oyna" when ids[0] == "devam":
			return ""
		"oyna", "bolum":
			return ("%d. BÖLÜM" if id == "oyna" else "< %d >") % (level_i + 1)
		"zorluk":
			return "< %s >" % Ayar.ad()
		"kisi":
			return "< %d >" % Ayar.oyuncu_sayisi
		"k1", "k2":
			var g := _kahraman(id)
			return "< %s >" % (str(g.ad) if Gorunum.acik_mi(str(g.id)) else "KİLİTLİ")
	return ""


const ACIKLAMA := {
	"gunkosu": "Herkesle aynı koşu, tek dünya listesi. Günde 5 hak.",
	"dene": "60 saniye ücretsiz dene, sonra buraya dönersin.", "al": "Krediyi bölüm bitirerek ve madalya kazanarak toplarsın.",
	"modlar": "Bölüm haritası, günlük görevler, meydan okuma ve ötekiler.", "lan": "Lobiye gir: açık odaları ve bekleyen oyuncuları gör.", "arkadas": "Arkadaş ekle, davet et, birlikte oyna.", "sezon": "Aylık ödül yolu ve özel gün görevleri.",
	"enler": "Kariyerin, en yüksek puanlar ve başarımlar.", "ayar": "Oyun, kontrol, görüntü, ses ve ışık.", "kontrol": "Tuşlar ve hareketler.",
	"kayit": "Bulut yedeği ve yeni telefona taşıma.", "tuslar": "Tuşlar ve hareketler.", "hakkinda": "Yapımcılar, lisanslar ve teşhis.", "cikis": "Oyundan çık.", "promo": "Hediye kodunu kullan.",
	"atlas": "Üç perdede görev seç, en iyi notunu gör.", "gunluk": "Günün üç görevi ve bu cihazdaki en iyi dereceler.",
	"arcade": "Hikâyesiz, 27 bölüm arka arkaya. Vurulmadan öldürdükçe çarpan büyür.", "konvoy": "Sekiz araç görevi. Tek kişi veya yerel sürücü ve nişancı.",
	"hatlar": "Bölümler arasında üç gizli geçit.", "idman": "Karşılaştığın patronla tek başına çalış. Kredi ve madalya yok.", "meydanlar": "Kısa görevler. Süreye göre altın, gümüş, bronz.",
	"iki": "İki kişi aynı ekranda. İkinci oyuncu kol ya da I J K L + U O P.", "baslat": "Seçimlerinle göreve çık.",
	"kisi": "2: aynı ekranda birlikte. 1P: oklar + Z X C   2P: I J K L + U O P (ya da kollar)",
	"testbotu": "Bot oyunu senin yerine baştan sona oynar ve bulduğu hataları raporlar.", "puan": "Mağazada puan ver ve yorum yaz.", "teshis": "Cihazında ölçülen hız ve bellek; sorun raporu.",
	"rapor_gonder": "E-posta açılır. Raporda adın ve kaydın yoktur.", "rapor_kopya": "Raporu panoya kopyalar.",
	"duzen": "Kendi bölümünü yap, oyna ve kodla paylaş.", "uyari_devam": "Oyuna geç.", "uyari_ayar": "Işık hassasiyeti ayarlarını aç."}


func _aciklama(id: String) -> String:
	if AyarTablosu.T.has(id):
		return AyarTablosu.aciklama(id)
	match id.left(2):
		"g_", "r_", "b_", "z_", "d_", "v_", "s_", "p_":
			return "%s\nKREDİ %d" % [_urun_aciklama(id), Ayar.kredi]
		"y_":
			return "%s\nKREDİ %d, TAKILI %d / %d" % [_urun_aciklama(id), Ayar.kredi, Ayar.yetenek_takili.size(), Magaza.sinir()]
		"m_":
			return str(_meydan(id).aciklama)
		"t_":
			return TUS_BILGI.get(id.substr(2), "Değiştirmek için seç, sonra yeni tuşa bas.") if Tuslar.bekleyen == "" else "ESC: vazgeç"
		"i_":
			return level_adlari[DusmanDosyasi.idman(sekme == 0)[int(id.substr(2))][0] - 1]
		"h_":
			return YanHat.bilgi(int(id.substr(2)))
	match id:
		"k1", "k2":
			var g := str(_kahraman(id).id)
			if not Gorunum.acik_mi(g):
				return "AÇILMA KOŞULU: %s" % Gorunum.kilit_yazisi(g)
			if Kahraman.LISTE.has(g):
				return "%s  %s + %s: %s" % [Dil.cevir(Kahraman.LISTE[g].bilgi), Dil.cevir("SİLAH") if Dil.dokunmatik else "SELECT", Dil.cevir("ATIL"), preload("res://oyun/oyuncu/uzmanlik.gd").tanim(g)]
			return "%s + %s  /  12 s\n%s" % [Dil.cevir("SİLAH") if Dil.dokunmatik else "SELECT", Dil.cevir("ATIL"), preload("res://oyun/oyuncu/uzmanlik.gd").tanim(g)]
		"magaza":
			return "Kazandığın krediyle kalıcı yetenek ve karakter al.\nKREDİ %d" % Ayar.kredi
		"premium":
			return "Tam sürüm, kredi paketleri ve tüm karakterler.\nÖdeme App Store ile." if OS.get_name() == "iOS" else "Tam sürüm, kredi paketleri ve tüm karakterler.\nÖdeme Google Play ile."
		"devam":
			return level_adlari[Surdur.al().n - 1] if Surdur.al().n <= level_adlari.size() else ""
		"oyna", "bolum":
			return level_adlari[level_i] if level_i < level_adlari.size() else ""
		"zorluk":
			return ZORLUK_ACIKLAMA[Ayar.zorluk]
		"baslat":
			return "Kilitli karakter seçili. Önce açık bir karakter seç." if _kilitli_secili() else ACIKLAMA[id]
		"tur", "savun":
			return Sefer.bilgi(id)
		"kosu":
			var en: Dictionary = Ayar.kosu_en
			return "Her odadan sonra bir güç seç. Ölünce baştan başla." if not en.has("oda") \
				else "Her odadan sonra bir güç seç.\nEN İYİ: ODA %d, PUAN %d" % [int(en.oda), int(en.get("puan", 0))]
		"arti":
			return str(_meydan(id).aciklama) if Ayar.acik_bolum >= 21 else "Önce hikâyeyi tamamla."
	return ACIKLAMA.get(id, "")


func _guncelle() -> void:
	for i in etiketler.size():
		etiketler[i].color = SARI if i == satir else CELIK_YAZI
		degerler[i].text = _deger(ids[i])
		degerler[i].color = SARI if i == satir else DEGER
	for c in cubuklar:
		var dolu: int = Ayar.ses_muzik if ids[c[0]] == "muzik" else Ayar.ses_efekt
		for k in 10:
			c[1][k].color = Color("ffc060") if k < dolu else Color(1, 1, 1, 0.14)
	if sayfa == "giris":
		return
	_yerlestir()
	for i in kartlar.size():
		kartlar[i].secili = i == satir
	if serit_sekme:
		serit_sekme.odak = satir < 0
		serit_sekme.queue_redraw()
	if serit:
		plaka_veri["secili"] = satir
		plaka_a.queue_redraw()
		plaka_b.queue_redraw()
		serit.visible = satir >= 0 and satir < ids.size()
		if serit.visible:
			serit.hedef_ayarla(satir_rect[satir])
	if is_instance_valid(_afis):
		_afis.yenile()
	if sayfa == "urun":
		var d := _urun_durumu()
		etiketler[1].text = d[0]
		_urun_not.text = d[1]
		_urun_not.scale = Vector2.ONE * minf(1.0, 228.0 / maxf(1.0, Yazi.width_of(d[1])))
	var acik := _aciklama(ids[satir]) if satir >= 0 and satir < ids.size() else ("Düşman, patron, bölüm ve madalya sayılır." if sayfa == "sezon" else "")
	if sayfa in ["urun", "magaza"] and _urun_uyari != "":
		acik = _urun_uyari
		_urun_uyari = ""
	bilgi.text = _tek_satir(acik)
	bilgi.scale = Vector2.ONE * minf(1.0, 322.0 / maxf(1.0, Yazi.width_of(bilgi.text)))
	bilgi.position.y = 227
	_onizleme_guncelle()


## Alttaki yardım yazısı tek satırdır: çok satırlı açıklama birleştirilir, çok uzarsa ilk satır kalır.
func _tek_satir(txt: String) -> String:
	var parcalar := Array(Dil.cevir(txt).split("\n")).map(func(s: String) -> String: return Dil.cevir(s))
	var hepsi := " ".join(parcalar)
	return hepsi if parcalar.size() == 1 or Yazi.width_of(hepsi) <= 420 else str(parcalar[0]).trim_suffix(",")


# ------------------------------------------------------------------ input --

func _physics_process(_delta: float) -> void:
	_hd_sahne_adim()
	_logo_sec()
	if t % 2 == 0:
		(_hd_fon.material as ShaderMaterial).set_shader_parameter("faz", 0.0 if Erisim.sakin() else 0.06 * sin(t * 0.012))
	_telsiz.visible = sayfa in ["ana", "giris"]
	if t % 4 == 0 and _telsiz.visible:
		_telsiz.an = 28 if Erisim.sakin() else t
		_telsiz.queue_redraw()
	t += 1
	kivilcim.adim()
	giris_alfa = 1.0 if sayfa == "giris" else maxf(0.0, giris_alfa - 1.0 / 40.0)
	# the shine runs over the logo every 4 seconds
	var sw := -1.0 if Erisim.sakin() else float(t % 240) / 60.0 - 0.6
	(logo.material as ShaderMaterial).set_shader_parameter("sweep", sw if t > 50 else -1.0)
	if serit:
		serit.adim()
	if basbar.visible:
		basbar.modulate.a = 1.0 if Erisim.sakin() else 0.82 + 0.18 * sin(t * TAU / 80.0)
	flas.color.a = maxf(0.0, flas.color.a - 0.05)
	# a panel slides up into place when it opens
	acilis += 1
	sayfa_kok.position.y = floorf(maxf(0.0, 12.0 - acilis * 2.0))
	sayfa_kok.modulate.a = clampf(acilis / 6.0, 0.0, 1.0)
	# logo drops in, then glows softly
	var k := 1.0 if Erisim.sakin() else clampf(t / 40.0, 0.0, 1.0)
	var e := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)
	logo.position.y = floorf(lerpf(-60.0, LOGO_Y, e))
	var parla := 0.95 + 0.05 * sin(t * 0.05)
	logo.modulate = Color(parla, parla, parla)
	if sayfa == "hazir" and not Erisim.sakin():
		for s in _kar_spr:
			s[0].material.set_shader_parameter("an", t / 60.0)
	if sayfa == "hakkinda":
		jenerik_t += 1
		if jenerik_t % 300 == 0:
			_yaprak(1)
	if cikis > 0:
		_cikis_adim()
		return
	karanlik.color.a = maxf(0.0, 1.0 - t / 20.0)
	var now: int = input_source.call() if input_source.is_valid() else 0
	var hit := now & ~held
	held = now
	hit |= dokunma_hit      # v5.52: dokunma / fare tıklaması
	dokunma_hit = 0
	if _tus_bekle:      # yeni tuş geldi (Tuslar.olay): basılı tuş menüyü oynatmasın diye bırakılması beklenir
		if Tuslar.bekleyen == "" and now == 0:
			_tus_bekle = false
			Ses.play("menu")
			_guncelle()
		return
	if is_instance_valid(_atlas):
		_atlas.tus(hit)
		return
	if t < 12:
		return
	if sayfa == "giris":
		if hit & (Girdi.START | Girdi.ZIPLA) and t > 20:
			Ses.play("menu")
			flas.color.a = 0.45 * GeriBildirim.flas_olcek()
			_cokmeden = TelefonOlcum.cokme_var
			_sayfa_kur("teshis" if _cokmeden else "ana")
		return
	var yon := Vector2i((1 if hit & Girdi.SAG else 0) - (1 if hit & Girdi.SOL else 0), (1 if hit & Girdi.ASAGI else 0) - (1 if hit & Girdi.YUKARI else 0))
	if yon.y != 0:
		_gez(Vector2i(0, yon.y))
	elif yon.x != 0:
		if satir < 0:
			_sekme_sec(sekme + yon.x)
		elif not ids.is_empty() and _deger(ids[satir]).begins_with("<") or (satir >= 0 and satir < ids.size() and ids[satir] in ["muzik", "efekt"]):
			_degistir(ids[satir], yon.x)
		elif izgara and ids.size() > 1:
			_gez(yon)
		elif icerik:
			_yaprak(yon.x)
			Ses.play("menu")
	if hit & (Girdi.START | Girdi.ZIPLA) and satir >= 0 and satir < ids.size():
		_sec(ids[satir])
	elif hit & (Girdi.SELECT | Girdi.ATES):
		_geri()


func _yaprak(yon: int) -> void:
	alt_sayfa = wrapi(alt_sayfa + yon, 0, _yaprak_sayisi())
	_icerik_goster()


## Seçimi `yon` tarafındaki düğmeye taşır. Sekmeli sayfada en üstten yukarı çıkınca sekme şeridi seçilir (satir -1).
func _gez(yon: Vector2i) -> void:
	var yeni := satir
	if ids.is_empty():
		yeni = -1
	elif satir < 0:
		yeni = 0 if yon.y > 0 else ids.size() - 1
	elif izgara:
		var m: Vector2 = satir_rect[satir].get_center()
		var en_iyi := INF
		for i in ids.size():
			var f: Vector2 = satir_rect[i].get_center() - m
			var ileri := f.dot(Vector2(yon))
			if i == satir or ileri < 4.0:
				continue
			var yan := absf(f.dot(Vector2(yon.y, yon.x)))
			var puan := ileri + yan * (0.35 if yon.y != 0 else 3.0)
			if puan < en_iyi:
				en_iyi = puan
				yeni = i
		if yeni == satir and yon.y < 0 and serit_sekme:
			yeni = -1
	else:
		yeni = satir + yon.y
		if yeni < 0:
			yeni = -1 if serit_sekme else ids.size() - 1
		elif yeni >= ids.size():
			yeni = -1 if serit_sekme else 0
	if yeni != satir:
		satir = yeni
		Ses.play("menu")
		_guncelle()


## v5.52: dokunma / fare. `p` oyun resmi koordinatı (426x240). Düğmeye dokun = çalıştır; ayar satırına dokun = seç, sağdaki
## < > bölgesine dokun = değiştir. Para harcanan satırlar ilk dokunuşta yalnız seçilir (açıklaması ve fiyatı okunsun).
var dokunma_hit := 0


func kaydirilabilir() -> bool:
	return not is_instance_valid(_atlas) and sayfa != "giris" and not izgara and ids.size() > gor and cikis == 0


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
	if cikis > 0 or t < 12:
		return true
	if _tus_bekle:
		Tuslar.bekleyen = ""
		return true
	if sayfa == "giris":
		if t > 20:
			dokunma_hit |= Girdi.START
		return true
	if sayfa == "ana" and Rect2(16, 92, 70, 105).has_point(p):
		_atlas_ac()
		return true
	if geri_plaka.visible and GeriPlaka.ALAN.grow(5).has_point(p):
		_geri()
		return true
	var q := p - sayfa_kok.position
	if serit_sekme:
		for i in serit_sekme.rects.size():
			if serit_sekme.rects[i].grow(3).has_point(q):
				if i != sekme:
					_sekme_sec(i)
				return true
	for i in ids.size():
		var rc: Rect2 = satir_rect[i]
		if rc.size.x <= 0.0 or not rc.has_point(q):
			continue
		var id: String = ids[i]
		var yeni := i != satir
		if yeni:
			satir = i
			Ses.play("menu")
			_guncelle()
		var degerli: bool = i < degerler.size() and (degerler[i].text.begins_with("<") or id in ["muzik", "efekt"])
		if degerli:
			var sol: float = rc.position.x + 236.0 if id in ["muzik", "efekt"] else degerler[i].position.x - Yazi.width_of(degerler[i].text) - 8.0
			if q.x >= sol:
				_degistir(id, -1 if q.x < (sol + rc.end.x) * 0.5 else 1)
				return true
			if id != "bolum":
				return true
		if yeni and id in ONAYLI:
			return true
		_sec(id)
		return true
	if icerik and kutu.boyut.x > 0.0:
		_yaprak(-1 if p.x < ORTA else 1)
		Ses.play("menu")
	return true


## Oku olan satırların değeri.
func _degistir(id: String, step: int) -> void:
	if AyarTablosu.T.has(id):
		AyarTablosu.degistir(id, step)
		if id == "dil":      # sayfadaki her yazı yeni dilde
			var s := satir
			_sayfa_kur(sayfa)
			satir = s
	else:
		match id:
			"k1", "k2":
				var no := 0 if id == "k1" else 1
				_kar_ptr[no] = wrapi(int(_kar_ptr[no]) + step, 0, Gorunum.LISTE.size())
				var kim := str(_kahraman(id).id)
				if Gorunum.acik_mi(kim):
					Ayar.gorunum[no] = kim
					Ayar.gorunum_kayit[no] = kim
					Ayar.ayar_degisti()
			"bolum":
				level_i = wrapi(level_i + step, 0, pickable + 1)
			"kisi":
				Ayar.oyuncu_sayisi = 3 - Ayar.oyuncu_sayisi
				Ayar.ayar_degisti()
				_sayfa_kur("hazir")
				satir = 2
			"zorluk":
				Ayar.zorluk = wrapi(Ayar.zorluk + step, 0, Ayar.ADLAR.size())
	Ses.play("menu")
	_guncelle()


func _basla(ne: String) -> void:
	_ozel = ne
	Ses.play("start")
	Ses.stop_song()
	flas.color.a = 0.85 * GeriBildirim.flas_olcek()
	cikis = 32 if Dil.dokunmatik else 50


func _sec(id: String) -> void:
	if AyarTablosu.T.has(id):
		_degistir(id, 1)
		return
	match id.left(2):
		"g_", "y_", "r_", "b_", "z_", "d_", "v_", "s_", "p_":
			Ses.play("menu")
			urun = id
			_sayfa_kur("urun")
			satir = 1
			_guncelle()
			return
		"m_":
			if Meydan.kilit(_meydan(id)) > Ayar.acik_bolum:
				Ses.play("hit")
				return
			meydan_i = int(id.substr(2))
			_basla("meydan")
			return
		"t_":
			if id == "t_":
				Tuslar.sifirla()
			Tuslar.bekleyen = id.substr(2)
			_tus_bekle = Tuslar.bekleyen != ""
			_guncelle()
			return
		"i_":
			idman_g = DusmanDosyasi.idman(sekme == 0)[int(id.substr(2))]
			_basla("idman")
			return
		"h_":
			hat_i = int(id.substr(2))
			if YanHat.acik(hat_i):
				_basla("hat")
			else:
				Ses.play("hit")
			return
	Ses.play("menu")
	match id:
		"modlar", "enler", "magaza", "sezon", "ayar", "kontrol", "hakkinda", "teshis", "meydanlar", "hatlar", "idman":
			_sayfa_kur(id)
		"tuslar":
			_sayfa_kur("kontrol")
		"devam":
			_basla("devam")
		"oyna", "iki":
			if id == "iki":
				Ayar.oyuncu_sayisi = 2
			_sayfa_kur("hazir")
			satir = ids.size() - 1
			_guncelle()
		"atlas", "bolum":
			_atlas_ac()
		"gunluk":
			gunluk_ac()
		"gunkosu":
			gun_kosu_ac()
		"lan", "arkadas", "kayit", "promo", "konvoy", "premium", "testbotu", "cikis", "duzen":
			secim.emit(id)
		"dene":
			_basla("dene")
		"al":
			_urun_al()
		"baslat":
			if _kilitli_secili():      # kilitli kahramanla başlanmaz
				Ses.play("hit")
			else:
				_basla("")
		"arcade", "savun", "kosu":
			_basla(id)
		"tur", "arti":
			if Ayar.acik_bolum < 21:
				Ses.play("hit")
				return
			meydan_i = Meydan.LISTE.size() - 1
			_basla("meydan" if id == "arti" else id)
		"uyari_devam":
			_sayfa_kur("giris")
		"uyari_ayar":
			_sekme_son["ayar"] = 4
			_isiktan = true
			_sayfa_kur("ayar")
		"puan":
			OS.shell_open(Satin.PUAN_ADRES.get(OS.get_name(), Satin.PUAN_ADRES.Android))
		"rapor_gonder", "rapor_kopya":
			if TelefonOlcum.ornek == null:
				return
			if id == "rapor_gonder":
				TelefonOlcum.ornek.gonder()
			else:
				DisplayServer.clipboard_set(TelefonOlcum.ornek.rapor())
				bilgi.text = "Rapor kopyalandı."
		_:
			_degistir(id, 1)


func _kilitli_secili() -> bool:
	return range(Ayar.oyuncu_sayisi).any(func(k: int) -> bool: return not Gorunum.acik_mi(str(Gorunum.LISTE[_kar_ptr[k]].id)))


func _geri() -> void:
	if Tuslar.bekleyen != "":
		Tuslar.bekleyen = ""
		return
	if is_instance_valid(_atlas):
		_atlas_kapat(-1)
		return
	Ses.play("menu")
	if molada and sayfa == "ayar":
		secim.emit("mola")
		return
	if sayfa == "ana":      # imleç ÇIKIŞ'a atlar, oyundan çıkmaz
		satir = ids.size() - 1
		_guncelle()
		return
	var g: Array = GERI_SAYFA.get(sayfa, ["ana", "oyna"])
	if _isiktan:
		g = ["giris", ""]
	elif sayfa == "teshis" and _cokmeden:
		g = ["ana", "oyna"]
	_isiktan = false
	_cokmeden = false
	_sayfa_kur(g[0])
	satir = maxi(0, ids.find(urun if g[0] == "magaza" and g[1] == "" else g[1]))
	_guncelle()


## Esc: bir önceki sayfa; giriş ekranında ana menüyü açar.
func esc() -> bool:
	if cikis == 0:
		if sayfa == "giris":
			_sayfa_kur("ana")
		else:
			_geri()
	return true


func _cikis_adim() -> void:
	cikis -= 1
	if satir >= 0 and satir < etiketler.size():
		etiketler[satir].visible = Erisim.bit(cikis, 2) == 0
	karanlik.color.a = clampf((30 - cikis) / 30.0, 0.0, 1.0)
	if cikis == 0:
		secim.emit(_ozel if _ozel != "" else "basla")
