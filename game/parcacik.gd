## v3.0 HD particles (only with GRAFİK: HD-2D): sparks, embers and smoke
## drawn at screen resolution - a spark is a thin streak a quarter of a game
## pixel wide at 4K, not a fat block. One node per level, in the playfield.
##   kivilcim(p, yon, n, renk): a burst of sparks (metal hit "tink",
##       ricochets, the train's wheels),
##   kor(p, n): glowing embers that rise from explosions and fire,
##   duman(p, n): soft smoke puffs.
class_name Parcacik
extends Node2D

static var aktif: Parcacik
static var rng := RandomNumberGenerator.new()      # oyunun rastgele sırasını bozmaz (eşli oyun)
const EN_FAZLA := 600

# each particle: [pos, vel, life, max life, colour, kind, size]
var _p := []


static func kivilcim(p: Vector2, yon: Vector2, n := 6, renk := Color(1.0, 0.9, 0.55)) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	for i in n:
		var a := yon.angle() + rng.randf_range(-1.1, 1.1) if yon != Vector2.ZERO else rng.randf() * TAU
		var v := Vector2.from_angle(a) * rng.randf_range(1.2, 3.4)
		aktif._ekle(p, v, rng.randi_range(8, 18), renk, 0, rng.randf_range(0.35, 0.7))


## v5.32: bir mermi isabeti. `yon`: mermi yönünün TERSİ (saçılma yönü), `yuzey`:
## Isabet.METAL / ORGANIK / KALKAN, `n`: parça sayısı (Isabet.parca_sayisi),
## `olcek`: hız/boy çarpanı (makineli 1, roket 2.5). Kare bütçesi (Isabet.butce)
## ve toplam tavan aşırı yüklenmede parça sayısını kısar.
##   metal    sarı-beyaz kıvılcım (parlak, toplamalı)
##   organik  koyu yeşil-gri toz/sıçrama (kan değil; normal karışım), birkaç sönük kıvılcım
##   kalkan   mavi-beyaz kıvılcım, dar koni (sekme)
static func vurus(p: Vector2, yon: Vector2, yuzey: int, n := 8, olcek := 1.0) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	if aktif._p.size() > EN_FAZLA - 120:
		n = n >> 1    # tavana yaklaşıldı: yarısı
	n = Isabet.butce(n)
	if n <= 0:
		return
	var a0 := yon.angle() if yon != Vector2.ZERO else -PI / 2.0
	var hv := sqrt(olcek)    # hız ölçeği: roket 2.5x parça ama 1.6x hız
	match yuzey:
		Isabet.ORGANIK:
			var koyu: Array = [Color(0.2, 0.3, 0.17), Color(0.3, 0.38, 0.22), Color(0.36, 0.36, 0.32)]
			for i in n:
				var v := Vector2.from_angle(a0 + rng.randf_range(-1.0, 1.0)) * rng.randf_range(0.7, 2.3) * hv
				aktif._ekle(p, v, rng.randi_range(10, 20), koyu[i % 3], 3, rng.randf_range(1.1, 2.0) * hv)
			# birkaç sönük, kısa kıvılcım: darbe hissi (kan/et yok)
			for i in maxi(2, n >> 2):
				var v2 := Vector2.from_angle(a0 + rng.randf_range(-0.7, 0.7)) * rng.randf_range(1.5, 3.0) * hv
				aktif._ekle(p, v2, rng.randi_range(5, 9), Color(0.7, 0.75, 0.5), 0, rng.randf_range(0.5, 0.8))
		Isabet.KALKAN:
			var mavi: Array = [Color(0.75, 0.92, 1.0), Color(1.0, 1.0, 1.0), Color(0.5, 0.78, 1.0)]
			for i in n:
				var v := Vector2.from_angle(a0 + rng.randf_range(-0.65, 0.65)) * rng.randf_range(1.8, 4.2) * hv
				aktif._ekle(p, v, rng.randi_range(6, 13), mavi[i % 3], 0, rng.randf_range(0.6, 1.0))
		_:
			var sari: Array = [Color(1.0, 0.95, 0.75), Color(1.0, 0.8, 0.35), Color(1.0, 0.9, 0.6)]
			for i in n:
				var v := Vector2.from_angle(a0 + rng.randf_range(-1.0, 1.0)) * rng.randf_range(1.2, 3.4) * hv
				aktif._ekle(p, v, rng.randi_range(7, 15), sari[i % 3], 0, rng.randf_range(0.5, 0.9))


