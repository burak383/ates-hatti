## Isı ustalığıyla açılan tek yönlü geçit. Başlangıç ve iniş katı zemindir.
## Merdiven, eğim, su ve bölüm sonu arenası üzerine geçit ekleme.
extends StaticBody2D

var kisa := false
var catlak := -1

func darbe(p: Vector2) -> void:
	if kisa and alindi and catlak<0 and Rect2(-20,-24,genislik+40,56).has_point(p-global_position):
		catlak = 36
		set_physics_process(true)

func _parcala() -> void:
	if catlak>0:
		catlak -= 1
		queue_redraw()
		return
	for kisi in dunya.oyuncular:
		if Rect2(-12,-60,genislik+24,74).has_point(kisi.global_position-global_position):
			return
	for x in range(0,genislik,16):
		Parcacik.kivilcim(global_position+Vector2(x,0),Vector2.UP,3,TURKUAZ)
	queue_free()

var genislik := 0
var alindi := false
var dunya
const TURKUAZ := Color("60f6d1")
const LACIVERT := Color("0b1732")


static func kur(d) -> int:
	var f: FizikKurucu = d.fizik
	if d.tekne != null:
		return 0
	var adet := 0
	var x := 7
	while x < f.gw - 38:
		var bulundu := false
		for y in range(7, f.gh):
			if not f.kati_mi(x, y) or f.kod(x, y - 1) != 0:
				continue
			var uzun := _acik_yol(f, x, y)
			# Yükseklik değiştiren kamera ankrajının iki yanını birleştirme.
			for durak in d.camera_autoscroll:
				if durak.x >= x*16-32 and durak.x < (x+uzun)*16:
					uzun = 0
			if uzun < 9:
				continue
			var yol = load("res://oyun/dunya/ust_gecit.gd").new()
			yol.genislik = uzun * 16
			yol.position = Vector2(x*16, y*16 + FizikKurucu.YUZEY - 46)
			yol.dunya = d
			# Isı ödülüyle çakışan kısa köprüyü kesintisiz uzun yolla birleştir.
			for once in d.get_tree().get_nodes_in_group("ust_gecit"):
				if once.kisa and absf(once.position.y-yol.position.y)<10 and once.position.x < yol.position.x + yol.genislik and once.position.x+once.genislik>yol.position.x:
					once.alindi = true
					once.set_physics_process(false)
					once.queue_free()
			d.aktorler.add_child(yol)
			adet += 1
			x += uzun + 10
			bulundu = true
			break
		if not bulundu:
			x += 1
	return adet


static func _acik_yol(f: FizikKurucu, x: int, y: int) -> int:
	var n := 0
	for i in range(mini(16, f.gw - x - 28)):
		for j in range(1, 7):
			if f.kod(x+i,y-j) != 0 or f.merdiven.has(Vector2i(x+i,y-j)):
				return n
		if f.kod(x+i,y) in [4,6,7,8,9,10,11] or f.lav[y*f.gw+x+i] != 0:
			return n
		if f.kati_mi(x+i,y) and f.kati_mi(x+i+1,y) and f.kod(x+i+1,y-1)==0:
			n = i+1
	return n


func _ready() -> void:
	if kisa:
		z_index = 0
		dunya.aktorler.move_child.call_deferred(self,0)
	add_to_group("ust_gecit")
	collision_layer = Katman.bit(Katman.PLATFORM)
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(genislik, 5)
	cs.shape = r
	cs.position = r.size / 2
	cs.one_way_collision = true
	add_child(cs)


func _physics_process(_delta: float) -> void:
	if alindi:
		if catlak>=0:
			_parcala()
		return
	for p in dunya.oyuncular:
		if not p.yerde_mi() or absf(p.global_position.y - global_position.y) > 2.5:
			continue
		var dx: float = p.global_position.x - global_position.x
		if dx < genislik - 56 or dx > genislik - 6:
			continue
		alindi = true
		p.koruma = maxf(1.5, p.koruma)
		dunya.puan_ekle(500)
		dunya.yazi("+500", p.global_position + Vector2(0,-47), TURKUAZ)
		dunya.ses("vent")
		queue_redraw()
		set_physics_process(false)
		return


func _draw() -> void:
	if kisa:
		# Duvar arkasında açılan ikmal odası, giriş alttan tek yönlü.
		draw_rect(Rect2(0,-47,genislik,47),Color("101630be"))
		for x in [0,genislik-5]:
			draw_rect(Rect2(x,-47,5,47),Color("27425b"))
			draw_rect(Rect2(x,-46,2,46),Color("678b97"))
		draw_rect(Rect2(0,-48,genislik,3),LACIVERT)
		draw_rect(Rect2(26,-45,44,1),TURKUAZ)
		for j in 4:
			draw_rect(Rect2(10+j*6,-32,4,3),Color("ffcc65") if not alindi else LACIVERT)
	draw_rect(Rect2(0,0,genislik,7),LACIVERT)
	draw_rect(Rect2(0,0,genislik,2),TURKUAZ)
	for x in range(0, genislik, 16):
		draw_rect(Rect2(x,6,2,5),Color("192f43"))
		draw_rect(Rect2(x+1,4,1,1),Color("e1eafb"))
		if x % 48 == 0:
			for h in range(9):
				var u := x + 2 + int(h/3)
				draw_rect(Rect2(u,7+h,1,1), Color("477548") if dunya.bolum_no%3==1 else Color("304157"))
				if h in [3,7] and dunya.bolum_no%3==1:
					draw_rect(Rect2(u-2,7+h,3,2),Color("72ac58"))
		draw_rect(Rect2(x+1,2,14,3),Color("31586a"))
		draw_rect(Rect2(x+2,2,7,1),Color("abfff1"))
		draw_rect(Rect2(x+4,6,8,2),Color("126674"))
		draw_rect(Rect2(x+5,6,6,1),TURKUAZ)
	if catlak>=0:
		for x in range(4,genislik,16):
			for b in range(1+(36-catlak)/5):
				draw_rect(Rect2(x+int(b/2)%2,b,2,1),LACIVERT)
	for x in [10,19]:
		for i in 5:
			draw_rect(Rect2(x+i,-6+i,2,2),TURKUAZ)
			draw_rect(Rect2(x-i,-6+i,2,2),TURKUAZ)
	if not alindi:
		for i in range(-7,8):
			var w := 7-absi(i)
			draw_rect(Rect2(genislik-32-w,-14+i,2*w+1,1),LACIVERT)
			if w > 1:
				draw_rect(Rect2(genislik-31-w,-14+i,2*w-1,1),Color("ffb640"))
		draw_rect(Rect2(genislik-33,-17,2,7),Color.WHITE)
		draw_rect(Rect2(genislik-35,-15,6,2),Color.WHITE)
