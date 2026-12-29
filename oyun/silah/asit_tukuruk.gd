## v5.56: kurbağanın asit tükürüğü: gerçek düşman mermisi (DusmanMermisi: oyuncunun hasar kutusu aynı
## yoldan okur, atılma ile sekebilir, ekran sınırı / zemin sönmesi aynı). Kodla çizilen yeşil damla
## (koyu dış hat, açık parlak nokta, arkasında iki küçük damla); yüklenirken ağızda büyür (uyarı),
## bu sırada zarar vermez. Zemine değince fx_asit sıçraması. Erisim.sakin(): nabız yok, sabit boy.
class_name AsitTukuruk
extends DusmanMermisi

const KOYU := Color(0.07, 0.24, 0.06)
const ORTA := Color(0.35, 0.82, 0.14)
const ACIK := Color(0.78, 1.0, 0.45)

var yukleme := 0.0               # 0..1: ağızda şişme (uyarı); 1 = atılmaya hazır
var yukleniyor := false
var sahip = null               # yükleme sürerken sahibi ölürse damla söner


func kur(d, v: Vector2, k: String) -> void:
	super.kur(d, v, k)
	set_meta("oz", Oz.ZEHIR)
	_sprite.visible = false
	_parlak.visible = false
	for c in get_children():
		if c is CollisionShape2D:
			(c.shape as CircleShape2D).radius = 3.6
	body_entered.connect(_sicra)
	z_index = 3


## Ağızda yükleme: hasar yok, yerinde kalır; `birak()` ile atılır.
func yukle_basla() -> void:
	yukleniyor = true
	yukleme = 0.0
	collision_layer = 0
	hiz = Vector2.ZERO


func birak(v: Vector2) -> void:
	yukleniyor = false
	collision_layer = Katman.bit(Katman.DUSMAN_VURUS)
	hiz = v
	_t = 5


func _sicra(_b) -> void:
	if yukleniyor or not is_instance_valid(dunya):
		return
	EfektKare.oynat(dunya.efektler, global_position, "fx_asit", 8, 3, 0, false, Color(1, 1, 1, 0.95), 0.9, false, Parcacik.rng.randi() & 1 == 0)


func _physics_process(delta: float) -> void:
	_t += 1
	if yukleniyor:
		if not is_instance_valid(sahip) or sahip.olu:
			queue_free()
			return
		yukleme = minf(1.0, yukleme + 1.0 / 40.0)
	else:
		position += hiz * delta
		if not dunya.ekranda(global_position, 16.0):
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var nabiz := 0.0 if Erisim.sakin() else sin(_t * 0.35) * 0.5
	var r := 5.0 + nabiz
	if yukleniyor:
		r = 1.5 + 4.5 * yukleme
		if yukleme < 1.0 and not Erisim.sakin():
			r += sin(_t * 0.5) * 0.4
		# uyarı halkası: yükleme ilerledikçe daha belirgin
		draw_arc(Vector2.ZERO, r + 2.5, 0.0, TAU, 32 if HDIsik.hd() else 14, Color(ORTA.r, ORTA.g, ORTA.b, 0.25 + 0.5 * yukleme), 1.0)
		if HDIsik.hd():
			_damla(Vector2.ZERO, r)
			return
	else:
		var d := -hiz.normalized() if hiz.length() > 1.0 else Vector2.ZERO
		if HDIsik.hd():
			_damla(d * 13.0 + Vector2(0, 1), 1.1)
			_damla(d * 7.5, 1.8)
			_damla(Vector2.ZERO, r, d)
			return
		draw_circle((d * 7.0).round(), 1.6, Color(KOYU.r, KOYU.g, KOYU.b, 0.9))
		draw_circle((d * 7.0).round(), 1.0, ORTA)
		draw_circle((d * 12.0 + Vector2(0, 1)).round(), 1.2, Color(KOYU.r, KOYU.g, KOYU.b, 0.8))
		draw_circle((d * 12.0 + Vector2(0, 1)).round(), 0.6, ORTA)
	draw_circle(Vector2.ZERO, r + 1.2, KOYU)
	draw_circle(Vector2.ZERO, r, ORTA)
	draw_circle(Vector2(-r * 0.3, -r * 0.35), maxf(0.8, r * 0.38), ACIK)


## Parlak asit damlası; `kuyruk` yönünde sivrilir.
func _damla(o: Vector2, r: float, kuyruk := Vector2.ZERO) -> void:
	CizHD.bulut(self, o, r * 2.4, Color(ORTA, 0.38))
	var p := PackedVector2Array()
	for i in 32:
		var v := Vector2.from_angle(i * TAU / 32.0)
		p.append(o + v * r * (1.0 + 0.9 * pow(maxf(0.0, v.dot(kuyruk)), 4.0)))
	CizHD.cokgen(self, p, ACIK.lerp(ORTA, 0.45), Color(0.13, 0.48, 0.08), KOYU, minf(0.9, r * 0.3))
	CizHD.bulut(self, o + Vector2(r * 0.15, r * 0.35), r * 0.75, Color(ACIK, 0.55))
	draw_circle(o + Vector2(-r, -r) * 0.36, r * 0.24, Color(0.97, 1.0, 0.86, 0.95), true, -1.0, true)
	draw_circle(o + Vector2(r * 0.38, -r * 0.1), r * 0.1, Color(0.97, 1.0, 0.86, 0.8), true, -1.0, true)
