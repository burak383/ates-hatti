## Bölümün HD arka planı, uzak ışık kolonları ve son ışık geçişinin (evren.gdshader) su ve ışık kaynakları.
extends Node2D
var d
var palet: ShaderMaterial
var atlas: ShaderMaterial
var su_satir := {}
## Bölüm başında manzaranın kaydırılmış yeri: 7. bölümün bayrağı dokunmatik düğmelerin altında kalmasın.
const UFUK_BAS := {7: .36}

func _ready()->void:
	var fon := ColorRect.new()
	fon.size=Vector2(Ekran.EN_COK,240)
	fon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	atlas=ShaderMaterial.new()
	atlas.shader=preload("res://game/hd_manzara.gdshader")
	atlas.set_shader_parameter("manzara",CizHD.ufuk(clampi(d.bolum_no,1,Hikaye.SON)))
	fon.material=atlas
	fon.show_behind_parent=true
	add_child(fon)


func _isik()->void:
	var ucuz := Ayar.etkin_kalite()==0
	var an := 0.0 if Erisim.sakin() else float(d.frame)/60.0
	atlas.set_shader_parameter("an",an)
	var kay:float=d.cam.x/maxf(1.,float(d.gw)*16.-426.)
	atlas.set_shader_parameter("kay",d.mevzi.ufuk(kay) if d.gucler else lerpf(UFUK_BAS.get(d.bolum_no,0.),1.,kay))
	palet.set_shader_parameter("an",an)
	palet.set_shader_parameter("ucuz",ucuz)
	palet.set_shader_parameter("en",float(Ekran.en))
	var su:=PackedFloat32Array()
	var kose:=Kamera.kose(d.cam)
	var sol:=floori(kose.x/16.)
	for i in 35:
		var x:=sol+i
		if not su_satir.has(x):
			var h:=99999.
			if d.nehir and d.nehir.su_var(x*16.+8.):
				h=d.nehir.y
			elif x<d.gw:
				for j in d.gh:
					if d.fizik.kod(maxi(x,0),j)==4:
						h=j*16.
						break
			su_satir[x]=h
		su.append(su_satir[x]-d.cam.y)
	palet.set_shader_parameter("su",su)
	palet.set_shader_parameter("kay",fposmod(kose.x,16.))
	var a:=PackedVector4Array()
	for o in d.oyuncular:
		if is_instance_valid(o) and o.canli():
			var p:Vector2=o.global_position-kose
			a.append(Vector4(p.x,p.y-23.,1.,2. if o.is_on_floor() else 1.))
	if not ucuz and not Erisim.sakin():
		for grup in ["oyuncu_mermisi_1","oyuncu_mermisi_2","dusman_mermisi"]:
			var adet:=0
			for m in get_tree().get_nodes_in_group(grup):
				var p:Vector2=m.global_position-kose
				if Rect2(0,0,Ekran.en,240).has_point(p):
					a.append(Vector4(p.x,p.y,2. if grup=="dusman_mermisi" else 0.,1.))
					adet+=1
					if adet>=2:break
	a.resize(8)
	palet.set_shader_parameter("isik",a)
func _process(_dt:float)->void:
	if d.duraklatildi:
		return
	_isik()
	if not Erisim.sakin():
		queue_redraw()

func _draw()->void:
	var an:float = 0.0 if Erisim.sakin() else float(d.frame) + Engine.get_physics_interpolation_fraction()
	var a := Color("8ff3ff")
	# Uzak ışık kolonları, orta düzlem tozu ve ön planda yansıyan camlar.
	for i in 3:
		var x := fposmod(i*181.-d.cam.x*.11,Ekran.en+114.)-48.
		draw_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+14,0),Vector2(x-22,200),Vector2(x-62,200)]),PackedColorArray([Color(a,.075),Color(a,.075),Color(a,0.),Color(a,0.)]))
	for i in (16 if Ayar.etkin_kalite()==0 else 42):
		var z := .28 if i%2==0 else .73
		var x := fposmod(i*87.-d.cam.x*z-an*z*.24,Ekran.en+12.)-6.
		var y := fposmod(i*49.-an*.21+sin(i+an*.032)*4.,246.)-3.
		draw_line(Vector2(x,y),Vector2(x+z*3.,y-1.),Color(a,.2+z*.36),1.)
