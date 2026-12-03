## v5.29: ARKA PLAN HEDEFİ — ufuktaki topçu kulesi (Galuga'daki arka plan
## topları gibi). Bölümün dekoru gibi uzakta durur: bütün ön planın
## ardında çizilir (Dunya'nın ilk çocuğu), kamera kayarken yavaş kayar
## (PARALAKS) ve puslu renktedir. Ekrandayken arada bir ateş eder: atış
## anında bir oyuncunun durduğu yere TopcuIsareti düşer; halka daralır,
## sonunda mermi iner ve orada patlar (oradan çekilmek gerekir). Kulenin
## tepesine (yukarı / çapraz ateşle) vurulabilir; yıkılınca büyük puan.
## Dunya._arka_hedef_yerlestir bazı açık hava bölümlerine kendisi koyar
## (Dunya.ARKA_HEDEF_BOLUM); botta ve meydan okumada konmaz.
class_name ArkaTopcu
extends Dusman

const PARALAKS := 0.55
const NAMLU_BOY := 20.0
const KAYMA:= -86.0
const TEPE:= Vector2(0, -58 + KAYMA)
const ALT:= 10.0
const PUS:= Color(1.0, 1.0, 1.0, 0.94)

var x0 := 0.0                        # dünyadaki çapa (kamera bu x'te iken tam yerinde)
var _bekle := 0
var _aci := -PI * 0.5
var _tepme := 0.0
var _alev := 0
var _t := 0
var _yikiliyor := -1


func kur() -> void:
	puan = 3000
	can.kur(24)
	kutular(0, Rect2(-15, -70 + KAYMA, 30, 26), Rect2(-1, -1, 2, 2))
	govde_kutu.monitorable = false         # uzakta: oyuncuya değmez
	ekrandan_cikinca_git = false
	renk = PUS
	x0 = global_position.x
	_bekle = ilk_ates(110)
	z_index = 0




func vur(miktar: int, kaynak = null) -> bool:
	if kaynak is Mermi and kaynak.hiz.y > -20.0:
		return false
	return super(miktar, kaynak)


func _ekran_x() -> float:
	return global_position.x - dunya.cam.x


func davran(_delta: float) -> void:
	_t += 1
	var cam: Vector2 = dunya.cam
	global_position.x = cam.x + (x0 - cam.x) * PARALAKS
	global_position.y = cam.y + Dunya.VIEW.y + ALT
	var sx := _ekran_x()
	if sx < -80.0:
		queue_free()
		return
	_tepme = move_toward(_tepme, 0.0, 0.4)
	if _alev > 0:
		_alev -= 1
	var o = en_yakin_oyuncu()
	if o == null:
		return
	# namlu oyuncuya doğru yavaşça döner (hep yukarı yarıda)
	var hedef: float = (o.global_position + Vector2(0, -60) - (global_position + TEPE)).angle()
	hedef = clampf(hedef, -PI * 0.92, -PI * 0.08) if hedef < 0.0 else (-PI * 0.08 if hedef < PI * 0.5 else -PI * 0.92)
	_aci = rotate_toward(_aci, hedef, 0.03)
	if sx < 30.0 or sx > Dunya.VIEW.x - 30.0 or dunya.tamam or dunya.patron:
		return
	_bekle -= 1
	if _bekle > 0:
		return
	_bekle = ates_arasi(170) + randi() % 60
	if not _ates(o):
		_bekle = 30


func _ates(o) -> bool:
	if not o.canli():
		return false
	var p: Vector2 = o.global_position
	if not o.is_on_floor():
		var y: float = dunya.fizik.zemin_y(p.x, p.y)
		if y == INF or y - p.y > 120.0:
			return false
		p.y = y
	var isaret := TopcuIsareti.new()
	isaret.dunya = dunya
	isaret.position = p
	dunya.efektler.add_child(isaret)
	_tepme = 4.0
	_alev = 6
	dunya.ses("cannon")
	var uc := global_position + TEPE + Vector2.from_angle(_aci) * NAMLU_BOY
	HDIsik.parla(uc, Color(1.0, 0.7, 0.4), 0.8, 10, 0.8)
	return true


func _ciz() -> void:
	super._ciz()
	queue_redraw()


