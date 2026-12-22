## v3.6: draws the level's ladders ("|") and ropes (":"), in front of the
## walls and the ground, behind the player and the enemies.
class_name Merdivenler
extends Node2D

var merdiven: Texture2D
var ip: Texture2D
var level


func kur(lv) -> void:
	level = lv
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if Ayar.evren == 64 else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	merdiven = Sprites.mekanik("merdiven")
	ip = Sprites.mekanik("ip")
	queue_redraw()


func _draw() -> void:
	for c in level.tirmanma:
		var k: int = level.tirmanma[c]
		# 6 px lower, like the ground's walkable surface, so a ladder meets
		# the floor it stands on
		draw_texture(ip if k == 1 else merdiven, Vector2(c.x * 16, c.y * 16 + 6))
		# the top of a ladder sticks up to the platform it leads to
		if not level.tirmanma.has(Vector2i(c.x, c.y - 1)):
			draw_texture_rect_region(ip if k == 1 else merdiven, Rect2(c.x * 16, c.y * 16, 16, 6), Rect2(0, 10, 16, 6))
