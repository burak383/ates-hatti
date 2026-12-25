## 12.45: çevrimiçi hazır mesajlar. T (kolda sol çubuğa basmak) basılıyken yön seçilir, bırakınca gider; 1-8 tuşları da gönderir.
## Dokunmatikte küçük düğme halkayı açar. İleti ayrı bir paketle gider (77, sıra), oyunun adımlarına ve rastgeleliğine dokunmaz.
extends Node2D

const YAZI := ["YARDIM!", "PATRONA VUR", "SAĞA GİT", "HAZIRIM", "BEKLE", "SOĞUTUYORUM", "BENİ KORU", "TEŞEKKÜRLER"]     # yukarıdan saat yönünde
const DUGME := Rect2(246, 47, 28, 22)
const SURE := 2.5
const ARA := 1000                  # iki ileti arası en az (ms), alırken de sınanır
const MAVI := Color("9ad9f3")
const SARI := Color("ffd38a")

var yerel
var d
var acik := false
var secili := -1
var balon := [{}, {}]              # oyuncu sırası -> {"i", "an"}
var _son := [-ARA, -ARA]
var _dokunma := false              # halka dokunuşla açıldı (yön tuşu beklenmez)
var _acilis := 0
var _ust: CanvasLayer
var _halka: Node2D
var _yazilar: Array[Yazi] = []


func kur(y, dunya) -> void:
	yerel = y
	d = dunya
	z_index = 40
	d.add_child(self)
	for i in 2:
		_yazi_ekle(self)
	_ust = CanvasLayer.new()
	_ust.layer = 9
	add_child(_ust)
	_halka = Node2D.new()
	_halka.draw.connect(_halka_ciz)
	_ust.add_child(_halka)
	for i in 8:
		_yazi_ekle(_halka)


func _yazi_ekle(ust: Node) -> void:
	var y := Yazi.new()
	y.hiza = Yazi.Hiza.ORTA
	y.hide()
	ust.add_child(y)
	_yazilar.append(y)


func _yer(i: int) -> Vector2:
	return Vector2(213, 122) + Vector2.UP.rotated(i * TAU / 8) * Vector2(112, 62)


func girdi(e: InputEvent, ekran) -> bool:
	if d.tamam or d.duraklatildi or yerel.donuyor or yerel.yalniz >= 0:
		return false
	if e is InputEventKey and not e.echo:
		if e.keycode == KEY_T:
			_ac(e.pressed, false)
			return true
		if e.pressed and acik and e.keycode >= KEY_1 and e.keycode <= KEY_8:
			gonder(e.keycode - KEY_1)
			return true
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_STICK:
		_ac(e.pressed, false)
		return true
	if (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) and e.pressed:
		var p: Vector2 = ekran.oyun_noktasi(e.position)
		if DUGME.has_point(p):
			_ac(not acik, true)
			return true
		if acik:
			for i in 8:
				if Rect2(_yer(i) - Vector2(46, 11), Vector2(92, 22)).has_point(p):
					gonder(i)
			acik = false
			return true
	return false


func _ac(ac: bool, dokunma: bool) -> void:
	if not ac and acik and secili >= 0:
		gonder(secili)
	acik = ac
	_dokunma = dokunma
	_acilis = Time.get_ticks_msec()
	secili = -1


func gonder(i: int) -> void:
	acik = false
	secili = -1
	var ben := 1 if yerel.konuk() else 0
	if goster(ben, i):
		yerel._yolla(1 if yerel.konuk() else yerel.misafir, PackedByteArray([77, i]))


## Balonu açar; saniyede birden sık gelen ya da tanınmayan ileti yok sayılır.
func goster(kim: int, i: int) -> bool:
	var an := Time.get_ticks_msec()
	if i < 0 or i >= YAZI.size() or an - _son[kim] < ARA:
		return false
	_son[kim] = an
	balon[kim] = {"i": i, "an": an}
	Ses.play("menu")
	return true


func _process(_dt: float) -> void:
	var an := Time.get_ticks_msec()
	if acik and not _dokunma:
		var b: int = yerel.ana._oyuncu_tuslari(0)
		var v := Vector2(int(b & Girdi.SAG != 0) - int(b & Girdi.SOL != 0), int(b & Girdi.ASAGI != 0) - int(b & Girdi.YUKARI != 0))
		var pads := Input.get_connected_joypads()
		if v == Vector2.ZERO and not pads.is_empty():
			v = Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
		if v.length() > 0.5:
			secili = posmod(roundi((v.angle() + PI / 2) / (TAU / 8)), 8)
	if acik and (d.tamam or d.duraklatildi or yerel.donuyor or _dokunma and an - _acilis > 5000):
		acik = false
	for k in 2:
		var y := _yazilar[k]
		var o = d.oyuncular[k] if d.oyuncular.size() > k else null
		if balon[k].is_empty() or o == null or an - balon[k].an > SURE * 1000:
			balon[k] = {}
			y.hide()
			continue
		y.show()
		y.text = YAZI[balon[k].i]
		# Oyuncu ekranın dışındaysa balon kenarda kalır.
		var yari := Yazi.width_of(y.text) * 0.5 + 8
		y.position = Vector2(clampf(o.global_position.x, d.cam.x + yari, d.cam.x + 426 - yari), clampf(o.global_position.y - 66, d.cam.y + 66, d.cam.y + 200))
	queue_redraw()
	_halka.queue_redraw()


func _draw() -> void:
	for k in 2:
		if balon[k].is_empty():
			continue
		var y := _yazilar[k]
		var w := Yazi.width_of(y.text) + 14.0
		var r := Rect2(y.position + Vector2(-w / 2, -5), Vector2(w, 20))
		var x: float = clampf(d.oyuncular[k].global_position.x, r.position.x + 8, r.end.x - 8)
		CizHD.cokgen(self, PackedVector2Array([Vector2(x - 5, r.end.y - 1), Vector2(x + 5, r.end.y - 1), Vector2(x, r.end.y + 6)]), Color("1c3350"), Color("1c3350"), SARI if k == 1 else MAVI, 0.8)
		CizHD.levha(self, r, Color("22405f"), Color("14263f"), 5, SARI if k == 1 else MAVI, 0.9)


func _halka_ciz() -> void:
	_halka.visible = not d.duraklatildi and not d.tamam and yerel.yalniz < 0
	CizHD.levha(_halka, DUGME, Color("17243cf0"), Color("0c1428f0"), 5, SARI if acik else MAVI, 1.0)
	for i in 3:
		HudHD.daire(_halka, DUGME.get_center() + Vector2((i - 1) * 6, 0), 1.7, SARI if acik else Color("d9f2ff"))
	for i in 8:
		var y := _yazilar[i + 2]
		y.visible = acik
		if not acik:
			continue
		var m := _yer(i)
		var on := i == secili
		CizHD.levha(_halka, Rect2(m - Vector2(46, 11), Vector2(92, 22)), Color("8c3324f2") if on else Color("1c3350ec"), Color("5b1d16f2") if on else Color("10203aec"), 5, SARI if on else MAVI, 0.9)
		y.text = YAZI[i]
		y.color = SARI if on else Color.WHITE
		var k := minf(1.0, 84.0 / Yazi.width_of(y.text))
		y.scale = Vector2.ONE * k
		y.position = m + Vector2(0, -5 * k)
