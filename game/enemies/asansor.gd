## v3.6: a lift ("[" in the level file): a 3-cell platform hanging on two
## cables. It waits at the bottom, rises `attrs` cells (0 = 6), waits at
## the top and comes back down. Put "[" where it waits at the bottom (in the
## leftmost of its 3 cells), with open space above it for the ride.
extends HareketliPlatform

const HIZ := 0.75
const BEKLE := 70

var alt := 0.0
var tepe := 0.0
var yon := -1.0
var bekle := 40
var kablo: Node2D


class Kablo extends Node2D:
	var tepe := 0.0        # relative to the platform
	var genis := 48.0

	func _draw() -> void:
		for x in [6.0, genis - 7.0]:
			draw_rect(Rect2(x - 1, tepe, 3, -tepe), Color(0.05, 0.04, 0.08))
			draw_rect(Rect2(x, tepe, 1, -tepe), Color(0.55, 0.58, 0.68))
		# the pulley housing at the top of the shaft
		draw_rect(Rect2(0, tepe - 8, genis, 8), Color(0.08, 0.06, 0.12))
		draw_rect(Rect2(1, tepe - 7, genis - 2, 6), Color(0.3, 0.32, 0.45))
		draw_rect(Rect2(1, tepe - 7, genis - 2, 1), Color(0.6, 0.64, 0.78))
		for x in [6.0, genis - 7.0]:
			draw_rect(Rect2(x - 2, tepe - 5, 5, 4), Color(0.85, 0.6, 0.25))


func kur() -> void:
	var n := attrs if attrs > 0 else 6
	alt = pos.y
	tepe = pos.y - n * 16.0
	kablo = Kablo.new()
	kablo.genis = genis
	add_child(kablo)
	var s := Sprite2D.new()
	s.texture = load("res://assets/v36/mekanik/asansor.png")
	s.centered = false
	add_child(s)
	resim = s


func routine_step() -> void:
	var yeni := pos
	if bekle > 0:
		bekle -= 1
		if bekle == 0:
			ses("lift")         # v3.7: the motor winds up
	else:
		yeni.y += HIZ * yon
		if yeni.y <= tepe:
			yeni.y = tepe
			yon = 1.0
			bekle = BEKLE
			ses("lift_stop")
		elif yeni.y >= alt:
			yeni.y = alt
			yon = -1.0
			bekle = BEKLE
			ses("lift_stop")
	tasi(yeni)
	kablo.tepe = tepe - pos.y - 2.0
	kablo.queue_redraw()
