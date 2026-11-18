## v5 motoru: oyun kamerası. Öndeki oyuncuyu izler, sağa giderken asla geri
## dönmez; yukarı çıkınca yükselir, aşağı inince (bölüm izin veriyorsa)
## iner. Bölümün durakları (camera_stops), otomatik dikey kaymaları
## (camera_autoscroll), patron arenası kilidi ve sarsıntı burada.
## `dunya.cam` her zaman ekranın sol üst köşesidir (eski kodla uyumlu).
class_name Kamera
extends Camera2D

const TAKIP_X := 176.0          # oyuncu ekranın bu kadar sağına gelince kayar
const UST := 96.0               # oyuncu ekran tepesine bundan çok yaklaşırsa yükselir
const ALT := 160.0              # ve bundan aşağı inerse alçalır
const ARENA_HIZ := 120.0        # px/s: arenaya kayarken
# v5.20: kamera oyuncuya bir fizik karesinde en çok bu kadar yetişir (px);
# ekran kilidi açılınca ya da durak bitince görüntü sıçramaz, kayar.
const YETISME_X := 5.0
const YETISME_Y := 6.0
const TEKNE_SOL := 56.0         # v5.3: tekne yoldayken güvertenin sol ucu ekranın bu x'inde

var dunya
var sinir_x := INF              # arena kilidi: kamera bu x'ten öteye gitmez
var kilit_y := -1.0             # patron kamerayı bu yükseklikte tutabilir
var guvenli_y := -1.0           # oyuncunun en son bir şeye bastığı yerdeki kamera
var guvenli_x := -1.0
var _sarsinti := 0.0
var _oto_sira := 0
var _oto_hedef := -1.0

# v5.19: fizik ara değerlemesi için bir önceki fizik karesinin konumları
# (onceki: kamera düğümü, cam_onceki: dunya.cam). ArkaPlan cam_onceki ile
# yüksek tazeleme hızında pürüzsüz kayar.
var onceki := Vector2.ZERO
var cam_onceki := Vector2.ZERO


func kur(d) -> void:
	dunya = d
	anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func baslat(nokta: Vector2) -> void:
	dunya.cam = _sinirla(nokta)
	guvenli_y = dunya.cam.y
	while _oto_sira < dunya.camera_autoscroll.size() and dunya.camera_autoscroll[_oto_sira].x <= dunya.cam.x:
		_oto_sira += 1
	position = dunya.cam
	# Bölüm başında ara değerleme eski konumdan süzülmesin.
	onceki = position
	cam_onceki = dunya.cam
	reset_physics_interpolation()


func salla(sure := 0.3) -> void:
	_sarsinti = maxf(_sarsinti, sure)


