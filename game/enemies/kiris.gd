## Signal gantry over the track (v2.0, level 8 "K"): when you come near the
## marker a red "!" blinks at the right edge of the screen, then a low steel
## gantry sweeps past from the right at head height. Lie down (hold down)
## under it. Can't be destroyed.
extends Enemy

const UYAR := 56
const HIZ := 5.0

var t := 0
var floor_y := 0.0
var isaret: Yazi
var dikme: ColorRect


func init() -> void:
	hp = 0xff
	bullets_pass = true
	no_player_hit = true
	snap_to_ground(0)
	floor_y = floorf((pos.y + 15.0) / 16.0) * 16.0
	isaret = Yazi.new()
	isaret.text = "!"
	isaret.boyut = Yazi.BUYUK
	isaret.color = Color("ff4a3a")
	isaret.top_level = true
	isaret.visible = false
	add_child(isaret)
	dikme = ColorRect.new()
	dikme.color = Color(0.17, 0.18, 0.23)
	dikme.top_level = true
	dikme.visible = false
	add_child(dikme)
	visible = true


func _check_offscreen() -> void:
	if routine == 2 and screen().x < -60:
		remove()


func routine_step() -> void:
	match routine:
		0:   # waiting for the player
			var p = closest_player()
			if p and pos.x - p.pos.x < 230:
				routine = 1
				t = UYAR
				level.sound("warning")
		1:   # warning at the right edge
			t -= 1
			isaret.visible = (t >> 3) & 1 == 0
			isaret.position = Vector2(level.cam.x + Level.VIEW.x - 22, floor_y - 44)
			if t <= 0:
				isaret.visible = false
				routine = 2
				pos = Vector2(level.cam.x + Level.VIEW.x + 30, floor_y - 25)
				no_player_hit = false
				level.sound("dash")
		2:   # sweeping past
			pos.x -= HIZ
	sprite.visible = routine == 2
	dikme.visible = routine == 2
	if routine == 2:
		dikme.position = Vector2(pos.x - 4, level.cam.y - 4)
		dikme.size = Vector2(8, pos.y - 8 - level.cam.y + 4)


## Everything above 15 px over the floor.
func touches_player(p) -> bool:
	if routine != 2:
		return false
	var r := Rect2(pos.x - 22, level.cam.y - 10, 44, floor_y - 15.0 - level.cam.y + 10)
	return r.intersects(AraPatron.oyuncu_kutusu(p))


func cause_name() -> String:
	return "kiris"


func draw_sprite() -> void:
	if routine == 2:
		Sprites.show(sprite, "kiris_%d" % ((level.frame >> 3) & 1))
