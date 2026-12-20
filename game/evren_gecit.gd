## Geçişi dünya saati sürer. HUD ve dokunmatik katmanına dokunmaz.
extends Node2D
var dunya
var ton: Color
var sure := 68

func _ready() -> void:
	dunya = get_parent().get_parent()
	ton = {8:Color("ffb760"),16:Color("6ce6ae"),32:Color("81d9ff")}[{12:8,16:16,19:32}.get(dunya.bolum_no,16)]
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(_delta: float) -> void:
	if dunya.frame >= sure or Erisim.sakin():
		queue_free()
		return
	if not dunya.duraklatildi:
		queue_redraw()

func _draw() -> void:
	var t := clampf((float(dunya.frame)+Engine.get_physics_interpolation_fraction())/sure,0.0,1.0)
	var alan := Vector2(426,240)
	# Telsiz işaretinin iki çizgisi ekran kenarlarına çekilir.
	for i in 2:
		var u := clampf((t-i*0.14)/0.86,0.,1.)
		var g := 1.-pow(1.-u,3.)
		var a := sin(u*PI)*0.52*Erisim.flas_carpan()
		if a < 0.01:
			continue
		for j in 30:
			var x := (0.19+0.81*g)*alan.x*0.5 + (j%4)*2.0
			var w := 2.0 if Ayar.evren==8 else 1.0
			var y := j*8.
			var p := floorf(x + absf(y-116.)*0.23)
			for isaret in [-1,1]:
				var sol := alan.x*0.5+float(isaret)*p
				draw_rect(Rect2(sol,y,w,6.),Color(ton,a))
				draw_rect(Rect2(sol-2.,y,5.,6.),Color(ton,a*0.14))
