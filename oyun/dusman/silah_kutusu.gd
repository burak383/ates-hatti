## Silah kutusu: kapsülden fırlar, yere düşer, yanıp söner; oyuncu değince
## alır. attrs: 0 H (hızlı), 1 Y (yayılım), 2 L, 3 A (alev), 4 hızlı ateş,
## 5 kalkan, 6 şahin (ekrandaki bütün düşmanlar), 7 G, 8 R, 9 D (yardımcı dron),
## v5.4: 10 Z (zincir şimşek), 11 B (sekmeli bomba)
extends Dusman

const YENI := {7: "G", 8: "R", 9: "D"}
const SILAH := {0: Silahlar.HIZLI, 1: Silahlar.YAYILIM, 2: Silahlar.LAZER, 3: Silahlar.ALEV,
	7: Silahlar.GUDUMLU, 8: Silahlar.ROKET, 10: Silahlar.SIMSEK, 11: Silahlar.SEKME}
## v5.4: çizimi olmayan yeni kutular kendi harfleriyle çizilir
const CIZILEN := {10: ["Z", Color("8af0ff")], 11: ["B", Color("ffd860")]}

var _yerde := false
var _omur := 8.0
var _toplama: Area2D


func kur() -> void:
	puan = 0
	can.zirhli = true
	velocity = Vector2(0, -225)
	_toplama = Kutular.alan(Rect2(-8, -8, 16, 16), Katman.TOPLANIR, [])
	_toplama.set_meta("toplanir", self)
	add_child(_toplama)


func davran(delta: float) -> void:
	var t := attrs & 0x0f
	var k: int = (dunya.frame >> 1) & 3
	if CIZILEN.has(t):
		anahtar = "-"
		queue_redraw()
	elif YENI.has(t):
		anahtar = "silah_%s_%d" % [YENI[t], k]
	else:
		kod = 0x08 + t
		kod_attr = k
	if not _yerde:
		position += velocity * delta
		if global_position.y - dunya.cam.y >= 8.0:
			if velocity.y < 0.0:
				var c: int = dunya.fizik.kod_px(global_position + Vector2(0, -8))
				_yerde = c >= 2 and c <= 4
			else:
				var y: float = dunya.fizik.zemin_y(global_position.x, global_position.y)
				if y < INF and global_position.y + 8.0 >= y and global_position.y + 8.0 - y < 12.0:
					global_position.y = y - 8.0
					_yerde = true
		if _yerde:
			velocity = Vector2.ZERO
		else:
			velocity.y += 342.0 * delta
	_omur -= delta
	if _omur <= 0.0:
		queue_free()


func al(o) -> void:
	if olu:
		return
	olu = true
	var t := attrs & 0x0f
	if SILAH.has(t):
		o.silah_al(SILAH[t])
	elif t == 4:
		o.silah_al(-1)
	elif t == 5:
		o.kalkan = 1024.0 / 60.0
	elif t == 9:
		o.dron_al()
	elif t == 6:
		for e in get_tree().get_nodes_in_group("dusman"):
			if e != self and not e.patron and e.has_method("vur") and not e.can.zirhli:
				e.can.vur(99)
	dunya.puan_ekle(1000)
	dunya.ses("power_up")
	queue_free()


func _draw() -> void:
	var t := attrs & 0x0f
	if not CIZILEN.has(t):
		return
	var renk: Color = CIZILEN[t][1]
	var parla: float = 0.25 * (1 + ((dunya.frame >> 2) & 1)) if dunya else 0.0
	# metal çerçeveli kutu, ortasında harf
	draw_rect(Rect2(-9, -7, 18, 14), Color(0.05, 0.04, 0.08))
	draw_rect(Rect2(-8, -6, 16, 12), Color(0.36, 0.38, 0.46))
	draw_rect(Rect2(-8, -6, 16, 3), Color(0.62, 0.66, 0.76))
	draw_rect(Rect2(-6, -3, 12, 8), renk.darkened(0.55))
	draw_rect(Rect2(-6, -3, 12, 8), Color(renk, parla), true)
	Gosterge.Mini.yaz(self, CIZILEN[t][0], Vector2(-2, -2), renk.lightened(0.3), 1)
