## Enemy bullet: muzzle flash for 4 frames, then flies with a
## palette that cycles every 4 frames until it hits the background.
class_name EnemyBullet
extends Enemy

var bullet_sprite := 0x31   # 0x31 red, 0x32 silver
var source := ""            # who fired it (test log)

## v4.0: speed multipliers of the speed classes 0..4 (1.0 = about 1 px/frame)
const HIZ_KAT := [0.5, 0.75, 1.0, 1.25, 1.5]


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
	# v4.0: the angle snapped to 15 degree steps, then plain trigonometry
	var ang := snappedf(rad_to_deg(atan2(absf(d.y), absf(d.x))), 15.0)
	var k: float = HIZ_KAT[clampi(speed_code, 0, HIZ_KAT.size() - 1)]
	var v := Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang))) * k
	return Vector2(v.x * signf(d.x if d.x != 0 else 1.0), v.y * signf(d.y if d.y != 0 else 1.0))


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
