## Poison gas from the tank boss's cannon (art: assets/craftpix/tank/Gas_*.png).
## The cloud bursts out of the muzzle, sinks toward the floor, hangs there
## for a moment and fades. It only hurts where it is thick: lying down
## (hold down) gets under it, far from the tank is safe, and a dash goes
## through it.
extends Enemy

## muzzle point in the (right-facing) frame
const CAPA := Vector2(0, 50)
## opaque box of every frame [x0, y0, x1, y1] (right-facing frame pixels)
const KUTU := {
	"Gas_Start": [[0, 43, 25, 56], [0, 41, 36, 58], [0, 36, 48, 60], [0, 29, 60, 63], [0, 30, 71, 74], [0, 28, 75, 83], [0, 17, 76, 84], [0, 14, 78, 78]],
	"Gas_Sycle": [[0, 16, 80, 81], [0, 17, 84, 84], [0, 12, 86, 81], [0, 13, 89, 84], [0, 13, 91, 84], [0, 19, 92, 83], [0, 17, 93, 84], [0, 13, 94, 78]],
	"Gas_End": [[0, 16, 80, 81], [9, 17, 84, 84], [17, 12, 86, 81], [20, 13, 89, 84], [36, 13, 91, 84], [50, 19, 92, 83], [59, 17, 93, 84], [60, 13, 94, 78]],
}
const HIZ := 4          # game frames per picture
const DONGU := 3        # times the thick part loops

var serit: Serit
var t := 0
var anim := "Gas_Start"
var kare_i := 0
var sink_to := 0.0      # y where the cloud stops sinking


func init() -> void:
	bullets_pass = true
	no_player_hit = false
	serit = Serit.new("tank", 96, 2.0, CAPA)
	add_child(serit)
	# the thick bottom of the cloud settles 16 px above the floor (attrs = floor y)
	sink_to = float(attrs) - 16.0 - 46.0


func _check_offscreen() -> void:
	pass


func routine_step() -> void:
	t += 1
	var i := t / HIZ
	if i < 8:
		anim = "Gas_Start"
		kare_i = i
	elif i < 8 + 8 * DONGU:
		anim = "Gas_Sycle"
		kare_i = (i - 8) % 8
	elif i < 16 + 8 * DONGU:
		anim = "Gas_End"
		kare_i = i - 8 - 8 * DONGU
	else:
		remove()
		return
	if pos.y < sink_to:
		pos.y = minf(pos.y + 0.5, sink_to)


func draw_sprite() -> void:
	sprite.visible = false
	serit.goster(anim, kare_i)
	# v3.7: see-through (it hid the enemies and bullets in it) and it thins
	# out as it ends; drawn under the other actors
	var a := 0.62
	if anim == "Gas_End":
		a *= 1.0 - kare_i / 9.0
	serit.modulate.a = a
	serit.z_index = -1


## The harmful part right now, relative to pos.
func kutu() -> Rect2:
	var b: Array = KUTU[anim][kare_i]
	var r := Rect2(-b[2] * 2.0, (b[1] - CAPA.y) * 2.0, (b[2] - b[0]) * 2.0, (b[3] - b[1]) * 2.0)
	# the puffy edges don't count
	return r.grow_individual(-r.size.x * 0.12, -r.size.y * 0.12, -r.size.x * 0.06, -r.size.y * 0.15)


func touches_player(p) -> bool:
	if t < 10 or anim == "Gas_End" and kare_i >= 5:
		return false
	var r := kutu()
	r.position += pos
	var feet: float = p.pos.y + 0x15
	var h := 32.0 + Ayar.bas_payi()   # v3.7: the taller hero's head too
	if p.action_state == 0x3f or p.action_state == 0x5f:
		h = 13.0
	elif p.jump_status & 0x80:
		h = 22.0
	return r.intersects(Rect2(p.pos.x - 5, feet - h, 10, h))


func cause_name() -> String:
	return "gaz"
