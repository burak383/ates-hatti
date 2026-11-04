## v3.6: a conveyor belt ("<" or ">" in the level file, in place of the
## ground's top cells; the level tool makes one belt of a whole run). It
## pushes whoever stands on it: ">" to the right, "<" to the left.
## attrs: length in cells + 100 for "<".
extends HareketliPlatform

const ITME := 0.6

var parcalar: Array[Sprite2D] = []
var t := 0


func kur() -> void:
	var n := attrs % 100
	if n <= 0:
		n = 1
	genis = n * 16.0
	itme = -ITME if attrs >= 100 else ITME
	var tex: Texture2D = load("res://assets/v36/mekanik/bant.png")
	for i in n:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.region_enabled = true
		s.position = Vector2(i * 16, -1)
		add_child(s)
		parcalar.append(s)


func _check_offscreen() -> void:
	if screen().x + genis < -96:
		remove()


func routine_step() -> void:
	t += 1
	# v3.7: the rollers rattle under a player's feet
	if t % 20 == 0:
		for p in level.oyuncular:
			if p.platform == self and p.state == 2:
				ses("belt")
				break
	dx = 0.0
	dy = 0.0
	# the belt's 4 frames run forwards or backwards with the push
	var f := (t / 5) % 4
	if itme < 0:
		f = 3 - f
	var n := parcalar.size()
	for i in n:
		var col := 1 + (i % 2)
		if i == 0:
			col = 0
		elif i == n - 1:
			col = 3
		parcalar[i].region_rect = Rect2(col * 16, f * 16, 16, 16)