## v5.35: ölüm parçaları (TEMİZ: yalnız metal; kan / et yok). `yon`: saçılma yönü
## (mermi yönü), `n`: parça sayısı, `palet`: PALET_CELIK / PALET_ASKER / PALET_SICAK,
## `olcek`: hız çarpanı (güçlü silah daha uzağa saçar). Üçte biri vida (dönen çubuk),
## kalanı kare metal parça; normal karışımla çizilir (DumanKat). Kare bütçesi
## (Isabet.butce) ve toplam tavan sayıyı kısar; en az 2 parça kalır.
const PALET_CELIK := 0
const PALET_ASKER := 1
const PALET_SICAK := 2
const PALETLER := [
	[Color(0.72, 0.76, 0.82), Color(0.5, 0.55, 0.64), Color(0.9, 0.92, 0.96), Color(0.38, 0.4, 0.48)],
	[Color(0.62, 0.68, 0.38), Color(0.5, 0.56, 0.3), Color(0.8, 0.84, 0.9), Color(0.4, 0.44, 0.26)],
	[Color(0.72, 0.76, 0.82), Color(0.62, 0.44, 0.34), Color(1.0, 0.66, 0.28), Color(0.4, 0.4, 0.46)],
]

static func parca(p: Vector2, yon: Vector2, n := 6, palet := PALET_CELIK, olcek := 1.0) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	if aktif._p.size() > EN_FAZLA - 120:
		n = n >> 1
	n = Isabet.butce(n)
	if n <= 0:
		return
	var renkler: Array = PALETLER[clampi(palet, 0, PALETLER.size() - 1)]
	var a0 := yon.angle() if yon != Vector2.ZERO else -PI / 2.0
	for i in n:
		var a := a0 + rng.randf_range(-0.95, 0.95)
		var v := Vector2.from_angle(a) * rng.randf_range(1.3, 3.6) * olcek + Vector2(0, -rng.randf_range(0.2, 1.1))
		var vida := i % 3 == 0
		aktif._ekle(p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-4, 3)), v, rng.randi_range(22, 40),
			renkler[i % renkler.size()], 5 if vida else 4, rng.randf_range(2.6, 3.8) if vida else rng.randf_range(1.4, 2.6))


static func kor(p: Vector2, n := 8, renk := Color(1.0, 0.6, 0.2)) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	for i in n:
		var v := Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-1.6, -0.3))
		aktif._ekle(p + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), v, rng.randi_range(30, 70), renk, 1,
			rng.randf_range(0.4, 0.9))


static func duman(p: Vector2, n := 4, renk := Color(0.35, 0.33, 0.38, 0.55)) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	for i in n:
		var v := Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.6, -0.15))
		aktif._ekle(p + Vector2(rng.randf_range(-5, 5), rng.randf_range(-4, 4)), v, rng.randi_range(40, 80), renk, 2,
			rng.randf_range(4.0, 8.0))


