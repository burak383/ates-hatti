## v5.4 İKMAL SANDIĞI (eski uçan harf kapsüllerinin yerine): yerde duran
## askeri bir sandık. Üstünde içindeki silah modülünün hologramı titrer.
## Vurulup kırılınca modül fırlar (silah_kutusu.gd); aynı silahı yeniden
## almak silahı güçlendirir (seviye 2, 3).
##
## Yakınında düşmanlar varken KİLİTLİDİR (kırmızı ışık, mermi işlemez):
## çevresindeki düşmanlar temizlenince kilit açılır (yeşil).
## Bölüm dosyasındaki 1-9, 0 kapsül işaretleri bu sandıkları koyar
## (attrs bit 0-3: içindeki modül, bkz. SilahIkon.KUTU). İşaret havadaysa
## sandık altındaki zemine iner; nehirde suyun üstünde yüzer; altında zemin
## yoksa bir balona asılı durur.
extends Dusman

const BEKCI_MENZIL := 170.0
const BEKCI_SURE := 60               # doğduktan sonra bu kadar kare yeni bekçi aranır

var tur_no := 0
var _bekciler: Array = []
var _kilitli := false
var _t := 0
var _durus := "yer"                  # yer, su, balon
var _y0 := 0.0


func kur() -> void:
	tur_no = attrs & 0x0f
	puan = 300
	can.kur(3)
	# hologram da vurulur: ayakta ateş edince de kırılsın
	kutular(0, Rect2(-12, -40, 24, 42), Rect2(-1, -1, 2, 2))
	govde_kutu.monitorable = false
	anahtar = "-"
	# yere in / suya otur / balona asıl
	var y: float = dunya.fizik.zemin_y(global_position.x, global_position.y)
	if y < INF and y - global_position.y < 220.0:
		global_position.y = y
	elif dunya.nehir and dunya.nehir.su_var(global_position.x):
		_durus = "su"
		global_position.y = dunya.nehir.y + 2.0
	else:
		_durus = "balon"
	_y0 = global_position.y
	_bekci_ara()


func _bekci_ara() -> void:
	for e in get_tree().get_nodes_in_group("hedef"):
		if e == self or not (e is Dusman) or e.patron or e in _bekciler:
			continue
		if e.tur in ["ikmal", "flying_capsule", "weapon_item"] or e.can.zirhli:
			continue
		if e.global_position.distance_to(global_position) < BEKCI_MENZIL:
			_bekciler.append(e)
	_kilit_tazele()


func _kilit_tazele() -> void:
	_bekciler = _bekciler.filter(func(e): return is_instance_valid(e) and not e.olu)
	var k := not _bekciler.is_empty()
	if k != _kilitli:
		_kilitli = k
		can.zirhli = k
		if not k and _t > 0:
			dunya.ses("door")
			dunya.yazi("AÇILDI", global_position + Vector2(0, -30), Color("8ae060"))


func davran(_delta: float) -> void:
	_t += 1
	if _t <= BEKCI_SURE and _t % 10 == 0:
		_bekci_ara()
	else:
		_kilit_tazele()
	match _durus:
		"su":
			global_position.y = _y0 + sin(_t * 0.07) * 1.5
		"balon":
			global_position.y = _y0 + sin(_t * 0.05) * 3.0
	queue_redraw()


func oldu() -> void:
	# kırıldı: modül fırlar, tahta ve metal parçaları saçılır
	dunya.dogur("weapon_item", global_position + Vector2(0, -12), tur_no)
	Skor.olay("sandik")
	Parcacik.kivilcim(global_position + Vector2(0, -8), Vector2.UP, 10, Color(0.75, 0.7, 0.5))
	dunya.patlama(global_position + Vector2(0, -8), false)
	dunya.ses("door")
	queue_free()




func _draw() -> void:
	var bilgi: Array = SilahIkon.KUTU.get(tur_no, ["normal", Color.WHITE])
	var renk: Color = bilgi[1]
	var parla := 1.6 if _parla > 0 else 1.0
	if _durus == "balon":
		var by := -40.0 + sin(_t * 0.05) * 1.0
		draw_line(Vector2(-6, -16), Vector2(0, by + 8), Color(0.2, 0.18, 0.15), 1.0)
		draw_line(Vector2(6, -16), Vector2(0, by + 8), Color(0.2, 0.18, 0.15), 1.0)
		draw_circle(Vector2(0, by), 9.0, Color(0.08, 0.06, 0.1))
		draw_circle(Vector2(0, by), 8.0, Color(0.78, 0.22, 0.18))
		draw_circle(Vector2(-3, by - 3), 2.5, Color(1.0, 0.6, 0.5))
	# sandık: koyu çerçeve, yeşil metal gövde, sarı-siyah şerit, cıvatalar
	var g := Rect2(-11, -15, 22, 15)
	draw_rect(g.grow(1), Color(0.05, 0.04, 0.06))
	draw_rect(g, Color(0.27, 0.32, 0.18) * parla)
	draw_rect(Rect2(-11, -15, 22, 3), Color(0.42, 0.48, 0.28) * parla)
	draw_rect(Rect2(-11, -3, 22, 3), Color(0.17, 0.2, 0.11))
	for x in range(-11, 11, 4):
		draw_rect(Rect2(x, -9, 2, 3), Color(0.95, 0.78, 0.2))
		draw_rect(Rect2(x + 2, -9, 2, 3), Color(0.1, 0.08, 0.06))
	draw_rect(Rect2(-12, -12, 1, 6), Color(0.6, 0.62, 0.66))
	draw_rect(Rect2(11, -12, 1, 6), Color(0.6, 0.62, 0.66))
	for p in [Vector2(-9, -13), Vector2(8, -13), Vector2(-9, -2), Vector2(8, -2)]:
		draw_rect(Rect2(p, Vector2(1, 1)), Color(0.75, 0.78, 0.6))
	# kilit ışığı
	var isik := Color(1.0, 0.25, 0.2) if _kilitli else Color(0.35, 1.0, 0.45)
	if not _kilitli or Erisim.bit(_t, 3) == 0:
		draw_rect(Rect2(-2, -14, 4, 2), isik)
	# içindeki modülün hologramı (titreyerek)
	if (_t >> 2) % 7 != 0:
		var hy := -30.0 + sin(_t * 0.09) * 1.5
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -15), Vector2(3, -15), Vector2(10, hy + 6), Vector2(-10, hy + 6)]),
			Color(renk, 0.22))
		draw_circle(Vector2(0, hy), 8.0, Color(0.03, 0.02, 0.06, 0.6))
		draw_arc(Vector2(0, hy), 8.0, 0, TAU, 16, Color(renk, 0.8), 1.0)
		SilahIkon.ciz(self, bilgi[0], Vector2(-4.5, hy - 4.5), renk.lightened(0.2), 1.0, false)
	if _kilitli:
		Gosterge.Mini.yaz(self, "-", Vector2(-2, -24), Color(1.0, 0.3, 0.25), 1, false)


func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < -16.0 or s.y >= 280.0 or s.y < -90.0