func _draw() -> void:
	# piksel piksel uzak kule: kaya tepesi, kafes ayaklar, sığınak, kubbe, namlu
	# kaya tepesi (alt kısmı ön planın ardında kalır)
	var koyu:= Color(0.27, 0.24, 0.3)
	var orta:= Color(0.38, 0.34, 0.4)
	var acik:= Color(0.55, 0.5, 0.55)
	var kenar:= Color(0.74, 0.68, 0.7)

	var ust_y:= -46.0 + KAYMA
	for y in range(int(ust_y), 1, 2):
		var k:= (float(y) - ust_y) / -ust_y
		var yari:= 11.0 + 9.0 * k
		draw_rect(Rect2(-yari, y, 2, 2), orta)
		draw_rect(Rect2(yari - 1, y, 2, 2), orta)
	for i in int(-ust_y / 12.0):
		var y0:= ust_y + i * 12.0
		var a:= 11.0 + 9.0 * (y0 - ust_y) / -ust_y
		var b:= 11.0 + 9.0 * (y0 + 12.0 - ust_y) / -ust_y
		draw_line(Vector2(-a, y0), Vector2(b, y0 + 12.0), koyu, 1.0)
		draw_line(Vector2(a, y0), Vector2(-b, y0 + 12.0), koyu, 1.0)
	draw_set_transform(Vector2(0, KAYMA))
	# kafes ayaklar
	for x in [-11, 10]:
		draw_rect(Rect2(x, -46, 2, 22), orta)
	for i in 4:
		var y0 := -46 + i * 6
		draw_line(Vector2(-10, y0), Vector2(11, y0 + 6), koyu, 1.0)
		draw_line(Vector2(11, y0), Vector2(-10, y0 + 6), koyu, 1.0)
	# sığınak
	draw_rect(Rect2(-14, -54, 28, 9), orta)
	draw_rect(Rect2(-14, -54, 28, 1), kenar)
	draw_rect(Rect2(-14, -46, 28, 1), koyu)
	for x in range(-11, 12, 5):
		draw_rect(Rect2(x, -51, 3, 1), Color(0.95, 0.75, 0.35) if (_t >> 4) & 1 else koyu)
	# namlu
	var p:= TEPE - Vector2(0, KAYMA)
	var yon := Vector2.from_angle(_aci)
	var uc := p + yon * (NAMLU_BOY - _tepme)
	draw_line(p, uc, koyu, 4.0)
	draw_line(p, uc, acik, 2.0)
	if _alev > 0:
		draw_circle(uc + yon * 3.0, 3.0 + _alev * 0.5, Color(1.0, 0.8, 0.4, 0.9))
		draw_circle(uc + yon * 3.0, 1.5 + _alev * 0.3, Color(1.0, 1.0, 0.85))
	# kubbe
	for y in range(-8, 1):
		var yari := int(sqrt(64.0 - y * y))
		draw_rect(Rect2(-yari, -54 + y - 1, yari * 2, 1), acik if y < -5 else orta)
	draw_rect(Rect2(-3, -61, 3, 1), kenar)
	# tepe uyarı ışığı
	if Erisim.bit(_t, 3):
		draw_rect(Rect2(-1, -64, 2, 2), Color(1.0, 0.25, 0.2))


func oldu() -> void:
	olu = true
	Skor.olay("arka_topcu")
	_kutulari_kapat()
	dunya.ses("big_explosion")
	dunya.salla(0.25)
	var p:= global_position + Vector2(0, -50 + KAYMA)
	for i in 4:
		dunya.patlama(p + Vector2(randf_range(-14, 14), randf_range(-10, 10)), i == 0)
	HDIsik.parla(p, Color(1.0, 0.6, 0.3), 2.0, 40, 0.6)
	dunya.yazi("ARKA PLAN HEDEFİ!", p + Vector2(0, -16), Color("ffcf6a"))
	queue_free()


## Topçu mermisinin ineceği yer: daralan kırmızı halka, sonunda yukarıdan
## düşen mermi ve patlama (kısa süre oyuncuyu vuran bölge).
class TopcuIsareti extends Node2D:
	const SURE := 72
	const DUSUS := 14
	var dunya
	var _t := 0
	var _alan: Area2D

	func _physics_process(_delta: float) -> void:
		_t += 1
		if _t == SURE:
			dunya.patlama(global_position + Vector2(0, -8), true, true)
			dunya.ses("explosion")
			dunya.salla(0.12)
			HDIsik.parla(global_position + Vector2(0, -8), Color(1.0, 0.6, 0.3), 1.4, 20, 0.8)
			Parcacik.duman(global_position, 3, Color(0.4, 0.35, 0.3, 0.7))
			_alan = Kutular.alan(Rect2(-17, -30, 34, 32), Katman.DUSMAN_VURUS, [])
			_alan.set_meta("sebep", "topcu")
			add_child(_alan)
		elif _t > SURE + 6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if _t >= SURE:
			return
		var k := float(_t) / SURE
		var r:= lerpf(32.0, 14.0, k)
		var yanip: bool = Erisim.bit(_t, 2 if k > 0.6 else 3) == 1
		var c:= Color(1.0, 0.85, 0.4) if yanip else Color(1.0, 0.28, 0.22, 0.75)
		var koyu:= Color(0.1, 0.02, 0.02, 0.6)
		# yere yatık halka (elips) ve köşe çizgileri
		draw_rect(Rect2(-1, -240, 2, 238), Color(1.0, 0.3, 0.25, 0.1 + 0.12 * k))

		var n:= 16
		for i in n:
			if i % 2 == 1:
				continue
			var a0:= TAU * (i + k * 2.0) / n
			var a1:= TAU * (i + 1 + k * 2.0) / n
			var p0:= Vector2(cos(a0) * r, sin(a0) * r * 0.4 - 1)
			var p1:= Vector2(cos(a1) * r, sin(a1) * r * 0.4 - 1)
			draw_line(p0 + Vector2(0, 1), p1 + Vector2(0, 1), koyu, 2.0)
			draw_line(p0, p1, c, 2.0)

		draw_rect(Rect2(-5, -2, 10, 2), c)
		draw_rect(Rect2(-1, -5, 2, 7), c)
		for sx in [-1.0, 1.0]:
			draw_rect(Rect2(sx * (r + 3.0) - (2.0 if sx < 0 else 0.0), -2, 2, 2), c)
		# düşen mermi
		if _t > SURE - DUSUS:
			var d := float(_t - (SURE - DUSUS)) / DUSUS
			var ust := -200.0 * (1.0 - d)
			draw_line(Vector2(0, ust - 18), Vector2(0, ust), Color(1.0, 0.85, 0.5, 0.5), 3.0)
			draw_rect(Rect2(-1.5, ust - 3, 3, 5), Color(0.15, 0.13, 0.18))
			draw_rect(Rect2(-0.5, ust - 3, 1, 4), Color(0.9, 0.7, 0.4))
