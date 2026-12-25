## 12.25: patronların özel saldırılarında uçan, seken, yuvarlanan, bekleyen ya da yerinden vuran nesne.
## VeriPatronu.hamle(yer, {özellik: değer}) doğurur. Hız ve süreler patronlardaki gibi kare tabanlıdır.
## Resimler araclar/grafik/hd_oto/hamle.py atlasındadır; sırası aşağıdaki listeyle aynıdır.
class_name Hamle
extends Dusman

enum { HUCRE, MUHUR, KOMUR, KAYA, KRISTAL, MAYIN, SPOR, BOMBA, DAMLA, PLAZMA, KOR, YAPRAK, IZ, DIL, NISAN, IGNE, BUZ,
	YUMRUK, KISKAC, TOHUM, DIKEN, KOK, TUMSEK, DIREK, KARTOPU, MERMI_BUZ, KESE, BALON, TORPIDO, SALYA, KIRMIZI, MACENTA, ALTIN,
	BEYIN, BAL, BUZ_PARCA, KABUK, MUREKKEP, MOR, ARI, KIZIL_YAPRAK, SARI, GOZ, CAMUR }
const ISIN := preload("res://oyun/dusman/patron/isin.gdshader")
const SONME := 8
static var isikli := CanvasItemMaterial.new()      # HD: bölümün karanlığı mermiyi boğmasın

var v := Vector2.ZERO        # px/kare
var g := 0.0                 # yerçekimi (px/kare²)
var sek := -1.0              # zemine değince: <0 patlar, 0 yerde kalır, >0 bu hızla yeniden sıçrar
var gecer := false           # zemini görmez
var r := 5.0
var kutu := Rect2()          # vuruş kutusu (boşsa r'den)
var uyari := 0               # bu kadar kare zararsız haber verir
var omur := 300
var dayanik := 0             # >0: oyuncu vurup yok edebilir
var resim := -1
var boy := 16.0
var don := 0.0               # dönme (rad/kare)
var yonlu := false           # resim hız yönüne bakar
var ton := Color.WHITE       # resmin rengi
var ters := false            # resim sola bakar (aynalı)
var ofset := Vector2.ZERO    # resmin düğüme göre yeri
var adim := Callable()       # her karede adim.call(bu)
var ciz := Callable()        # özel çizim: ciz.call(bu)
var bitis := Callable()      # zemine çarpınca, vurulunca ya da ömrü dolunca
var itme := Callable()       # oyuncuları iten / çeken alan: itme.call(x) -> px/sn
var is_adi := ""             # doluysa patron bu saldırıyı bırakınca söner
var sahip
var yas := 0
var dokunus := 0             # zemine kaç kez değdi
var aci := 0.0
var _son := 0
var _isin: ColorRect


func kur() -> void:
	var k := kutu if kutu.has_area() else Rect2(-r, -r, r * 2.0, r * 2.0)
	kutular(0, k.grow(3.0), k)
	hedef_kutu.monitorable = dayanik > 0
	acik(uyari <= 0)
	govde_kutu.set_meta("sebep", "%s:%s" % [sahip.tur, sahip.act] if sahip else tur)
	govde_kutu.set_meta("oz", Oz.bul(sahip.tur, dunya.tema)[2] if sahip else Oz.YOK)
	ekrandan_cikinca_git = false
	z_index = 3
	gorunum(self)


static func gorunum(ci: CanvasItem) -> void:
	isikli.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	ci.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ci.material = isikli


func _kabuk_yenile() -> void:      # düşman kabuğu gölgelendiricisi saldırı çizimine karışmasın
	pass


func acik(e: bool) -> void:
	govde_kutu.set_deferred("monitorable", e and _son == 0)


func kutu_ver(k: Rect2) -> void:
	kutu = k
	Kutular.boyutla(govde_kutu, k)


func vur(miktar: int, _kaynak = null) -> bool:
	if dayanik <= 0 or _son > 0:
		return false
	dayanik -= miktar
	_parla = Isabet.PARLA_KARE
	dunya.ses(Isabet.ses_hasar(self))
	if dayanik <= 0:
		bit()
	return true


## Nesne işini bitirdi: `bitis` çağrılır, çizim SONME karede erir.
func bit() -> void:
	if _son > 0:
		return
	_son = 1
	acik(false)
	hedef_kutu.set_deferred("monitorable", false)
	if bitis.is_valid():
		bitis.call(self)


func _exit_tree() -> void:
	if itme.is_valid() and dunya.patron_itme == itme:
		dunya.patron_itme = Callable()


## Çizim gövde pozundan sonra yenilensin; fizik adımında istenen çizim bir önceki poza bağlanırdı.
func _process(_delta: float) -> void:
	queue_redraw()


func davran(_delta: float) -> void:
	yas += 1
	if itme.is_valid():
		dunya.patron_itme = itme if _son == 0 else Callable()
	if _son > 0:
		_son += 1
		if _isin:
			_isin.modulate.a = 1.0 - float(_son) / SONME
		if _son > SONME:
			queue_free()
		return
	if yas == uyari:
		acik(true)
	if yas > omur or (is_adi != "" and (not is_instance_valid(sahip) or sahip.evre != 1 or sahip.act != is_adi)):
		bit()
		return
	v.y += g
	position += v
	aci = v.angle() if yonlu else aci + don
	if adim.is_valid():
		adim.call(self)
	if not gecer and v.y > 0.0 and dunya.fizik.kod_px(global_position + Vector2(0, r)) != 0:
		dokunus += 1
		if sek < 0.0:
			bit()
			return
		while dunya.fizik.kod_px(global_position + Vector2(0, r - 1.0)) != 0:
			position.y -= 1.0
		v.y = -sek
		if sek == 0.0:
			g = 0.0
	var s: Vector2 = global_position - dunya.cam
	if is_adi == "" and (s.x < -40.0 or s.x > Dunya.VIEW.x + 60.0 or s.y > Dunya.VIEW.y + 30.0):
		queue_free()