func guncelle(delta: float) -> void:
	onceki = position
	cam_onceki = dunya.cam
	var cam: Vector2 = dunya.cam
	# Doğuş öncesi dönüş: kamera guvenli_y'ye bir karede zıplamaz, DONUS_HIZ ile kayar.
	if _donus_y >= 0.0:
		cam.y = move_toward(cam.y, _donus_y, DONUS_HIZ)
		dunya.cam = cam
		if cam.y == _donus_y:
			_donus_y = -1.0
	var o = dunya.ondeki_oyuncu()
	if dunya.patron != null and cam.x < sinir_x and sinir_x < INF:
		# patron ekranı ileride kilitledi: oraya kay, geride kalanları it
		cam.x = minf(cam.x + ARENA_HIZ * delta, sinir_x)
		for p in dunya.oyuncular:
			if p.canli() and p.global_position.x < cam.x + 20:
				p.global_position.x = cam.x + 20
	# v5.3: nehirde kamera tekneyle birlikte akar (oyuncu güvertede kalır)
	var tk = dunya.tekne
	if tk != null and tk.gidiyor(dunya.frame):
		cam.x = maxf(cam.x, minf(tk.global_position.x - TEKNE_SOL, sinir_x))
		dunya.cam = cam
	if o != null and o.canli():
		if o.yerde_mi():
			guvenli_y = cam.y
			guvenli_x = o.global_position.x
		var s: Vector2 = o.global_position - cam
		if s.x > TAKIP_X:
			var sinir := maxf(sinir_x, cam.x)
			for st in dunya.camera_stops:
				var kenar: float = st.x + Dunya.VIEW.x - 32
				if cam.x <= st.x and o.global_position.x < st.y and (o.global_position.x < kenar or not o.yerde_mi()):
					sinir = minf(sinir, st.x)
			# ikili oyun: ekran geride kalan ortağı sol kenarda bekler
			for p in dunya.oyuncular:
				if p != o and p.canli():
					sinir = minf(sinir, maxf(cam.x, p.global_position.x - 64))
			cam.x = minf(minf(o.global_position.x - TAKIP_X, sinir), cam.x + YETISME_X)
		_oto_kay(cam)
		cam = dunya.cam
		if kilit_y >= 0:
			cam.y = move_toward(cam.y, kilit_y, 120.0 * delta)
		else:
			var ust_y: float = o.global_position.y
			for p in dunya.oyuncular:
				if p.canli() and p.global_position.y < ust_y:
					ust_y = p.global_position.y
			# oyuncunun başı (ayaktan ~18 px yukarısı) eski kodla aynı yerde dursun
			if ust_y - 18.0 - cam.y < UST:
				cam.y = maxf(ust_y - 18.0 - UST, cam.y - YETISME_Y)
			elif s.y - 18.0 > ALT and dunya.allow_scroll_down:
				cam.y = minf(minf(o.global_position.y - 18.0 - ALT, ust_y - 18.0 - 32.0), cam.y + YETISME_Y)
	dunya.cam = _sinirla(cam)
	var off := Vector2.ZERO
	if _sarsinti > 0.0:
		_sarsinti -= delta
		off = Vector2(0, 2 if int(_sarsinti * 30.0) & 1 else -2)
	position = dunya.cam.floor() + off


const DONUS_HIZ := 9.0     # px/kare: aşağıda kalan kameranın yukarı dönüş hızı (v5.20)
var _donus_y := -1.0       # >= 0 iken kamera bu yüksekliğe doğru kayıyor


## Yeni can: kamera aşağı kaymışsa oyuncunun en son durduğu yüksekliğe döner.
## Fark 12 px'ten büyükse hemen atlamaz, kayarak döner (true döner: Oyuncu
## doğuşunu kamera dönüşü bitene dek bekletir, bkz. donuyor()); küçükse tek karede.
func dogus_oncesi() -> bool:
	if dunya.allow_scroll_down and guvenli_y >= 0 and dunya.cam.y > guvenli_y:
		if dunya.cam.y - guvenli_y > 12.0:
			_donus_y = guvenli_y
			return true
		dunya.cam.y = guvenli_y
		position = dunya.cam.floor()
		onceki = position
		cam_onceki = dunya.cam
		reset_physics_interpolation()
	return false


# Kamera hâlâ güvenli yüksekliğe dönüyor mu?
func donuyor() -> bool:
	return _donus_y >= 0.0


func _oto_kay(cam: Vector2) -> void:
	var liste: PackedVector2Array = dunya.camera_autoscroll
	while _oto_sira < liste.size() and cam.x >= liste[_oto_sira].x:
		_oto_hedef = liste[_oto_sira].y
		_oto_sira += 1
	if _oto_hedef >= 0:
		if cam.y == _oto_hedef:
			_oto_hedef = -1.0
		else:
			cam.y = move_toward(cam.y, _oto_hedef, 1.0)
	dunya.cam = cam


func _sinirla(c: Vector2) -> Vector2:
	return c.clamp(Vector2.ZERO, (dunya.level_size - Dunya.VIEW).max(Vector2.ZERO))
