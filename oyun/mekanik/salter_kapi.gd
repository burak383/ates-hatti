## 12.51: ŞALTERLİ KAPI. Bölüm başlığı "kapi: 60:12:4>55:6": 60. sütunda 12. satırdan aşağı 4 karo çelik kapı, şalteri 55. sütunda
## 6. satırdaki zeminin üstünde. Oyuncu şaltere gelince ya da vurunca kapı bir kez açılır ve açık kalır.
## Kapalıyken ızgarada katı görünür (düşmanlar, iniş ve kamera hesabı için); test botu önce şaltere gider.
class_name SalterKapi
extends StaticBody2D

const ACILIS := 34
var dunya
var hucre := Rect2i()
var salter := Vector2.ZERO        # şalterin ayak noktası
var acik := false
var _t := 0


func kur(d, tanim: String) -> void:
	dunya = d
	add_to_group("salter_kapi")
	var a := tanim.get_slice(">", 0).split(":")
	var b := tanim.get_slice(">", 1).split(":")
	hucre = Rect2i(int(a[0]), int(a[1]), 1, int(a[2]))
	salter = Vector2(int(b[0]) * 16 + 8, d.fizik.zemin_y(int(b[0]) * 16 + 8, int(b[1]) * 16))
	position = Vector2(hucre.position) * 16.0 + Vector2(0, FizikKurucu.YUZEY)
	collision_layer = Katman.bit(Katman.ZEMIN)
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(hucre.size) * 16.0
	cs.shape = r
	cs.position = r.size / 2.0
	add_child(cs)
	_izgara(2)
	var ciz := Node2D.new()
	ciz.draw.connect(_ciz.bind(ciz))
	add_child(ciz)
	ciz.name = "Ciz"


func _izgara(k: int) -> void:
	for y in hucre.size.y:
		var i: int = (hucre.position.y + y) * dunya.gw + hucre.position.x
		if i >= 0 and i < dunya.fizik.izgara.size():
			dunya.fizik.izgara[i] = k


func ac() -> void:
	if acik:
		return
	acik = true
	_izgara(0)
	collision_layer = 0
	dunya.gecit_sayisi += 100          # yollar değişti (test botu haritasını yeniler)
	dunya.ses("door")
	dunya.ses("checkpoint")
	dunya.salla(8 / 60.0)
	if dunya.hud:
		dunya.hud.not_goster("KAPI AÇILDI")
	HDIsik.parla(salter + Vector2(0, -14), Color(0.4, 1.0, 0.6), 1.4, 20, 1.2)
	Parcacik.kivilcim(position + Vector2(8, hucre.size.y * 16.0), Vector2.UP, 12, Color(1.0, 0.8, 0.4))


func _physics_process(_delta: float) -> void:
	if acik:
		if _t < ACILIS:
			_t += 1
			$Ciz.queue_redraw()
		return
	if dunya.frame % 6 == 0 and absf(dunya.cam.x + Dunya.VIEW.x * 0.5 - position.x) < 640.0:
		$Ciz.queue_redraw()
	for o in dunya.oyuncular:
		if o.canli() and absf(o.global_position.x - salter.x) < 11.0 and absf(o.global_position.y - salter.y) < 14.0:
			ac()
			return
	for no in [1, 2]:
		for m in get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % no):
			if m.visible and Rect2(salter + Vector2(-9, -26), Vector2(18, 26)).has_point(m.global_position):
				dunya.kivilcim(m.global_position)
				ac()
				return


func _ciz(c: Node2D) -> void:
	var boy := hucre.size.y * 16.0
	var kalan := boy * (1.0 - smoothstep(0.0, 1.0, float(_t) / ACILIS))
	var renk := Color("4dff9a") if acik else Color("ff5a3c")
	# yuva ve yukarı kayan kanat
	CizHD.levha(c, Rect2(-3, -5, 22, 7), Color("6f7b96"), Color("343c54"), 1.4)
	if kalan > 1.0:
		CizHD.levha(c, Rect2(1, 0, 14, kalan), Color("8b97b4"), Color("434c68"), 1.0)
		CizHD.levha(c, Rect2(3.6, 2, 3.2, kalan - 4.0), Color("59647f"), Color("363e57"), 0.8, Color.TRANSPARENT, 0.0)
		CizHD.levha(c, Rect2(9.2, 2, 3.2, kalan - 4.0), Color("59647f"), Color("363e57"), 0.8, Color.TRANSPARENT, 0.0)
		for i in int(kalan / 16.0):
			var y := kalan - 10.0 - i * 16.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(2, y + 5), Vector2(8, y), Vector2(14, y + 5), Vector2(14, y + 8), Vector2(8, y + 3), Vector2(2, y + 8)]), Color("f0b53a"))
	CizHD.pul(c, Vector2(8, -1.5), 2.0, renk)
	# şalter: ayak, kutu, kol, lamba; kapıya giden kablo
	var s := salter - position
	c.draw_dashed_line(s + Vector2(0, -9), Vector2(8, -3), Color(renk, 0.32), 0.9, 3.0, true, true)
	CizHD.levha(c, Rect2(s + Vector2(-7, -4), Vector2(14, 4)), Color("6f7b96"), Color("343c54"), 1.0)
	CizHD.levha(c, Rect2(s + Vector2(-5, -17), Vector2(10, 14)), Color("7a86a3"), Color("3c4560"), 1.6)
	var uc := s + Vector2(0, -10) + Vector2.from_angle(-0.7 if acik else -PI + 0.7) * 9.0
	CizHD.isik(c, s + Vector2(0, -10), uc, Color("d9dfec"), 1.8)
	CizHD.pul(c, uc, 2.3, renk)
	var nabiz := 1.0 if Erisim.sakin() or acik else 0.75 + 0.25 * sin(dunya.frame * 0.1)
	CizHD.bulut(c, s + Vector2(0, -21), 11.0, Color(renk, 0.4 * nabiz))
	CizHD.pul(c, s + Vector2(0, -20), 2.6, renk)
	if not acik:      # yukarıda süzülen ok: buraya gel
		var y := -31.0 + (0.0 if Erisim.sakin() else sin(dunya.frame * 0.09) * 2.0)
		c.draw_colored_polygon(PackedVector2Array([s + Vector2(-4, y), s + Vector2(4, y), s + Vector2(0, y + 5)]), Color("ffe58b"))
