extends Node2D

# Arka plan ile katı dünya arasındaki iki uzaklık düzlemi.
const TON := ["fcb370","acbfdf","ff6034","e974ff","c3f3ff","e6bb79","97e599","46e3bc","ffb757","8aaaff","fb7360","ffb199","aada71","7aeab0","68d2f4","ada8ef","97ce72","f2c78f","94def5","bf96ff","f26287"]
var d
var renk: Color
var n := 1
var t := 0
var yikim := {}

func _ready() -> void:
	n = clampi(d.bolum_no,1,21)
	renk = Color(TON[n-1])
	modulate.a = 0.58
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(_dt: float) -> void:
	if d.duraklatildi or not visible:
		return
	position = d.cam.round()
	var an := int(d.frame / (8 if Ayar.kalite==0 else 3))
	if an != t:
		t = an
		queue_redraw()

func sars(yer: Vector2) -> void:
	var x := roundi((yer.x-d.cam.x+d.cam.x*0.48-n*13)/128)
	if absf(yer.y-d.cam.y-147)<64:
		yikim[x] = d.frame
		queue_redraw()

func _draw() -> void:
	var an := 0 if Erisim.sakin() else t
	var gece := Color("121932").lerp(renk,0.12)
	var dogal := n in [1,5,6,7,8,13,16,17,18]
	draw_rect(Rect2(0,0,426,240),Color(renk,0.052))
	for j in range(1 if Ayar.kalite==0 else 0,2):
		var hiz := 0.21 if j==0 else 0.48
		var x0 := roundi(d.cam.x*hiz)-n*13
		var yon := floori(x0/128.0)
		for i in range(yon-1,yon+5):
			var x := i*128-x0
			var y := 155 + j*15 - posmod(i*17+n*7,32)
			var c := Color(gece,0.32+j*0.29)
			if j==1 and yikim.has(i):
				y += mini(85,(d.frame-int(yikim[i]))*2)
			if dogal:
				for a in 3:
					var u := x+a*19
					draw_rect(Rect2(u,y-18+a*7,4,110),c)
					for k in 6:
						var dx := roundi(sin((an+i*5)*0.12)*(6-k)*0.6)
						draw_rect(Rect2(u+dx-3-k*2,y-30+k*7+a*7,8+k*4,9),c)
						if n==5 or k==2:
							draw_rect(Rect2(u+dx-3-k*2,y-30+k*7+a*7,6+k*2,2),Color(renk,0.48))
			else:
				draw_rect(Rect2(x,y-30,35,126),c)
				draw_rect(Rect2(x+4,y-40,15,14),c)
				draw_rect(Rect2(x+11,y-59,2,21),c)
				draw_rect(Rect2(x+11,y-60,2,2),renk)
				for k in 6:
					draw_rect(Rect2(x+3,y-25+k*8,25,2),Color(gece,0.53))
					draw_rect(Rect2(x+4+posmod(k*i+n,5)*4,y-25+k*8,4,1),Color(renk,0.72))
				if j and not yikim.has(i) and not yikim.has(i+1):
					draw_rect(Rect2(x+35,y+9,93,5),c)
					for b in 9:
						draw_rect(Rect2(x+35+b*10,y+4,2,6),c)
					draw_rect(Rect2(x+35,y+4,93,1),c)
	if Ayar.kalite==0:
		return
	for k in 9:
		var u := posmod(k*83-an- int(d.cam.x*0.32),530)-80
		draw_rect(Rect2(u,118+posmod(k*19,75),64+k*3,5),Color(renk,0.052))
	if n in [3,4,8,14,15,21]:
		for k in 42:
			var u := posmod(k*67+int(4*sin(an*0.17+k)),426)
			var h := 179+posmod(k*13,49)
			draw_rect(Rect2(u,h,4+posmod(k,13),1),Color(renk,0.49))
			if n in [3,21]:
				draw_rect(Rect2(u,h-posmod(an+k,37),2,2),Color(renk,0.67))
