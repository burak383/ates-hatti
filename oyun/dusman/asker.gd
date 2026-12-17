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

# Rol hareketleri tek kullanımlık. Halat yalnız açık alana iner.
enum Rol { PIYADE, KALKAN, SAGLIK, KOMUTAN, HALAT, KANAT }
var rol := Rol.PIYADE
var _kullandi := false
var _halat := 0
var _emir := 0
var _yas := 0

func _birlik() -> void:
	_yas += 1
	_emir = maxi(0,_emir-1)
	if _kullandi or _havada or not is_on_floor() or _yas%12!=0:
		return
	if rol==Rol.SAGLIK or rol==Rol.KOMUTAN:
		for e in get_tree().get_nodes_in_group("dusman"):
			if e==self or not e is Dusman or e.olu or e.patron or e.tur not in ["soldier","sniper","sandbag_sniper","bombaci"]:
				continue
			if e.global_position.distance_to(global_position)>100 or absf(e.global_position.y-global_position.y)>38:
				continue
			if rol==Rol.SAGLIK and e.can.kalan>0 and e.can.kalan<e.can.en_cok:
				e.can.kalan += 1
				dunya.yazi("+1",e.global_position-Vector2(0,18),Color("63ffb0"))
			elif rol==Rol.KOMUTAN and e.tur=="soldier" and "_emir" in e:
				e._emir = 60
				dunya.yazi("!",e.global_position-Vector2(0,18),Color("ffbf60"))
			else:
				continue
			_kullandi = true
			break
	elif rol==Rol.KANAT:
		var o = en_yakin_oyuncu()
		if o and absf(o.global_position.x-global_position.x)<84 and absf(o.global_position.y-global_position.y)<24:
			if dunya.yol_dolu(self,1.0 if _sag() else -1.0,37):
				return
			if test_move(global_transform,Vector2.UP*52):
				return
			_kullandi = true
			attrs |= 2
			_zipla(DUVAR)

func vur(miktar:int,kaynak=null) -> bool:
	if rol==Rol.KALKAN and not _kullandi and not olu and kaynak is Mermi and kaynak.hiz.x*(1 if _sag() else -1)<0 and kaynak.veri.tur=="duz":
		_kullandi = true
		Parcacik.kivilcim(global_position,Vector2.UP,4,Color("80daff"))
		queue_redraw()
		if miktar<=1:
			return true
		miktar -= 1
	return super.vur(miktar,kaynak)

func _draw() -> void:
	if olu or rol==Rol.PIYADE:
		return
	var yon := 1 if _sag() else -1
	if _halat>0:
		draw_line(Vector2(0,-6),Vector2(0,-80),Color("b19b76"),2)
	if rol==Rol.KALKAN and not _kullandi:
		draw_rect(Rect2(yon*11-2,-9,4,19),Color("223653"))
		draw_rect(Rect2(yon*12,-8,1,16),Color("72ddff"))
	elif rol==Rol.SAGLIK and not _kullandi:
		draw_rect(Rect2(-4,-18,8,2),Color("62ffc0"))
		draw_rect(Rect2(-1,-21,2,8),Color("62ffc0"))
	elif rol==Rol.KOMUTAN or _emir>0:
		for i in 2:
			draw_line(Vector2(-4,-18-i*3),Vector2(0,-16-i*3),Color("ffbe51"),2)
			draw_line(Vector2(0,-16-i*3),Vector2(4,-18-i*3),Color("ffbe51"),2)
	elif rol==Rol.KANAT:
		draw_rect(Rect2(-5,-13,9,2),Color("ee5555"))

var _kapidan := false
var _donus := 3
var _havada := false
var _bekle := 0.0
var _kare := 0
var _kare_t := 0
var _engel_atlama := false
var _ilk_hiz := 216.0
var _inis := 0

func kare_anahtari(k: int, a: int) -> String:
	if (k == 0x20 or (_inis > 0 and k in KARELER)) and not olu:
		# Kısa sekme de uzun sıçrama da aynı pozlardan geçer.
		var oran := velocity.y / _ilk_hiz
		var faz := 4
		if _inis == 0:
			if oran < -0.60:
				faz = 0
			elif oran < -0.20:
				faz = 1
			elif oran < 0.20:
				faz = 2
			elif oran < 0.62:
				faz = 3
		var ad := "%s_sicra_%d" % [dunya.dusman_seti,faz]
		if Sprites.has(ad):
			return ad
		return super.kare_anahtari(0x1c,a)
	return super.kare_anahtari(k,a)


func govde_pozu() -> float:
	if _inis > 0:
		return [-0.02, 0.02, 0.10, 0.075][_inis-1]
	if _havada:
		return clampf(-velocity.y / 2800.0,-0.055,0.065)
	return 0.055 if absf(velocity.x) > 5 else 0.0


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
	if not _kapidan and dunya.bolum_no>=2:
		var tip := posmod(floori(global_position.x/16)+dunya.bolum_no*3,11)
		if tip in [1,2,3,4,5]:
			rol = tip
		if rol==Rol.HALAT:
			var yakin = en_yakin_oyuncu()
			if yakin and absf(yakin.global_position.x-global_position.x)>118 and not test_move(global_transform,Vector2.UP*54):
				global_position.y -= 54
				_halat = 27
			else:
				rol = Rol.PIYADE
	kod = 0x1c
	_yuz()


func _sag() -> bool:
	return attrs & 1 == 1


func _yuz() -> void:
	kod_attr = 3 | (0 if _sag() else 64)


func davran(delta: float) -> void:
	if rol!=Rol.PIYADE or _emir>0:
		queue_redraw()
		if _halat>0:
			_halat -= 1
			kod = 0x20
			if move_and_collide(Vector2.DOWN*2):
				_halat = 0
			return
		_birlik()
	_inis = maxi(0,_inis-1)
	var yon := 1.0 if _sag() else -1.0
	if _havada:
		kod = 0x20
		velocity.y += YERCEKIMI * delta
		velocity.x = (KOS if _engel_atlama else HAVADA) * yon
		move_and_slide()
		if is_on_floor() and velocity.y >= 0.0:
			_havada = false
			_inis = 4
			_engel_atlama = false
			kod = KARELER[_kare]
			if attrs & 2:
				attrs = (attrs & 0xfc) | 2 | (0 if oyuncu_solda() else 1)
				_yuz()
		return
	# Yan yana giren iki çizim yerine, öndeki nöbetçinin / kutunun
	# üzerinden yay çiz. Arada tavan veya güvensiz iniş varsa yön değiştir.
	if is_on_floor() and dunya.yol_dolu(self,yon,37):
		var ayak := global_position + Vector2(0,15)
		var uygun := true
		for u in [12,36,58,74]:
			var x: float = ayak.x + yon*u
			for h in [32,54,80]:
				if dunya.fizik.kod_px(Vector2(x,ayak.y-h)) in [2,3]:
					uygun = false
		var inis := ayak + Vector2(yon*74,4)
		if uygun and dunya.fizik.kod_px(inis) in [1,2,3]:
			_engel_atlama = true
			_zipla(-216.0)
			kod = 0x20
			return
		attrs ^= 1
		_yuz()
		yon = -yon
	velocity.x = KOS * yon * (1.12 if _emir>0 else 1.0)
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
	kod = 0x20
	_inis = 0
	_ilk_hiz = maxf(1.0,absf(vy))
	velocity.y = vy
	_havada = true


func oldu() -> void:
	queue_redraw()
	velocity = Vector2.ZERO
	dusus_baslat(0x1c)
