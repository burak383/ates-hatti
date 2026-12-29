## v3.0 (retro review G6): details over the armoured train's cars (theme
## "tren"), so they read as railway cars: ribs and a sliding door on boxcars,
## a hazard band and rivets on armoured cars, lit slit windows, the dark
## undercarriage and two bogies of spinning wheels under every car (sparks
## fly off them now and then in HD-2D). Pure decoration: collisions are the
## tiles' as before. Cars are found from the level's tiles: every run of solid
## columns in the bottom row of cars.
class_name TrenVagon
extends Node2D

const TEKER := preload("res://assets/tren/teker.png")

var level
var ALT := 0                    # the cars' bottom row
var _govde: Array[Node2D] = []
var vagonlar := []              # [x0, x1 (tiles), roof row]


func kur(lv) -> void:
	level = lv
	ALT = int(lv.gh) - 1
	name = "TrenVagon"
	var x := 0
	while x < level.gw:
		if level.col_at(x * 16 + 8, ALT * 16 + 8) == 0:
			x += 1
			continue
		var x0 := x
		while x < level.gw and level.col_at(x * 16 + 8, ALT * 16 + 8) != 0:
			x += 1
		var x1 := x - 1
		var ust := ALT
		for y in range(ALT, -1, -1):
			if level.col_at((x0 + x1) * 8 + 8, y * 16 + 8) == 0:
				break
			ust = y
		vagonlar.append([x0, x1, ust])
	for i in vagonlar.size():
		var v: Array = vagonlar[i]
		var g := Node2D.new()      # HD gövde bir kez çizilir; her karede yalnız tekerler yenilenir
		g.draw.connect(_vagon_hd.bind(g, i % 3, v[0] * 16.0, v[1] * 16.0 + 16.0, v[2] * 16.0, ALT * 16.0 + 16.0))
		g.show_behind_parent = true
		add_child(g)
		_govde.append(g)
		# lit windows of the armoured cars light the roofs in HD-2D
		if i % 3 == 2 and HDIsik.aktif:
			for wx in range(v[0] + 2, v[1] - 1, 4):
				HDIsik.aktif._sabit_ekle(Vector2(wx * 16 + 8, (v[2] + 2) * 16), Color(1.0, 0.7, 0.35), 0.6, 0.45)


func _physics_process(_delta: float) -> void:
	queue_redraw()
	for g in _govde:
		g.visible = HDIsik.hd()
	if HDIsik.hd() and level and level.frame % 9 == 0 and not vagonlar.is_empty():
		var v: Array = vagonlar[Parcacik.rng.randi() % vagonlar.size()]
		var tx := float(v[0] * 16 + 18) if Parcacik.rng.randf() < 0.5 else float(v[1] * 16 - 10)
		if absf(tx - level.cam.x - 213.0) < 240.0:
			Parcacik.kivilcim(Vector2(tx, ALT * 16 + 14), Vector2(-1, -0.3), 3, Color(1.0, 0.8, 0.45))


func _draw() -> void:
	if level == null:
		return
	var hd := HDIsik.hd()
	var sol: float = level.cam.x - 32.0
	var sag: float = level.cam.x + Level.VIEW.x + 32.0
	var f: int = (level.frame >> 1) & 3
	for i in vagonlar.size():
		var v: Array = vagonlar[i]
		var x0 := float(v[0] * 16)
		var x1 := float(v[1] * 16 + 16)
		if x1 < sol or x0 > sag:
			continue
		var ust := float(v[2] * 16)
		var alt := float(ALT * 16 + 16)
		var gov := alt - ust
		if hd:
			_teker_hd(x0, x1, alt)
			continue
		match i % 3:
			0:  # boxcar: ribs and a sliding door
				for x in range(int(x0) + 15, int(x1) - 4, 16):
					draw_rect(Rect2(x, ust + 6, 1, gov - 14), Color(0.07, 0.06, 0.1, 0.8))
				var dx := floorf((x0 + x1) / 2.0 / 16.0) * 16.0 - 16.0
				draw_rect(Rect2(dx, ust + 8, 32, gov - 18), Color(0.3, 0.3, 0.4, 0.55))
				draw_rect(Rect2(dx, ust + 8, 32, 1), Color(0.55, 0.56, 0.68))
				draw_rect(Rect2(dx + 28, ust + 8 + floorf((gov - 18) / 2.0), 2, 4), Color(0.75, 0.65, 0.4))
			1:  # armoured car: a hazard band and rivets
				var by := ust + floorf(gov / 2.0) - 3.0
				for x in range(int(x0), int(x1), 8):
					draw_rect(Rect2(x, by, 4, 4), Color(0.85, 0.66, 0.15))
					draw_rect(Rect2(x + 4, by, 4, 4), Color(0.1, 0.08, 0.1))
				for x in range(int(x0) + 6, int(x1) - 4, 12):
					draw_rect(Rect2(x, ust + 7, 1, 1), Color(0.6, 0.62, 0.75))
			2:  # crew car: lit slit windows
				for x in range(int(x0) + 24, int(x1) - 16, 64):
					draw_rect(Rect2(x, ust + 10, 18, 4), Color(0.08, 0.05, 0.08))
					draw_rect(Rect2(x + 1, ust + 11, 16, 2), Color(1.0, 0.72, 0.36))
		# undercarriage and bogies (the camera shows the cars down to their
		# bottom edge, so the wheels sit in the last row of the car)
		draw_rect(Rect2(x0, alt - 18, x1 - x0, 18), Color(0.05, 0.04, 0.07))
		draw_rect(Rect2(x0, alt - 19, x1 - x0, 1), Color(0.35, 0.34, 0.45))
		for bx in [x0 + 10.0, x1 - 42.0]:
			if x1 - x0 < 72.0 and bx != x0 + 10.0:
				continue
			draw_rect(Rect2(bx - 2, alt - 14, 36, 3), Color(0.16, 0.14, 0.2))
			for k in 2:
				draw_texture_rect_region(TEKER, Rect2(bx + k * 16, alt - 16, 16, 16), Rect2(f * 16, 0, 16, 16))


