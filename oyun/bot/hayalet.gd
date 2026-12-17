## v5 test botu: oyuncunun hareketinin bir kopyası, AYNI Godot fizik
## dünyasında ama başka hiçbir şeye dokunmadan çalışan bir CharacterBody2D.
## Bot bir zıplamayı önce bunun üzerinde kare kare dener; ancak kopya
## gitmesi gereken yere inerse gerçekten yapar.
##
## Oyuncu ile aynı kuralları uygular (Oyuncu sabitlerini kullanır): yürüme,
## eğimler, buz, zıplama (coyote, tampon, değişken yükseklik), havada yön,
## atılma, platformdan inme, ekran kenarları, çukur / lav ölümü.
## Oyuncunun hareketi değişirse burası da değişmeli (bot "FİZİK FARKI"
## bildirir).
class_name Hayalet
extends CharacterBody2D

const SAG := Girdi.SAG
const SOL := Girdi.SOL
const ASAGI := Girdi.ASAGI
const YUKARI := Girdi.YUKARI
const ZIPLA := Girdi.ZIPLA
const ATIL := Girdi.ATIL

var dunya
var kamerali := true
var cam := Vector2.ZERO
var olum := ""
var zipliyor := false
var sola := false
var iz_tut := false
var iz: Array = []              # her karenin ayak noktası
var ctrl := 0
var _onceki := 0
var _hava_yon := 0.0
var _coyote := 0.0
var _tampon := 0.0
var _zipla_sure := 0.0
var _atil := 0.0                # >0: atılıyor (geçen süre _atil_t)
var _atil_t := 0.0
var _atil_yon := 1.0
var _atil_bekleme := 0.0
var _havada_atildi := false
var _inis := 0.0
var yuzey := 0
var suda := false
var zamanli := false            # titrek platformlar zamanla yanıp sönsün mü
var _kare := 0
const DT := 1.0 / 60.0


func _init(d) -> void:
	dunya = d
	collision_layer = 0
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)   # kenarın yuvarlak köşesinde de durulsun
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = 0.05
	var cs := CollisionShape2D.new()
	var sh := CapsuleShape2D.new()
	sh.radius = Oyuncu.GOVDE_YARICAP
	sh.height = Oyuncu.GOVDE_BOY
	cs.shape = sh
	cs.position = Vector2(0, -Oyuncu.GOVDE_BOY / 2.0)
	add_child(cs)
	set_physics_process(false)
	visible = false


## Gerçek oyuncunun durumundan başlar.
func oyuncudan(o, kamera := true) -> Hayalet:
	global_position = o.global_position
	velocity = o.velocity
	zipliyor = o.zipliyor
	sola = o.sola
	_hava_yon = o._hava_yon
	_coyote = o._coyote
	_tampon = 0.0
	_zipla_sure = o._zipla_sure
	_atil = 1.0 if o.dm.ad == "atil" else 0.0
	_atil_t = o.dm.sure if o.dm.ad == "atil" else 0.0
	_atil_yon = o._atil_yon
	_atil_bekleme = o.atil_bekleme
	_havada_atildi = o.havada_atildi
	_inis = o._platformdan_in
	set_collision_mask_value(Katman.PLATFORM, o._platformdan_in <= 0.0)
	_onceki = o.girdi.simdi
	ctrl = o.girdi.simdi
	kamerali = kamera
	cam = dunya.cam
	olum = ""
	iz.clear()
	zamanli = true
	_kare = dunya.frame
	_yerlestir()
	# havuzdaki gövdenin "yerde mi" bilgisi önceki kullanımdan kalmasın:
	# gerçek oyuncununkine eşitle (konum değişmeden)
	var v := velocity
	velocity = Vector2(0, 10) if o.is_on_floor() else Vector2(0, -1)
	move_and_slide()
	global_position = o.global_position
	_yerlestir()
	velocity = v
	return self


## Bir noktada (ayak) durarak başlar; kamera yok (planlama).
func kur(x: float, ayak: float) -> Hayalet:
	# biraz yukarıdan aşağıdaki zemine oturt (eğimde de doğru yüksekliğe)
	global_position = Vector2(x, ayak - 4.0)
	force_update_transform()
	set_collision_mask_value(Katman.PLATFORM, true)
	move_and_collide(Vector2(0, 14))
	velocity = Vector2(0, 10)
	move_and_slide()
	velocity = Vector2.ZERO
	zipliyor = false
	_hava_yon = 0.0
	_coyote = Oyuncu.COYOTE
	_tampon = 0.0
	_atil = 0.0
	_atil_bekleme = 0.0
	_havada_atildi = false
	_inis = 0.0
	set_collision_mask_value(Katman.PLATFORM, true)
	_onceki = 0
	ctrl = 0
	kamerali = false
	zamanli = false
	olum = ""
	iz.clear()
	_yerlestir()
	return self


## Fizik sunucusu yeni konumu görsün diye (move_and_slide sunucuya sorar).
func _yerlestir() -> void:
	force_update_transform()


