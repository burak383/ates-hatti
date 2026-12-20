extends Node2D
var d
var palet: ShaderMaterial
var atlas: ShaderMaterial
var fon: ColorRect
var gok: ShaderMaterial
var son := -1
var su_satir := {}

func _ready()->void:
	fon=ColorRect.new()
	fon.size=Dunya.VIEW
	fon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gok=ShaderMaterial.new()
	gok.shader=preload("res://game/ufuk32.gdshader")
	gok.set_shader_parameter("bolum",d.bolum_no)
	atlas=ShaderMaterial.new()
	atlas.shader=preload("res://game/hd_manzara.gdshader")
	var no:=clampi(d.bolum_no-1,0,20)
	atlas.set_shader_parameter("manzara",load("res://assets/hd/ufuk%d.png"%(1+floori(no/6.))))
	atlas.set_shader_parameter("hucre",Vector2(no%2,floori((no%6)/2.)))
	fon.material=atlas if Ayar.evren==64 else gok
	add_child(fon)
	fon.show_behind_parent=true
	fon.visible=Ayar.evren in [32,64]


func _isik()->void:
	var ucuz := Ayar.etkin_kalite()==0
	var an := 0.0 if Erisim.sakin() else float(d.frame)/60.0
	if Ayar.evren==64:
		if fon.material!=atlas:
			fon.material=atlas
		atlas.set_shader_parameter("an",an)
		atlas.set_shader_parameter("kay",d.cam.x/maxf(1.,float(d.gw)*16.-426.))
	elif fon.material!=gok:
		fon.material=gok
	gok.set_shader_parameter("an",an)
	gok.set_shader_parameter("kay",float(d.cam.x))
	palet.set_shader_parameter("an",an)
	palet.set_shader_parameter("ucuz",ucuz)
	var su:=PackedFloat32Array()
	var sol:=floori(d.cam.x/16.)
	for i in 28:
		var x:=sol+i
		if not su_satir.has(x):
			var h:=99999.
			if d.nehir and d.nehir.su_var(x*16.+8.):
				h=d.nehir.y
			elif x>=0 and x<d.gw:
				for j in d.gh:
					if d.fizik.kod(x,j)==4:
						h=j*16.
						break
			su_satir[x]=h
		su.append(su_satir[x]-d.cam.y)
	palet.set_shader_parameter("su",su)
	palet.set_shader_parameter("kay",fposmod(d.cam.x,16.))
	var a:=PackedVector4Array()
	for o in d.oyuncular:
		if is_instance_valid(o) and o.canli():
			var p:Vector2=o.global_position-d.cam
			a.append(Vector4(p.x,p.y-23.,1.,2. if o.is_on_floor() else 1.))
	if not ucuz and not Erisim.sakin():
		for grup in ["oyuncu_mermisi_1","oyuncu_mermisi_2","dusman_mermisi"]:
			var adet:=0
			for m in get_tree().get_nodes_in_group(grup):
				var p:Vector2=m.global_position-d.cam
				if Rect2(Vector2.ZERO,Dunya.VIEW).has_point(p):
					a.append(Vector4(p.x,p.y,2. if grup=="dusman_mermisi" else 0.,1.))
					adet+=1
					if adet>=2:break
	a.resize(8)
	palet.set_shader_parameter("isik",a)
func _process(_dt:float)->void:
	fon.visible=Ayar.evren in [32,64]
	if fon.visible and not d.duraklatildi:
		_isik()
	if son!=Ayar.evren:
		son=Ayar.evren
		queue_redraw()
	if not d.duraklatildi and not Erisim.sakin():
		queue_redraw()

func _draw()->void:
	var an:float = 0.0 if Erisim.sakin() else float(d.frame) + Engine.get_physics_interpolation_fraction()
	var a := Color("8ff3ff")
	if Ayar.evren == 8:
		# ArÃ…Å¸ivin kare biÃƒÂ§imli uzak korlarÃ„Â±.
		for j in 14:
			var x := floorf(fposmod(j*73.0-d.cam.x*.16+floorf(an/10),432.0))
			var y := floorf(fposmod(j*61.0-floorf(an/7),216.0))
			draw_rect(Rect2(x,y,2,2),Color(1,.56,.18,.55))
	elif Ayar.evren in [32, 64]:
		# Uzak Ã„Â±Ã…Å¸Ã„Â±k kolonlarÃ„Â±, orta dÃƒÂ¼zlem tozu ve ÃƒÂ¶n planda yansÃ„Â±yan camlar.
		for i in 3:
			var x := fposmod(i*181.-d.cam.x*.11,540.)-48.
			draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+14,0),Vector2(x-22,200),Vector2(x-62,200)]),Color(a,.055))
		for i in (16 if Ayar.etkin_kalite()==0 else 42):
			var z := .28 if i%2==0 else .73
			var x := fposmod(i*87.-d.cam.x*z-an*z*.24,438.)-6.
			var y := fposmod(i*49.-an*.21+sin(i+an*.032)*4.,246.)-3.
			draw_line(Vector2(x,y),Vector2(x+z*3.,y-1.),Color(a,.2+z*.36),1.)