class DumanKat extends Node2D:
	var ana

	func _draw() -> void:
		for q in ana._p:
			if q[5] == 2:
				var c: Color = q[4]
				var t: float = float(q[2]) / float(q[3])
				c.a *= t
				CizHD.bulut(self, q[0], q[6] * 1.45, c)
			elif q[5] == 4:
				# v5.35: kare metal parça
				var c4: Color = q[4]
				c4.a = minf(1.0, float(q[2]) / float(q[3]) * 2.2)
				var b4: float = q[6]
				var u4 := Vector2.from_angle(float(q[3] - q[2]) * 0.4 + b4 * 5.0) * b4 * 0.72
				var o4 := u4.orthogonal()
				draw_polygon(PackedVector2Array([q[0] - u4, q[0] + o4 * 0.6, q[0] + u4 * 0.85, q[0] - o4 * 0.75]),
					PackedColorArray([c4, Color(c4.lightened(0.35), c4.a), c4, Color(c4.darkened(0.45), c4.a)]))
			elif q[5] == 5:
				# v5.35: vida: dönen ince çubuk
				var c5: Color = q[4]
				c5.a = minf(1.0, float(q[2]) / float(q[3]) * 2.2)
				var d5 := Vector2.from_angle(float(q[3] - q[2]) * 0.55 + float(q[6]) * 3.0) * (float(q[6]) * 0.5)
				draw_line(q[0] - d5, q[0] + d5, c5, 1.0)
			elif q[5] == 6:
				# 12.33: kum ve toprak topağı: dönen köşeli parça, üstü aydınlık
				var c6: Color = q[4]
				c6.a = minf(1.0, float(q[2]) / 8.0)
				var don := float(q[3] - q[2]) * 0.16 + float(q[6]) * 7.0
				var kose := PackedVector2Array()
				var ton := PackedColorArray()
				for k in 6:
					var y := Vector2.from_angle(don + k * TAU / 6.0) * float(q[6]) * (0.75 + 0.35 * float((k * 7 + int(q[6] * 10.0)) % 5) / 4.0)
					kose.append(q[0] + y)
					ton.append(Color(c6.lightened(0.3) if y.y < 0.0 else c6.darkened(0.35), c6.a))
				draw_polygon(kose, ton)
			elif q[5] == 3:
				# v5.32: organik isabet tozu: küçük, kısa ömürlü, normal karışım
				var c3: Color = q[4]
				var t3: float = float(q[2]) / float(q[3])
				c3.a = minf(1.0, t3 * 1.6)
				draw_circle(q[0], q[6] * (0.6 + 0.4 * t3), c3, true, -1.0, true)


func _ready() -> void:
	aktif = self
	z_index = 20
	material = HDIsik.toplama()
	var d := DumanKat.new()
	d.name = "Duman"
	d.ana = self
	add_child(d)


func _ekle(p: Vector2, v: Vector2, life: int, renk: Color, tur: int, boy: float) -> void:
	if _p.size() >= EN_FAZLA:
		_p.pop_front()
	_p.append([p, v, life, life, renk, tur, boy])


func _physics_process(_delta: float) -> void:
	var i := 0
	while i < _p.size():
		var q: Array = _p[i]
		q[2] -= 1
		if q[2] <= 0:
			_p.remove_at(i)
			continue
		q[0] += q[1]
		match q[5]:
			0:
				q[1] = q[1] * 0.9 + Vector2(0, 0.12)
			1:
				q[1].x += rng.randf_range(-0.05, 0.05)
				q[1] *= 0.985
			2:
				q[1] *= 0.97
				q[6] += 0.08
			3:
				q[1] = q[1] * 0.86 + Vector2(0, 0.1)
			4, 5, 6:
				q[1] = q[1] * 0.97 + Vector2(0, 0.17)
		i += 1
	queue_redraw()


func _draw() -> void:
	var duman_var := false
	for q in _p:
		var t: float = float(q[2]) / float(q[3])
		var c: Color = q[4]
		match q[5]:
			0:
				c.a = t
				draw_line(q[0], q[0] - q[1] * 1.6, c, q[6])
			1:
				c.a = t * 0.9
				draw_circle(q[0], q[6] * (0.5 + 0.5 * t), c, true, -1.0, true)
			2, 3, 4, 5, 6:
				duman_var = true
	if duman_var:
		# smoke is not additive: draw it through a normal-blend child
		$Duman.queue_redraw()
