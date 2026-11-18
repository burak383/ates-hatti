## Koşan asker. attrs bit 0: 1 sağa koşar (soldan girer), 0 sola; bit 1:
## indikten sonra oyuncuya döner; bit 7: kapıdan çıktı (asker kapısı).
## Godot fiziğiyle yürür; alçak duvarı zıplar, yüksek duvarda döner (üç
## kez dönen patlar), kenardan atlar (oyuncu yukarıdaysa daha yükseğe).
extends Dusman

const KOS := 69.0
const HAVADA := 54.0
const SEKME := -48.0
const ZIPLA := -126.0
const DUVAR := -198.0
const YERCEKIMI := 396.0
const KARELER := [0x1b, 0x1c, 0x1d, 0x1e, 0x1f, 0x1c]

var _kapidan := false
var _donus := 3
var _havada := false
var _bekle := 0.0
var _kare := 0
var _kare_t := 0


func kur() -> void:
	_kapidan = attrs & 0x80 != 0
	attrs &= 0x7f
	puan = 200
	kutular(2)
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	var cs := CollisionShape2D.new()
	var sh := CapsuleShape2D.new()
	sh.radius = 5.0
	sh.height = 28.0
	cs.shape = sh
	cs.position = Vector2(0, 1)
	add_child(cs)
	if _sag() and not _kapidan:
		global_position.x = dunya.cam.x + 16.0
	yere_otur()
	kod = 0x1c
	_yuz()


func _sag() -> bool:
	return attrs & 1 == 1


func _yuz() -> void:
	kod_attr = 3 | (0 if _sag() else 64)


func davran(delta: float) -> void:
	var yon := 1.0 if _sag() else -1.0
	if _havada:
		kod = 0x20
		velocity.y += YERCEKIMI * delta
		velocity.x = HAVADA * yon
		move_and_slide()
		if is_on_floor() and velocity.y >= 0.0:
			_havada = false
			if attrs & 2:
				attrs = (attrs & 0xfc) | 2 | (0 if oyuncu_solda() else 1)
				_yuz()
		return
	velocity.x = KOS * yon
	velocity.y = maxf(velocity.y, 0.0) + YERCEKIMI * delta
	move_and_slide()
	if is_on_wall():
		# alçak duvar mı? (iki hücre yukarısı boşsa üstünden zıpla)
		var on := global_position + Vector2(16.0 * yon, -32.0)
		if not dunya.fizik.kati_mi(floori(on.x) >> 4, floori(on.y) >> 4):
			_zipla(DUVAR)
			return
		attrs ^= 1
		_yuz()
		_donus -= 1
		if _donus <= 0:
			patla()
		return
	if not is_on_floor():
		# kenardan koştu: atla, oyuncu yukarıdaysa yükseğe
		var o = en_yakin_oyuncu()
		var vy := SEKME
		if o:
			var dy: float = global_position.y + 18.0 - o.global_position.y
			if dy >= 16.0 or (dy <= -16.0 and randf() < 0.5):
				vy = ZIPLA
		_zipla(vy)
		return
	# v5.20: suya inen asker suda dikilip kalmaz; kıvılcımla yok olur.
	# (col_at kodu 4 = su)
	if dunya.col_at(global_position.x, global_position.y + 12.0) == 4:
		Parcacik.kivilcim(global_position + Vector2(0, 10), Vector2.UP, 8, Color(0.6, 0.85, 1.0))
		olu = true
		_kutulari_kapat()
		queue_free()
		return
	_kare_t += 1
	if _kare_t >= 7:
		_kare_t = 0
		_kare = (_kare + 1) % KARELER.size()
	kod = KARELER[_kare]


func _zipla(vy: float) -> void:
	velocity.y = vy
	_havada = true


func oldu() -> void:
	velocity = Vector2.ZERO
	dusus_baslat(0x1c)
