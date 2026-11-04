## v3.6: a platform that slides sideways ("]" in the level file): 3 cells
## wide, it travels `attrs` cells to the right (0 = 6) and back, waiting a
## moment at each end. Put "]" in the leftmost cell where it starts.
extends HareketliPlatform

const HIZ := 0.75
const BEKLE := 40

var sol := 0.0
var sag := 0.0
var yon := 1.0
var bekle := 30


func kur() -> void:
	var n := attrs if attrs > 0 else 6
	sol = pos.x
	sag = pos.x + n * 16.0
	var s := Sprite2D.new()
	s.texture = load("res://assets/v36/mekanik/asansor.png")
	s.centered = false
	add_child(s)
	resim = s


func _check_offscreen() -> void:
	if screen().x + genis + (sag - sol) < -96:
		remove()


func routine_step() -> void:
	var yeni := pos
	if bekle > 0:
		bekle -= 1
		if bekle == 0:
			ses("lift")         # v3.7: the motor winds up
	else:
		yeni.x += HIZ * yon
		if yeni.x >= sag:
			yeni.x = sag
			yon = -1.0
			bekle = BEKLE
			ses("lift_stop")
		elif yeni.x <= sol:
			yeni.x = sol
			yon = 1.0
			bekle = BEKLE
			ses("lift_stop")
	tasi(yeni)
