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

## v5.54: kod ile çizilen kule yerine kullanıcının kale bataryası (araclar/grafik/v554/taret.py ->
## assets/v554/taret: topcu_bekle_0..3, topcu_ates_0..5, topcu_olum_0..5; ~115 x 62 px). Sprite çapası kale
## tabanının alt ortası. Puslu görünüm: modulate (renk) hafif saydam + soluk ton, arkadaki gökle karışır.
## Yikim karelerinde alev + duman çizili KALIR (patlamaya yalnız başta tek büyük patlama eklenir, fx_duman yok).
## Paralaks, ateş zamanlaması (TopcuIsareti), can aynı. Namlu sabit açılı; bekleme karelerinde yavaşça kıpırdar.

const PARALAKS := 0.55
const ALT := -46.0                    # kale tabanının ekran altına göre yüksekliği (zeminin ardında kalır)
const NAMLU := Vector2(61.0, -48.0)   # ateş karelerinde namlu ucu (taban orta noktasına göre; meta.json)
const PUS := Color(0.86, 0.8, 0.9, 0.84)
const ATES_KARE := 5                  # ateş animasyonunun bir karesi (fizik karesi)
const OLUM_KARE := 14

var x0 := 0.0                        # dünyadaki çapa (kamera bu x'te iken tam yerinde)
var _bekle := 0
var _t := 0
var _ates_t := -1
var _yikiliyor := -1


func kur() -> void:
	puan = 3000
	can.kur(24)
	kutular(0, Rect2(-40, -60, 80, 45), Rect2(-1, -1, 2, 2))
	govde_kutu.monitorable = false         # uzakta: oyuncuya değmez
	ekrandan_cikinca_git = false
	renk = PUS
	x0 = global_position.x
	_bekle = ilk_ates(110)
	z_index = 0
	anahtar = "topcu_bekle_0"


func vur(miktar: int, kaynak = null) -> bool:
	if kaynak is Mermi and kaynak.hiz.y > -20.0:
		return false
	return super(miktar, kaynak)


func _ekran_x() -> float:
	return global_position.x - dunya.cam.x


func _konum() -> void:
	var cam: Vector2 = dunya.cam
	global_position.x = cam.x + (x0 - cam.x) * PARALAKS
	global_position.y = cam.y + Dunya.VIEW.y + ALT


func _anahtar_sec() -> void:
	if _yikiliyor >= 0:
		anahtar = "topcu_olum_%d" % mini(_yikiliyor / OLUM_KARE, 5)
	elif _ates_t >= 0:
		anahtar = "topcu_ates_%d" % mini(_ates_t / ATES_KARE, 5)
	else:
		anahtar = "topcu_bekle_%d" % [0, 1, 2, 3, 2, 1][(_t / 28) % 6]


func _physics_process(delta: float) -> void:
	if olu:
		# yıkılan kale dekor gibi yerinde (paralaksla) kalır, ekrandan çıkınca gider
		_t += 1
		_yikiliyor += 1
		_konum()
		if _ekran_x() < -80.0:
			queue_free()
			return
		_anahtar_sec()
		_ciz()
		return
	super(delta)


func davran(_delta: float) -> void:
	_t += 1
	_konum()
	var sx := _ekran_x()
	if sx < -80.0:
		queue_free()
		return
	if _ates_t >= 0:
		_ates_t += 1
		if _ates_t >= 6 * ATES_KARE:
			_ates_t = -1
	_anahtar_sec()
	var o = en_yakin_oyuncu()
	if o == null:
		return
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
	_ates_t = 0
	dunya.ses("cannon")
	var uc := global_position + NAMLU
	HDIsik.parla(uc, Color(1.0, 0.7, 0.4), 0.8, 10, 0.8)
	return true


func oldu() -> void:
	olu = true
	Skor.olay("arka_topcu")
	_kutulari_kapat()
	dunya.ses("big_explosion")
	dunya.salla(0.25)
	var p:= global_position + Vector2(0, -26)
	# v5.54: tek büyük patlama (fx_bpat); alev + duman yıkım karelerinde çizili, ek duman yok
	dunya.patlama(p + Vector2(10, -6), true, true)
	HDIsik.parla(p, Color(1.0, 0.6, 0.3), 2.0, 40, 0.6)
	dunya.yazi("ARKA PLAN HEDEFİ!", p + Vector2(0, -34), Color("ffcf6a"))
	_yikiliyor = 0
	_ates_t = -1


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
		CizHD.blok(self,Rect2(-1, -240, 2, 238), Color(1.0, 0.3, 0.25, 0.1 + 0.12 * k))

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

		CizHD.blok(self,Rect2(-5, -2, 10, 2), c)
		CizHD.blok(self,Rect2(-1, -5, 2, 7), c)
		for sx in [-1.0, 1.0]:
			CizHD.blok(self,Rect2(sx * (r + 3.0) - (2.0 if sx < 0 else 0.0), -2, 2, 2), c)
		# düşen mermi
		if _t > SURE - DUSUS:
			var d := float(_t - (SURE - DUSUS)) / DUSUS
			var ust := -200.0 * (1.0 - d)
			draw_line(Vector2(0, ust - 18), Vector2(0, ust), Color(1.0, 0.85, 0.5, 0.5), 3.0)
			CizHD.blok(self,Rect2(-1.5, ust - 3, 3, 5), Color(0.15, 0.13, 0.18))
			CizHD.blok(self,Rect2(-0.5, ust - 3, 1, 4), Color(0.9, 0.7, 0.4))
