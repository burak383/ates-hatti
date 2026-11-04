## v3.6: a hydraulic press ("}" in the level file): hangs from the ceiling
## (put "}" in the cell right under it) and slams down to the floor below,
## again and again. It shakes and hisses before it falls - pass while it is
## up. Can't be destroyed. attrs: start delay in steps of half a second.
extends Enemy

const BEKLE := 96
const UYAR := 26
const DUS_HIZ := 7.0
const ALTTA := 28
const KALK_HIZ := 1.0

var tepe := 0.0           # y of the head's top while up
var dip := 0.0            # y of the head's top while down
var bas_y := 0.0
var evre := 0             # 0 waiting up, 1 warning, 2 falling, 3 down, 4 rising
var t := 0
var kolon: Sprite2D
var bas: Sprite2D
const BAS_H := 22.0


func init() -> void:
	hp = 0xff
	bullets_pass = true
	no_player_hit = true
	score = 0
	var cx := floorf(pos.x / 16.0)
	var cy := floorf(pos.y / 16.0)
	pos = Vector2(cx * 16.0 - 8.0, cy * 16.0)
	tepe = pos.y + 2.0
	# the floor below: the first cell with something solid under the press
	var y := cy + 1
	while y < cy + 14 and level.col_at(cx * 16 + 8, y * 16 + 8) == 0:
		y += 1
	dip = y * 16.0 + 6.0 - BAS_H
	bas_y = tepe
	t = 30 + attrs * 30
	kolon = Sprite2D.new()
	kolon.texture = load("res://assets/v36/mekanik/pres_kolon.png")
	kolon.centered = false
	kolon.region_enabled = true
	kolon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(kolon)
	bas = Sprite2D.new()
	bas.texture = load("res://assets/v36/mekanik/pres_bas.png")
	bas.centered = false
	add_child(bas)


func _check_offscreen() -> void:
	if screen().x < -64:
		remove()


func routine_step() -> void:
	t -= 1
	match evre:
		0:
			if t <= 0:
				evre = 1
				t = UYAR
				if screen().x > -32 and screen().x < Level.VIEW.x + 16:
					level.sound("charge")
		1:
			if t <= 0:
				evre = 2
		2:
			bas_y = minf(dip, bas_y + DUS_HIZ)
			if bas_y >= dip:
				evre = 3
				t = ALTTA
				if screen().x > -32 and screen().x < Level.VIEW.x + 16:
					level.sound("slam")
					level.shake = maxi(level.shake, 8)
					Parcacik.duman(Vector2(pos.x + 16, dip + BAS_H), 6)
					Parcacik.kivilcim(Vector2(pos.x + 16, dip + BAS_H), Vector2(0, -1), 5)
		3:
			if t <= 0:
				evre = 4
		4:
			bas_y = maxf(tepe, bas_y - KALK_HIZ)
			if bas_y <= tepe:
				evre = 0
				t = level.ates_arasi(BEKLE)


func touches_player(p) -> bool:
	if not (evre == 2 or (evre == 3 and t > ALTTA - 10)):
		return false
	var r := Rect2(pos.x + 3, bas_y, 26, BAS_H + 2)
	return r.intersects(AraPatron.oyuncu_kutusu(p))


func cause_name() -> String:
	return "pres"


func draw_sprite() -> void:
	sprite.visible = false
	var sallan := 1.0 if evre == 1 and (t >> 1) & 1 else 0.0
	var boy := maxf(0.0, bas_y - pos.y)
	kolon.position = Vector2(sallan, 0)
	kolon.region_rect = Rect2(0, 0, 32, boy)
	kolon.visible = boy > 0.5
	bas.position = Vector2(sallan, bas_y - pos.y)
