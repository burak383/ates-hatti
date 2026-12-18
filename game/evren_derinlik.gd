extends Node2D
var d
func _process(_dt:float)->void:
	if not d.duraklatildi and not Erisim.sakin():
		queue_redraw()

func _draw()->void:
	var an:float = 0.0 if Erisim.sakin() else float(d.frame) + Engine.get_physics_interpolation_fraction()
	var a := Color("8ff3ff")
	if Ayar.evren == 8:
		# Arşivin kare biçimli uzak korları.
		for j in 14:
			var x := floorf(fposmod(j*73.0-d.cam.x*.16+floorf(an/10),432.0))
			var y := floorf(fposmod(j*61.0-floorf(an/7),216.0))
			draw_rect(Rect2(x,y,2,2),Color(1,.56,.18,.55))
	elif Ayar.evren == 32:
		# Uzak ışık kolonları, orta düzlem tozu ve ön planda yansıyan camlar.
		for i in 3:
			var x := fposmod(i*181.-d.cam.x*.11,540.)-48.
			draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+14,0),Vector2(x-22,200),Vector2(x-62,200)]),Color(a,.055))
		for i in (16 if Ayar.kalite==0 else 42):
			var z := .28 if i%2==0 else .73
			var x := fposmod(i*87.-d.cam.x*z-an*z*.24,438.)-6.
			var y := fposmod(i*49.-an*.21+sin(i+an*.032)*4.,246.)-3.
			draw_line(Vector2(x,y),Vector2(x+z*3.,y-1.),Color(a,.2+z*.36),1.)
