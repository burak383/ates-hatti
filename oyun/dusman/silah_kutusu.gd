## Silah kutusu: kapsülden fırlar, yere düşer, yanıp söner; oyuncu değince
## alır. attrs: 0 H (hızlı), 1 Y (yayılım), 2 L, 3 A (alev), 4 hızlı ateş,
## 5 kalkan, 6 şahin (ekrandaki bütün düşmanlar), 7 G, 8 R, 9 D (yardımcı dron),
## v5.4: 10 Z (zincir şimşek), 11 B (sekmeli bomba)
extends Dusman

const SILAH := {0: Silahlar.HIZLI, 1: Silahlar.YAYILIM, 2: Silahlar.LAZER, 3: Silahlar.ALEV,
	7: Silahlar.GUDUMLU, 8: Silahlar.ROKET, 10: Silahlar.SIMSEK, 11: Silahlar.SEKME}

const KALKAN_ADIM := 12             # v5.43: kalkan küresi kare başına fizik karesi (döngü 48 kare)

var _yerde := false
var _omur := 8.0
var _toplama: Area2D


func kur() -> void:
	puan = 0
	can.zirhli = true
	velocity = Vector2(0, -225)
	_toplama = Kutular.alan(Rect2(-11, -11, 22, 22), Katman.TOPLANIR, [])
	_toplama.set_meta("toplanir", self)
	add_child(_toplama)


func davran(delta: float) -> void:
	anahtar = "-"
	queue_redraw()
	if not _yerde:
		position += velocity * delta
		if global_position.y - dunya.cam.y >= 8.0:
			if velocity.y < 0.0:
				var c: int = dunya.fizik.kod_px(global_position + Vector2(0, -8))
				_yerde = c >= 2 and c <= 4
			else:
				var y: float = dunya.fizik.zemin_y(global_position.x, global_position.y)
				if y < INF and global_position.y + 10.0 >= y and global_position.y + 10.0 - y < 12.0:
					global_position.y = y - 10.0
					_yerde = true
				elif dunya.nehir and dunya.nehir.su_var(global_position.x) and global_position.y >= dunya.nehir.y - 30.0:
					# v5.3 nehirde: suyun üstünde güverte hizasında süzülür
					global_position.y = dunya.nehir.y - 30.0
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


## v5.4: silah modülü: süzülen altıgen bir çip, içinde silahın simgesi
## (eski harfli kapsül simgeleri yerine). Son saniyelerde yanıp söner.
func _draw() -> void:
	var t := attrs & 0x0f
	var bilgi: Array = SilahIkon.KUTU.get(t, ["normal", Color.WHITE])
	var renk: Color = bilgi[1]
	if _omur < 2.0 and (int(_omur * 10.0) & 1) == 0:
		return
	var f := float(dunya.frame) if dunya else 0.0
	var yuk := sin(f * 0.08) * 1.5 if _yerde else 0.0
	var o := Vector2(0, yuk)
	# ışık halkası
	draw_circle(o, 13.0 + sin(f * 0.15), Color(renk, 0.12))
	# v5.43: kalkan kutusu (tür 5) kullanıcının mavi kalkan küresi (4 kareli parıltı döngüsü; yavaş,
	# parlak kare yalnız döngünün bir bölümünde: saniyede 3 flaştan az)
	if Ayar.evren != 64 and t == 5 and Sprites.has("esya_kalkan_0"):
		var kk := (int(f) / KALKAN_ADIM) % 4
		Sprites.ust_ciz(self, "esya_kalkan_%d" % kk, o)
		return
	# v5.42: kullanıcının silah kapsülü (kapsul_0..7, dönen halkalı); içindeki silah simgesi (SilahIkon)
	# kapsülün camının ortasına çizilir. Kare yoksa eski altıgen çip.
	if SilahKapsul.ciz(self, t, o, f):
		return
	# altıgen çerçeve
	var pts := PackedVector2Array()
	for k in 6:
		pts.append(o + Vector2.from_angle(PI / 6.0 + k * PI / 3.0) * 11.0)
	draw_colored_polygon(pts, Color(0.06, 0.05, 0.1))
	var ic := PackedVector2Array()
	for k in 6:
		ic.append(o + Vector2.from_angle(PI / 6.0 + k * PI / 3.0) * 9.5)
	draw_colored_polygon(ic, renk.darkened(0.7))
	pts.append(pts[0])
	draw_polyline(pts, renk.lightened(0.2), 1.0)
	# dönen parıltı
	var a := f * 0.12
	draw_line(o + Vector2.from_angle(a) * 9.0, o + Vector2.from_angle(a) * 12.0, Color(1, 1, 1, 0.8), 1.0)
	SilahIkon.ciz(self, bilgi[0], o + Vector2(-4.5, -4.5), renk, 1.0)