func yerde() -> bool:
	return is_on_floor() and _atil <= 0.0


func adim(tuslar: int) -> void:
	if olum != "":
		return
	if zamanli:
		_kare += 1
		for tp in get_tree().get_nodes_in_group("titrek"):
			tp._sekil.disabled = not tp.kati_mi(_kare)
	_onceki = ctrl
	ctrl = tuslar
	if ctrl & SAG and ctrl & SOL:
		ctrl &= ~(SAG | SOL)
	var yeni := ctrl & ~_onceki
	if _atil_bekleme > 0.0:
		_atil_bekleme -= DT
	if _inis > 0.0:
		_inis -= DT
		if _inis <= 0.0:
			set_collision_mask_value(Katman.PLATFORM, true)
	if _atil > 0.0:
		# Oyuncu._atil_fizik ile aynı sıra: süre, hareket, bitti mi
		_atil_t += DT
		velocity = Vector2(_atil_yon * Oyuncu.ATIL_HIZ, 0.0)
		_kenar()
		move_and_slide()
		_sikistir()
		if _atil_t >= Oyuncu.ATIL_SURE:
			_atil = 0.0
			_atil_bekleme = Oyuncu.ATIL_BEKLEME
			velocity.x = 0.0
			_hava_yon = _yatay()
		_son()
		return
	var yerde_ := is_on_floor()
	suda = yerde_ and dunya.fizik.kod_px(global_position + Vector2(0, -4)) == 4
	yuzey = dunya.fizik.kod_px(global_position + Vector2(0, 4 - FizikKurucu.YUZEY)) if yerde_ else 0
	if yerde_ and yuzey == 0:
		yuzey = dunya.fizik.kod_px(global_position + Vector2(0, 12 - FizikKurucu.YUZEY))
	if yerde_:
		_coyote = Oyuncu.COYOTE
		_havada_atildi = false
		zipliyor = false
		_hava_yon = 0.0
	else:
		_coyote -= DT
	if yeni & ZIPLA:
		_tampon = Oyuncu.TAMPON
	elif _tampon > 0.0:
		_tampon -= DT
	if yeni & ATIL and _atilabilir():
		_atil_basla()
		_son()
		return
	var yon := _yatay()
	if suda and ctrl & ASAGI and yerde_:
		yon = 0.0
	if _tampon > 0.0 and _coyote > 0.0:
		var sadece_asagi := ctrl & ASAGI != 0 and yon == 0.0 and ctrl & YUKARI == 0
		if sadece_asagi and yerde_ and _platformda():
			_tampon = 0.0
			_inis = 0.25
			set_collision_mask_value(Katman.PLATFORM, false)
			global_position.y += 2.0
			_hava_yon = yon
		elif sadece_asagi and yerde_ and Ayar.asagi_zipla_atil and _atilabilir():
			_tampon = 0.0
			_atil_basla()
			_son()
			return
		else:
			_tampon = 0.0
			_coyote = 0.0
			velocity.y = Oyuncu.SU_ZIPLA if suda else Oyuncu.ZIPLA
			zipliyor = true
			_zipla_sure = 0.0
			_hava_yon = yon
			yerde_ = false
	if not yerde_:
		_zipla_sure += DT
		var k: float = dunya.yercekimi_k(global_position.x)
		velocity.y = minf(velocity.y + Oyuncu.YERCEKIMI * k * DT, Oyuncu.EN_HIZLI_DUSUS * (1.0 if k >= 1.0 else 0.7))
		if zipliyor and velocity.y < Oyuncu.KISA_ZIPLA and ctrl & ZIPLA == 0 and _zipla_sure >= Oyuncu.KISA_SURE:
			velocity.y = Oyuncu.KISA_ZIPLA
		if yon != 0.0:
			_hava_yon = yon
		velocity.x = _hava_yon * Oyuncu.hava_hizi()
	else:
		var hedef := yon * Oyuncu.kosu_hizi()
		if dunya.buzda(global_position) and not (yuzey >= 6 and yuzey <= 11):
			velocity.x = move_toward(velocity.x, hedef, (Oyuncu.BUZ_IVME if hedef != 0.0 else Oyuncu.BUZ_SURTUNME) * DT)
		else:
			velocity.x = hedef
		if not zipliyor:
			velocity.y = maxf(velocity.y, 0.0)
	if yon > 0.0:
		sola = false
	elif yon < 0.0:
		sola = true
	# v5.2 tipi: oyuncudaki gibi (zamanlı değilse rüzgârsız planlar)
	var r: float = dunya.ruzgar(global_position.x, _kare, yerde_) if zamanli else 0.0
	var vx := velocity.x
	velocity.x += r
	_kenar()
	move_and_slide()
	if r != 0.0:
		velocity.x = 0.0 if (is_on_wall() or velocity.x == 0.0) else vx
	_sikistir()
	_son()


