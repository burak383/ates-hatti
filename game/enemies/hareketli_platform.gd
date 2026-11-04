## v3.6: things the player can stand on that are not part of the ground:
## lifts ("[" asansor), moving platforms ("]" yatay_platform) and conveyor
## belts ("<" ">" bant). Each registers itself in level.platformlar; the
## player lands on its top (player.gd _check_landing) and is carried by its
## movement this frame (dx, dy) or pushed along (itme, conveyors).
## Bullets pass, it never hurts, it can't be destroyed.
class_name HareketliPlatform
extends Enemy

var genis := 48.0       # width in pixels
var ust := 0.0          # y of the walkable top
var dx := 0.0           # how far it moved in the last frame
var dy := 0.0
var itme := 0.0         # conveyor push (px per frame, + = right)
var resim: Node2D


func init() -> void:
	hp = 0xff
	bullets_pass = true
	no_player_hit = true
	score = 0
	# the cell the marker is in; the walkable top is 6 px into it (like the
	# ground's surface)
	var cx := floorf(pos.x / 16.0)
	var cy := floorf(pos.y / 16.0)
	pos = Vector2(cx * 16.0, cy * 16.0 + 6.0)
	ust = pos.y
	level.platformlar.append(self)
	kur()


## Sets up the platform's own pictures and route.
func kur() -> void:
	pass


func remove() -> void:
	super.remove()
	level.platformlar.erase(self)


func _check_offscreen() -> void:
	# only when it has scrolled off far to the left (lifts in a tall shaft
	# must not vanish while the camera follows the player up or down)
	if screen().x + genis < -96:
		remove()


func ustunde_mi(x: float, ayak_y: float, vy: float) -> bool:
	return vy >= 0.0 and x >= pos.x - 3.0 and x <= pos.x + genis + 3.0 \
		and ayak_y >= ust - 4.0 and ayak_y <= ust + 9.0


func tasi(yeni: Vector2) -> void:
	dx = yeni.x - pos.x
	dy = yeni.y - pos.y
	pos = yeni
	ust = pos.y


func draw_sprite() -> void:
	sprite.visible = false


## v3.7: a sound, only while the platform is on screen.
func ses(ad: String) -> void:
	var s := screen()
	if s.x > -genis and s.x < Level.VIEW.x + 16 and s.y > -32 and s.y < Level.VIEW.y + 32:
		level.sound(ad)


func kind() -> String:
	return "platform"
