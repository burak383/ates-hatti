extends RefCounted

# Salvo başındaki yön sabit tutulur. Oyun RNG'sine veya fiziğe dokunmaz.
const SURE := 32

static func ciz(o: Node2D, id: String, kare: int, sol: bool) -> void:
	if kare < 0 or kare >= SURE or Ayar.evren != 64 or Erisim.sakin() or Erisim.yumusak() or Erisim.isik_kisik():
		return
	var t := float(kare)/SURE
	var a := 0.82 * (1.0-smoothstep(0.35,1.0,t))
	var p := Vector2(0,-16)
	var yon := -1.0 if sol else 1.0
	var r := 14.0 + 22.0 * (1.0-pow(1.0-t,3.0))
	match id:
		"kizil":
			for i in 10:
				var d := Vector2.from_angle(TAU*i/10.0 + t*0.65)
				var uc := p+d*r
				o.draw_line(uc-d*9.0,uc,Color(1,0.31,0.08,a),2.4,true)
				o.draw_line(uc-d*4.0,uc,Color(1,0.86,0.33,a),1.3,true)
		"mor":
			var once := p+Vector2.RIGHT*r
			for i in range(1,25):
				var uc := p+Vector2.from_angle(TAU*i/24.0)*(r-6.0*(i%2))
				o.draw_line(once,uc,Color(0.87,0.54,1,a),1.5,true)
				once = uc
		"hayalet":
			for i in 3:
				var aci := TAU*i/3.0 + yon*t*2.4
				o.draw_arc(p,r,aci-0.8,aci,12,Color(0.36,0.96,1,a),1.4,true)
				o.draw_circle(p+Vector2.from_angle(aci)*r,2.0,Color(0.72,1,1,a))
		"kamuflaj":
			for i in 4:
				var aci := PI*0.5*i+yon*t*0.6
				o.draw_arc(p,r,aci-0.28,aci+0.28,5,Color(0.63,0.98,0.26,a),2.1,true)
				o.draw_line(p+Vector2.from_angle(aci)*(r-6),p+Vector2.from_angle(aci)*(r+2),Color(0.8,1,0.57,a),1.1,true)
		"muhendis":
			for i in 4:
				var d := Vector2(yon,(i-1.5)*0.55).normalized()
				var uc := p+d*(r+9*t)
				o.draw_line(uc-d*13,uc,Color(1,0.58,0.09,a),2,true)
				o.draw_circle(uc,2,Color(1,0.91,0.6,a))
		"oncu07":
			for i in 2:
				var uc := p+Vector2(yon*(r-i*9),0)
				for j in [-1,1]:
					o.draw_line(uc-Vector2(yon*10,j*13),uc,Color(1,0.39,0.16,a),2.3,true)
		"komando":
			for i in range(-1,2):
				var uc := p+Vector2(yon*(r+12*t),i*8)
				o.draw_line(uc-Vector2(yon*16,0),uc,Color(0.3,0.83,1,a),1.6,true)
		_:
			for i in 6:
				var aci := TAU*i/6.0
				o.draw_arc(p,r*0.85,aci,aci+0.94,3,Color(0.27,0.67,1,a),2.1,true)