## Nesneyi a'dan b'ye uzanan bir ışına çevirir / taşır. `kal`: vuran kalınlık.
func isin(a: Vector2, b: Vector2, kal: float, renk_: Color) -> void:
	global_position = a
	rotation = (b - a).angle()
	var uz := a.distance_to(b)
	kutu_ver(Rect2(0, -kal / 2.0, uz, kal))
	if _isin == null:
		_isin = ColorRect.new()
		_isin.material = ShaderMaterial.new()
		_isin.material.shader = ISIN
		add_child(_isin)
	var h := kal * (3.0)      # HD: ışığın halesi
	_isin.color = renk_
	_isin.size = Vector2(uz, h)
	_isin.position = Vector2(0, -h / 2.0)


func _draw() -> void:
	var a := 1.0 - float(_son) / SONME
	if ciz.is_valid():
		draw_set_transform(Vector2.ZERO)
		ciz.call(self)
	elif resim >= 0:
		goster(self, resim, ofset, boy * (1.0 + 0.05 * _son), aci + (PI if ters else 0.0), Color(ton, a), -1.0 if ters else 1.0)


## Atlasın bir hücresini `ci` üstüne çizer.
static func goster(ci: CanvasItem, no: int, p: Vector2, olcu: float, don_ := 0.0, c := Color.WHITE, yassi := 1.0) -> void:
	var b := 240.0
	ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, yassi), 0.0, p) * Transform2D(don_, Vector2.ZERO))
	ci.draw_texture_rect_region(preload("res://assets/hd/hamle.png"),
		Rect2(-olcu / 2.0, -olcu / 2.0, olcu, olcu), Rect2(no % 5 * b, floorf(no / 5.0) * b, b, b), c, false, true)
	ci.draw_set_transform(Vector2.ZERO)


## Büyük çizim (assets/hd/saldiri, 8 piksel = 1 birim). `ta`: resmin p noktasına oturan yeri (0..1).
static func buyuk(ci: CanvasItem, r_: Texture2D, p: Vector2, ta: Vector2, olcek := Vector2.ONE, c := Color.WHITE, don_ := 0.0) -> void:
	ci.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ci.draw_set_transform(p, don_, olcek / 8.0)
	ci.draw_texture(r_, -r_.get_size() * ta, c)
	ci.draw_set_transform(Vector2.ZERO)


## Yere konan düz işareti HD görünümde tehlike alanına çevirir.
static func isaret(m: ColorRect) -> void:
	gorunum(m)
	m.color = Color.TRANSPARENT
	m.draw.connect(func(): iz(m, Vector2(m.size.x / 2.0, 2), m.size.x + 2.0, 0.59, Color(1.0, 0.42, 0.22)))


## Zemindeki uyarı izi: `k` 0'dan 1'e dolarken belirginleşir.
static func iz(ci: CanvasItem, p: Vector2, genis: float, k: float, c: Color, guvenli := false) -> void:
	c.a = lerpf(0.35, 0.95, k) * (1.0 if k < 0.6 or Erisim.bit(int(k * 40.0), 1) == 0 else 0.55)
	# Zemine serili alan: dolan taban, kenar şeridi, yandan yükselen ışık ve uyarı üçgeni.
	var a := genis * 0.5
	var b := a + 4.0
	var o := lerpf(-1.0, 9.0, k)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-a, -1), p + Vector2(a, -1), p + Vector2(b, 9), p + Vector2(-b, 9)]), Color(c, c.a * 0.16))
	if k > 0.02:
		var e := lerpf(a, b, k)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-a, -1), p + Vector2(a, -1), p + Vector2(e, o), p + Vector2(-e, o)]), Color(c, c.a * 0.3))
	for s in [-1.0, 1.0]:
		var ust := Color(c, 0.0)
		var alt := Color(c, c.a * 0.4)
		ci.draw_polygon(PackedVector2Array([p + Vector2(s * a, -1), p + Vector2(s * b, 9), p + Vector2(s * b, -17), p + Vector2(s * a, -22)]), PackedColorArray([alt, alt, ust, ust]))
	ci.draw_polyline(PackedVector2Array([p + Vector2(-a, -1), p + Vector2(a, -1), p + Vector2(b, 9), p + Vector2(-b, 9), p + Vector2(-a, -1)]), c, 1.3, true)
	if not guvenli and genis >= 20.0:
		var m := p + Vector2(0, 4.2)
		ci.draw_polyline(PackedVector2Array([m + Vector2(0, -3.8), m + Vector2(5, 3.4), m + Vector2(-5, 3.4), m + Vector2(0, -3.8)]), Color(1, 0.95, 0.85, c.a), 1.0, true)
		ci.draw_line(m + Vector2(0, -1.4), m + Vector2(0, 1.2), Color(1, 0.95, 0.85, c.a), 1.0, true)
		ci.draw_circle(m + Vector2(0, 2.4), 0.55, Color(1, 0.95, 0.85, c.a), true, -1.0, true)
