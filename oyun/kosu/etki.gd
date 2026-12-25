## RASTGELE KOŞU: bir düşmanın üstündeki yanma, soğuma ve donma. Dusman._physics_process `tutar()` true iken davranışı
## o karede atlar. Patronlara takılmaz (KosuGuc onlara dalga hasarı verir).
class_name KosuEtki
extends Node2D

const TIK := 30                # yanma hasarı arası (kare)
const YANMA := 119             # dört vuruş

var e: Dusman
var guc: KosuGuc
var no := 1
var ates := 0
var ates_kat := 1
var soguk := 0
var soguk_sure := 0
var don := 0
var _boy := Vector2(24, 34)
var _orta := Vector2.ZERO


static func al(hedef: Dusman, g: KosuGuc, oyuncu_no: int) -> KosuEtki:
	var k: KosuEtki = hedef.kosu_etki
	if k == null:
		k = KosuEtki.new()
		k.e = hedef
		k.guc = g
		hedef.kosu_etki = k
		hedef.add_child.call_deferred(k)
	k.no = oyuncu_no
	return k


func _ready() -> void:
	z_index = 2
	Hamle.gorunum(self)
	var cs := e.hedef_kutu.get_child(0) as CollisionShape2D if e.hedef_kutu else null
	if cs and cs.shape is RectangleShape2D:
		_boy = cs.shape.size
		_orta = cs.position


func tutar() -> bool:
	return don > 0 or soguk > 0 and e.dunya.frame % 2 == 0


func yak(kat: int) -> void:
	ates = maxi(ates, YANMA)
	ates_kat = maxi(ates_kat, kat)


## Bir isabet daha soğuttu; `esik` isabette donar.
func usut(esik: int, sure: int) -> void:
	if don > 0:
		return
	soguk += 1
	soguk_sure = 130
	e.renk = Color(0.72, 0.9, 1.25)
	if soguk >= esik:
		dondur(sure)


func dondur(sure: int) -> void:
	if don == 0:
		e.dunya.ses("hit")
		Parcacik.kivilcim(e.global_position + _orta, Vector2.UP, 6, Color("bfeaff"))
	don = maxi(don, sure)
	soguk = 0
	e.renk = Color(0.6, 0.85, 1.35)
	if e.govde_kutu:
		e.govde_kutu.set_deferred("monitorable", false)       # buzun içindeki düşman değince vurmaz


func _physics_process(_delta: float) -> void:
	if e.olu:
		hide()
		return
	if don > 0:
		don -= 1
		if don == 0:
			e.renk = Color.WHITE
			if e.govde_kutu:
				e.govde_kutu.set_deferred("monitorable", true)
	elif soguk > 0:
		soguk_sure -= 1
		if soguk_sure <= 0:
			soguk = 0
			e.renk = Color.WHITE
	if ates > 0:
		if ates % TIK == 0:
			guc.yanik_vur(self)
		ates -= 1
		if ates % 7 == 0:
			Parcacik.kor(e.global_position + _orta, 1, Color("ff9a3c"))
	queue_redraw()


func _draw() -> void:
	var g := _boy * 0.5
	if ates > 0:
		var t: float = 0.0 if Erisim.sakin() else e.dunya.frame * 0.22
		alev(self, _orta + Vector2(0, g.y * 0.7), g.x * 0.9, t, minf(1.0, ates / 20.0))
	if don > 0:
		var a := minf(1.0, don / 12.0)
		var p := _orta + Vector2(0, g.y)
		for i in 5:
			var x := (i - 2) * g.x * 0.42
			var h: float = _boy.y * [0.55, 0.85, 1.05, 0.8, 0.5][i]
			var w: float = g.x * 0.34
			CizHD.cokgen(self, PackedVector2Array([p + Vector2(x - w, 0), p + Vector2(x - w * 0.9, -h * 0.72), p + Vector2(x + (i - 2) * 1.5, -h),
				p + Vector2(x + w * 0.9, -h * 0.66), p + Vector2(x + w, 0)]), Color(0.88, 0.98, 1.0, 0.5 * a), Color(0.35, 0.7, 1.0, 0.34 * a), Color(0.8, 0.96, 1.0, 0.75 * a), 0.5)


## Yere ya da düşmana tutunmuş alev: üç dil ve altında ışık.
static func alev(ci: CanvasItem, p: Vector2, yari: float, t: float, a := 1.0) -> void:
	CizHD.bulut(ci, p + Vector2(0, -4), yari * 1.7, Color(1.0, 0.42, 0.1, 0.34 * a))
	for i in 3:
		var x := (i - 1) * yari * 0.62
		var h: float = yari * [1.15, 1.7, 1.25][i] * (1.0 + 0.16 * sin(t * 1.7 + i * 2.1))
		var s := sin(t + i * 1.7) * yari * 0.2
		for k in 2:
			var w: float = yari * [0.42, 0.22][k]
			var y: float = h * [1.0, 0.62][k]
			var c: Color = [Color(1.0, 0.36, 0.08, 0.8 * a), Color(1.0, 0.86, 0.38, 0.95 * a)][k]
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(x - w, 0), p + Vector2(x - w * 0.8, -y * 0.45), p + Vector2(x + s, -y),
				p + Vector2(x + w * 0.85, -y * 0.4), p + Vector2(x + w, 0)]), c)
