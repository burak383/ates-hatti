## Enemy bullet: muzzle flash for 4 frames, then flies with a
## palette that cycles every 4 frames until it hits the background.
class_name EnemyBullet
extends Enemy

# (y, x) speed fractions for the 7 angles of a quadrant
var bullet_sprite := 0x31   # 0x31 red, 0x32 silver
var source := ""            # who fired it (test log)

const FRACT := [[0x00, 0xff], [0x42, 0xf7], [0x80, 0xdd], [0xb5, 0xb5], [0xdd, 0x80], [0xf7, 0x42], [0xff, 0x00]]


var glow: Sprite2D


func init() -> void:
	glow = Parlak.sprite()
	add_child(glow)
	# v3.0 HD-2D: a warm halo (it lights up the walls it passes)
	if HDIsik.hd():
		add_child(HDIsik.hale_sprite(Color(1.0, 0.35, 0.22, 0.7), 20.0))
	coll = 1
	bullets_pass = true
	sprite_attr = 0x02
	sprite_code = 0x02   # muzzle flash
	delay = 4
	routine = 1


## Velocity toward the target in 15 degree steps at about 1 px/frame,
## scaled by the speed class (0.5x .. 1.5x).
static func aimed_velocity(from: Vector2, target: Vector2, speed_code: int) -> Vector2:
	var d := target - from
	var ang := rad_to_deg(atan2(absf(d.y), absf(d.x)))
	var step := clampi(roundi(ang / 15.0), 0, 6)
	var fy := _adjust(FRACT[step][0], speed_code)
	var fx := _adjust(FRACT[step][1], speed_code)
	return Vector2(fx * signf(d.x if d.x != 0 else 1.0), fy * signf(d.y if d.y != 0 else 1.0))


static func _adjust(f: int, code: int) -> float:
	var v := f
	match code:
		0: v = f >> 1
		1:
			var h := f >> 1
			v = h + (h >> 1)
		3: v = f + (f >> 2)
		4: v = f + (f >> 1)
	return v / 256.0


func routine_step() -> void:
	if routine == 1:
		delay -= 1
		if delay <= 0:
			sprite_code = bullet_sprite
			routine = 2
		return
	delay += 1
	sprite_attr = (delay >> 2) & 3
	apply_velocity()
	var code := bg_code(-8)
	if code >= 6 and not level.incline_bullet_collision:
		code = 0
	if code >= 2:
		remove()


func draw_sprite() -> void:
	if routine == 2 and Parlak.ac():
		sprite.visible = false
		Parlak.goster(glow, "dusman_gumus" if bullet_sprite == 0x32 else "dusman")
		glow.scale = Vector2.ONE * (1.0 + 0.12 * sin(delay * 0.6))
		return
	glow.visible = false
	super.draw_sprite()


func cause_name() -> String:
	return "mermi:" + (source if source != "" else "?")
