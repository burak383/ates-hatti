## Sahne başına tek tampon. Görsel bekleme zamanı dünyayı, vuruş kutularını
## veya ağ simülasyonunu durdurmaz. Kısa izler silahın gerçek temasına bağlı.
extends Node2D

const SINIR := 28
var izler: Array = []
var son := {}

static func birak(d, p: Vector2, yon: Vector2, tur: String, renk: Color, sure: float) -> void:
	if not is_instance_valid(d) or not is_instance_valid(d.efektler) or d.denetci != null or DisplayServer.get_name() == "headless":
		return
	var n = d.efektler.get_node_or_null("TemasIzi")
	if n == null:
		n = new()
		n.name = "TemasIzi"
		d.efektler.add_child(n)
	n.ekle(p, yon, tur, renk, sure, d.frame)

func ekle(p: Vector2, yon: Vector2, tur: String, renk: Color, sure: float, kare: int) -> void:
	# Aynı yüzeye aynı anda gelen saçmalar ve lazer parçaları tek iz bırakır.
	if son.has(tur):
		var kayit: Array = son[tur]
		if kare - int(kayit[0]) < 4 and p.distance_squared_to(kayit[1]) < 81.0:
			return
	son[tur] = [kare, p]
	if izler.size() >= SINIR:
		izler.pop_front()
	izler.append([p, yon.normalized(), tur, renk, sure, 0.0])
	set_physics_process(true)
	queue_redraw()

func _physics_process(delta: float) -> void:
	for i in range(izler.size() - 1, -1, -1):
		var iz: Array = izler[i]
		iz[5] += delta
		if iz[5] >= iz[4] or (Ayar.evren != 64 and String(iz[2]).begins_with("hd_")):
			izler.remove_at(i)
	if izler.is_empty():
		set_physics_process(false)
	queue_redraw()

func _draw() -> void:
	for iz in izler:
		var p: Vector2 = iz[0]
		var yon: Vector2 = iz[1]
		var tur: String = iz[2]
		var renk: Color = iz[3]
		var t := float(iz[5]) / float(iz[4])
		var dik := yon.orthogonal()
		var sol := 1.0 - t
		var ton := Color(renk, sol * Erisim.isabet_carpan())
		if tur.begins_with("hd_"):
			if Ayar.evren == 64 and not Erisim.sakin() and not Erisim.yumusak():
				_silah_izi(p,yon if yon != Vector2.ZERO else Vector2.RIGHT,tur,ton,t)
			continue
		match tur:
			"yanik":
				draw_line(p - dik * 5.0, p + dik * 5.0, Color(0.13,0.06,0.09,sol * 0.8), 2.0)
				for i in [-1,0,1]:
					var u := p + dik * float(i * 3)
					var boy := sol * (4.0 + 1.6 * sin(t * 18.0 + i))
					draw_line(u, u + Vector2(sin(12.0 * t + i), -boy), Color(1.0,0.29 + t * 0.37,0.04,sol * 0.85), 1.5)
			"ates":
				var u := p - yon * 5.0 * t + Vector2.UP * 6.0 * t
				draw_circle(u, 2.7 * sol, Color(0.93,0.21,0.04,sol * 0.65))
				draw_circle(u + yon, 1.7 * sol, Color(1.0,0.77,0.22,sol))
			"basinc":
				draw_arc(p, 5.0 + (1.0 - sol * sol) * 24.0, 0.0, TAU, 24, ton, 1.5)
				draw_arc(p, 3.0 + 18.0 * t, 0.0, TAU, 20, Color(ton,ton.a * 0.52), 1.0)
			"yansima":
				draw_line(p + yon * 15.0 * t, p + yon * (16.0 + 5.0 * t), ton, 1.5)
			"delici", "yayilim":
				var oran := maxf(0.0,(t - 0.22) / 0.78) if Ayar.donma else t
				var u := p + yon * oran * (11.0 if tur == "yayilim" else 5.0)
				var r := 4.0 + 4.0 * oran
				for i in [-1,1]:
					draw_line(u + dik * i * 2.0, u + dik * i * r - yon * 3.0, ton, 1.5)
					if tur == "delici":
						draw_line(u + yon * i * 2.0, u + yon * i * r, ton, 1.0)
			"zincir":
				for i in 4:
					var v := Vector2.from_angle(i * PI * 0.5 + 0.7)
					draw_line(p + v * 2.0, p + v * (4.0 + 5.0 * t), ton, 1.0)
			"zirh", "tas", "tahta", "organik":
				for i in [-1,0,1]:
					var hiz:Vector2 = -yon * (7.0 + i) + dik * float(i * 7)
					var u := p + hiz * t + Vector2.DOWN * (12.0 * t * t - 5.0 * t)
					var yon2 := Vector2.from_angle(float(i) + t * 8.0)
					if tur == "organik":
						draw_circle(u,1.5 * sol,Color(renk,sol))
					else:
						var boy := 2.6 if tur == "tahta" else 1.4
						draw_line(u,u + yon2 * boy,Color(renk,sol),1.0 if tur == "tahta" else 2.0)
						if tur == "zirh":
							draw_line(u + yon2 * boy,u + yon2 * (boy + 1.0),ton.lightened(0.5),1.0)