func _vagon_hd(c: Node2D, tur: int, x0: float, x1: float, ust: float, alt: float) -> void:
	var gov := alt - ust
	var koyu := Color(0.05, 0.05, 0.09)
	match tur:
		0:      # yük vagonu: kaburgalar ve sürgülü kapı
			for x in range(int(x0) + 15, int(x1) - 4, 16):
				c.draw_line(Vector2(x, ust + 6), Vector2(x, alt - 26), Color(koyu, 0.7), 1.0, true)
				c.draw_line(Vector2(x + 0.9, ust + 6), Vector2(x + 0.9, alt - 26), Color(1, 0.95, 0.85, 0.16), 0.6, true)
			var r := Rect2(floorf((x0 + x1) / 32.0) * 16.0 - 16.0, ust + 8, 32, gov - 18)
			CizHD.levha(c, r, Color(0.5, 0.42, 0.4, 0.62), Color(0.2, 0.16, 0.2, 0.7), 1.4, koyu, 0.7)
			CizHD.levha(c, r.grow(-3.0), Color(0.16, 0.13, 0.16, 0.45), Color(0.3, 0.26, 0.28, 0.45), 1.0, Color(koyu, 0.6), 0.4)
			CizHD.levha(c, Rect2(r.end.x - 4.6, r.get_center().y - 2.6, 1.8, 5.2), Color(1.0, 0.86, 0.5), Color(0.6, 0.45, 0.2), 0.9, koyu, 0.4)
		1:      # zırhlı vagon: ikaz kuşağı ve perçinler
			var by := ust + floorf(gov / 2.0) - 3.0
			CizHD.levha(c, Rect2(x0 + 1, by, x1 - x0 - 2, 5), Color(0.14, 0.12, 0.17), Color(0.08, 0.07, 0.1), 0.8, koyu, 0.5)
			for x in range(int(x0) + 3, int(x1) - 8, 8):
				CizHD.cokgen(c, PackedVector2Array([Vector2(x + 3, by + 0.6), Vector2(x + 6.4, by + 0.6), Vector2(x + 3.4, by + 4.4), Vector2(x, by + 4.4)]),
						Color(1.0, 0.82, 0.3), Color(0.78, 0.53, 0.1), koyu, 0.0)
			for x in range(int(x0) + 6, int(x1) - 4, 12):
				CizHD.pul(c, Vector2(x, ust + 7.5), 0.9, Color(0.66, 0.67, 0.78))
		2:      # asker vagonu: ışıklı pencereler
			for x in range(int(x0) + 24, int(x1) - 16, 64):
				CizHD.bulut(c, Vector2(x + 9, ust + 12), 14.0, Color(1.0, 0.66, 0.28, 0.22))
				CizHD.levha(c, Rect2(x, ust + 9.4, 18, 5.2), Color(1.0, 0.88, 0.58), Color(0.98, 0.6, 0.25), 1.6, koyu, 1.0)
				c.draw_line(Vector2(x + 9, ust + 9.8), Vector2(x + 9, ust + 14.2), koyu, 0.7, true)
	CizHD.levha(c, Rect2(x0, alt - 19, x1 - x0, 19), Color(0.13, 0.12, 0.18), Color(0.03, 0.03, 0.05), 1.0, koyu, 0.5)
	c.draw_line(Vector2(x0 + 1, alt - 18.6), Vector2(x1 - 1, alt - 18.6), Color(0.5, 0.49, 0.62), 0.7, true)


func _teker_hd(x0: float, x1: float, alt: float) -> void:
	var koyu := Color(0.05, 0.05, 0.09)
	for bx in [x0 + 10.0, x1 - 42.0]:
		if x1 - x0 < 72.0 and bx != x0 + 10.0:
			continue
		for k in 2:
			draw_set_transform(Vector2(bx + 8 + k * 16, alt - 8), level.frame * 0.4)
			draw_texture(Sprites.mekanik("teker"), Vector2(-8, -8), Color(1.6, 1.55, 1.5))
			draw_set_transform(Vector2.ZERO)
		CizHD.levha(self, Rect2(bx - 2, alt - 14.4, 36, 3.6), Color(0.38, 0.36, 0.47), Color(0.15, 0.14, 0.2), 1.6, koyu, 0.6)
		for k in 2:
			CizHD.pul(self, Vector2(bx + 8 + k * 16, alt - 12.6), 0.8, Color(0.7, 0.7, 0.8))