func _son() -> void:
	if kamerali:
		# Kamera ile aynı: sağa kayar (geri dönmez), yukarı / aşağı izler
		cam.x = maxf(cam.x, minf(global_position.x - Kamera.TAKIP_X, dunya.kamera.sinir_x if dunya.kamera.sinir_x < INF else INF))
		var bas := global_position.y - 18.0 - cam.y
		if bas < Kamera.UST:
			cam.y = global_position.y - 18.0 - Kamera.UST
		elif bas > Kamera.ALT and dunya.allow_scroll_down:
			cam.y = global_position.y - 18.0 - Kamera.ALT
		cam = cam.clamp(Vector2.ZERO, (dunya.level_size - Dunya.VIEW).max(Vector2.ZERO))
	var dip: float = (cam.y if kamerali else dunya.cam.y) + Dunya.VIEW.y + 2.0
	if kamerali and global_position.y >= dip:
		olum = "dusme"
	elif not kamerali and global_position.y >= dunya.level_size.y + 8.0:
		olum = "dusme"
	var c := Vector2i(floori(global_position.x) >> 4, floori(global_position.y - 2.0) >> 4)
	if c.x >= 0 and c.y >= 0 and c.x < dunya.fizik.gw and c.y < dunya.fizik.gh:
		if dunya.fizik.lav[c.y * dunya.fizik.gw + c.x] == 1 or (dunya.asit and dunya.fizik.kod(c.x, c.y) == 4):
			olum = "lav"
	# sürpriz alanı tuzakları / yanlış yol (SurprizAlan)
	var ayak := global_position - Vector2(0.0, 12.0)
	for r in dunya.tuzak_kutulari():
		if r.has_point(ayak):
			olum = "tuzak"
			break
	if iz_tut:
		iz.append(global_position)


func _yatay() -> float:
	return (1.0 if ctrl & SAG else 0.0) - (1.0 if ctrl & SOL else 0.0)


func _atilabilir() -> bool:
	if _atil_bekleme > 0.0 or suda:
		return false
	return is_on_floor() or not _havada_atildi


func _atil_basla() -> void:
	var yon := _yatay()
	_atil_yon = yon if yon != 0.0 else (-1.0 if sola else 1.0)
	sola = _atil_yon < 0.0
	if not is_on_floor():
		_havada_atildi = true
		zipliyor = true
	_atil = 1.0
	_atil_t = 0.0
	velocity = Vector2(_atil_yon * Oyuncu.ATIL_HIZ, 0.0)


func _platformda() -> bool:
	if yuzey == 1:
		return true
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.5 and (c.get_collider() is HareketliZemin or c.get_collider() is TitrekPlatform or c.get_collider().is_in_group("ust_gecit")):
			return true
	return false


func _kenar() -> void:
	if not kamerali:
		return
	var sx := global_position.x - cam.x
	if velocity.x < 0.0 and sx <= Oyuncu.KENAR:
		velocity.x = 0.0
	elif velocity.x > 0.0 and sx >= Dunya.VIEW.x - Oyuncu.KENAR:
		velocity.x = 0.0


func _sikistir() -> void:
	if kamerali:
		global_position.x = clampf(global_position.x, cam.x + Oyuncu.KENAR - 1.0, cam.x + Dunya.VIEW.x - Oyuncu.KENAR + 1.0)


## Bir girdi planını oynar: [[kare, tuşlar], ...] (tuşlar o kareden sonra
## basılı). Havalandıktan sonra yere inince (ya da ölünce / `en_cok` kare
## geçince) durur. Kullanılan kare sayısı; hiç inmediyse -1.
func oyna(plan: Array, en_cok := 200, havada_bitir := false) -> int:
	var havalandi := not yerde()
	var j := 0
	var bits := 0
	for n in en_cok:
		while j < plan.size() and plan[j][0] <= n:
			bits = plan[j][1]
			j += 1
		adim(bits)
		if olum != "":
			return -1
		if not yerde():
			havalandi = true
		elif havalandi and n > 0:
			return n + 1
		if havada_bitir and n >= plan[-1][0] + 1 and not yerde():
			return n + 1
	return -1


## Aynı durumdan ikinci bir kopya.
func kopya() -> Hayalet:
	var h := Hayalet.new(dunya)
	dunya.add_child(h)
	h.global_position = global_position
	h.velocity = velocity
	h.zipliyor = zipliyor
	h.sola = sola
	h._hava_yon = _hava_yon
	h._coyote = _coyote
	h._zipla_sure = _zipla_sure
	h._atil = _atil
	h._atil_t = _atil_t
	h._atil_yon = _atil_yon
	h._atil_bekleme = _atil_bekleme
	h._havada_atildi = _havada_atildi
	h._inis = _inis
	h.set_collision_mask_value(Katman.PLATFORM, get_collision_mask_value(Katman.PLATFORM))
	h.ctrl = ctrl
	h._onceki = _onceki
	h.kamerali = kamerali
	h.cam = cam
	h.zamanli = zamanli
	h._kare = _kare
	h._yerlestir()
	return h