# Her silah aynı sınırlı tamponu kullanır. Yörüngeler temas yönünden ve
# fizik zamanından türetilir, oynanışın rastgele sayı akışını değiştirmez.
func _silah_izi(p: Vector2, yon: Vector2, tur: String, ton: Color, t: float) -> void:
	var dik := yon.orthogonal()
	var an := t*(2.0-t)
	var sicak := ton.lightened(0.62)
	var hale := Color(ton,ton.a*0.24)
	var r := 2.0+an*10.0
	draw_circle(p,4.5*(1.0-t),hale)
	draw_circle(p,1.9*(1.0-t),sicak)
	match tur:
		"hd_normal":
			for i in [-1,0,1]:
				var v := (-yon+dik*float(i)*0.84).normalized()
				draw_line(p+v*r*0.5,p+v*r,ton,1.15,true)
		"hd_hizli":
			for i in [-1,1]:
				var v := -yon+dik*float(i)*0.34
				draw_line(p+v*r,p+v*(r+6.0),sicak,1.2,true)
		"hd_yayilim":
			var aci := (-yon).angle()
			for i in [-1,0,1]:
				var a := aci+float(i)*0.71
				draw_arc(p,r*1.2,a-0.29,a+0.29,6,ton,1.65,true)
		"hd_lazer","hd_keskin":
			var boy := 23.0 if tur=="hd_keskin" else 13.0
			var bas := p-yon*boy*(1.0-t)
			draw_line(bas,p,hale,4.0,true)
			draw_line(bas,p,sicak,1.25,true)
			if tur=="hd_keskin":
				draw_arc(p,r,0.0,TAU,20,ton,1.0,true)
			else:
				draw_line(p-dik*r,p+dik*r,ton,1.5,true)
		"hd_alev":
			for i in [-1,0,1]:
				var u := p-yon*an*4.0+dik*float(i)*5.0*an
				u.y -= t*(14.0-absf(float(i))*5.0)
				draw_circle(u,(1.0-t)*4.0,Color(1.0,0.27,0.04,ton.a*0.68))
				draw_circle(u+Vector2.DOWN,2.0*(1.0-t),sicak)
		"hd_gudumlu":
			for i in 4:
				var a := float(i)*PI*0.5+an
				draw_arc(p,13.0-8.0*an,a,a+0.84,7,ton,1.45,true)
		"hd_roket","hd_sekme":
			for i in 6:
				var v := Vector2.from_angle(yon.angle()+float(i)*TAU/6.0)
				var u := p+v*(5.0+an*19.0)
				if tur=="hd_sekme":
					u.y += 14.0*t*t-9.0*t
					draw_circle(u,2.0-t,ton)
				else:
					draw_line(u-v*6.0,u,ton,1.9,true)
		"hd_simsek":
			for i in 3:
				var v := Vector2.from_angle(yon.angle()+float(i)*TAU/3.0)
				var k := v.orthogonal()
				var dal := PackedVector2Array([p,p+v*r*0.56+k*3.0,p+v*r-k*1.6,p+v*r*1.7+k*2.0])
				draw_polyline(dal,hale,3.0,true)
				draw_polyline(dal,sicak,1.0,true)
		"hd_plazma":
			for i in 3:
				var a := float(i)*TAU/3.0+an*1.5
				var u := p+Vector2.from_angle(a)*r
				draw_arc(u,r*0.48,0.0,TAU,12,ton,1.35,true)
