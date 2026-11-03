## v2.0: the helper drone (the D capsule). It flies just behind the
## player's shoulder and fires a shot of its own every time the player
## fires, in the same direction. Lost when the player loses a life.
class_name YardimciDron
extends Node2D

var level
var oyuncu
var pos := Vector2()
var t := 0
var sprite: Sprite2D
var gidiyor := false


func kur(lv, p) -> void:
	level = lv
	oyuncu = p
	pos = p.pos + Vector2(0, -40)
	sprite = Sprites.make_sprite()
	add_child(sprite)
	level.actors.add_child(self)
	level.sound("power_up")


func _physics_process(_delta: float) -> void:
	if level == null or not is_instance_valid(level) or level.paused:
		return
	t += 1
	if gidiyor:
		# flies away up when the player is gone
		pos += Vector2(1.5, -2.5)
		modulate.a = maxf(0.0, modulate.a - 0.03)
		if modulate.a <= 0.0:
			queue_free()
	elif oyuncu and is_instance_valid(oyuncu):
		var arka := 1.0 if oyuncu.facing_left else -1.0
		var hedef: Vector2 = oyuncu.pos + Vector2(arka * 18.0, -26.0 + sin(t * 0.08) * 3.0)
		pos = pos.lerp(hedef, 0.12)
	position = pos.floor()
	Sprites.show(sprite, "yardimci_%d" % ((t >> 2) & 1), oyuncu != null and oyuncu.facing_left)


## Fires along the player's aim.
func ates() -> void:
	if gidiyor or level == null or level.player_bullet_count(oyuncu) > 12:
		return
	level.spawn_player_bullet(oyuncu, 0, false, pos + Vector2(0, 2), Player.Weapon.REGULAR)


func git() -> void:
	gidiyor = true
