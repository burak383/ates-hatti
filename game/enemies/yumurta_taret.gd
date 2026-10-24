## Egg turret ("E" in level files, v1.9; art: "Cyberpunk City 2" pack the
## player added). A white egg on three legs facing the player. Shut, its
## shell is armour: shots bounce off. Every few seconds it rises, opens a
## slot and fires three aimed shots, then shuts again - shoot it while it is
## open. 6 hits destroy it. Touching it does not hurt.
extends Enemy

const BEKLE := 120        # frames shut between bursts
const NAMLU := Vector2(-12, -36)   # gun slot, facing left (from the feet)

var sola := true
var t := 0
var evre := 0             # 0 shut, 1 opening, 2 open (firing), 3 shutting
var shots := 0
var kare := 0


func init() -> void:
	hp = 6
	score = 800
	box = Rect2(-15, -52, 30, 52)
	# a turret pod: walking past it is safe, its shots are not
	no_player_hit = true
	snap_to_ground(0)
	_yon()
	t = level.ilk_ates(50)


func _yon() -> void:
	var p = closest_player()
	sola = p == null or p.pos.x < pos.x


func routine_step() -> void:
	t -= 1
	match evre:
		0:
			kare = (level.frame >> 4) & 1
			if t <= 0 and screen().x < Level.VIEW.x - 20 and screen().x > 20:
				_yon()
				evre = 1
				t = 15
				level.sound("door")
		1:
			kare = 2 + mini(2, (15 - t) / 5)
			if t <= 0:
				evre = 2
				shots = 3
				t = 10
		2:
			kare = 5 if t > 4 else 4
			if t <= 0:
				if shots <= 0:
					evre = 3
					t = 12
					return
				var m := pos + Vector2(NAMLU.x if sola else -NAMLU.x, NAMLU.y)
				fire_at_player(m, 1)
				shots -= 1
				t = 16
		3:
			kare = 4 - mini(2, (12 - t) / 4)
			if t <= 0:
				evre = 0
				t = level.ates_arasi(BEKLE)


func hit_by_bullet(b) -> bool:
	if bullets_pass or dying:
		return false
	if not box.has_point(b.pos - pos):
		return false
	if evre != 2:
		level.sound("hit")        # the shut shell is armour
		return true
	return super.hit_by_bullet(b)


func on_destroyed() -> void:
	circular_explosion = true
	level.spawn_explosion(pos + Vector2(0, -30), true)
	start_explosion()


func draw_sprite() -> void:
	if dying:
		super.draw_sprite()
		return
	Sprites.show(sprite, "yumurta_%d" % kare, not sola)
