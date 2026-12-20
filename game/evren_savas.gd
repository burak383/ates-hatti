extends Node2D
# Her oyuncunun savaş durumu simülasyona, çizim seçimi cihaza aittir.
const SIRA := [8,16,32]
const RENK := {8:Color("ffbc58"),16:Color("76fba7"),32:Color("65dfff")}
var d
var cag := [16,16]
var son := [-999,-999]
var degisim := [false,false]
var pay := [-999,-999]
var basamak := [null,null]
var oyuncu := 0
var bag
var ipucu: Yazi
var rozet: CanvasLayer
var yazi: Yazi
var cizim: Node2D
var gecis_sayi := [0,0]
var ana_hd := false
var donus := -1
const SURE := 54

func _gorunum(n:int)->void:
	Ayar.evren=n
	var kat=d.get_node_or_null("Evren")
	if kat:
		kat.visible=n!=16
		kat.get_child(1).material.set_shader_parameter("arsiv",n==8)

var isaret := -100
var ikili := -999
var ortak := 0
var takas := 0
var titre := 0
var emir := 0

func kur(dunya)->void:
	d=dunya
	bag=d.get_parent().get("yerel")
	oyuncu=1 if bag and bag.konuk() else 0
	var bas := 8 if d.bolum_no in [12,13,14,15] else (32 if d.bolum_no in [19,20,21] else 16)
	ana_hd=Ayar.evren==64
	if not ana_hd and (not bag or not (bag.konuk() or bag.evde())):
		bas=Ayar.evren
	cag=[bas,bas]
	if ana_hd and d.bolum_no in [12,16,19] and not Erisim.sakin():
		_gorunum(bas)
		donus=68
	d.add_child(self)
	z_index=4
	rozet=CanvasLayer.new()
	rozet.layer=8
	add_child(rozet)
	cizim=Node2D.new()
	cizim.draw.connect(_rozet)
	rozet.add_child(cizim)
	yazi=Yazi.new()
	yazi.position=Vector2(213,41)
	yazi.hiza=Yazi.Hiza.ORTA
	rozet.add_child(yazi)
	if d.bolum_no==1 and not (bag and bag.acik):
		ipucu=Yazi.new()
		ipucu.hiza=Yazi.Hiza.ORTA
		ipucu.position=Vector2(213,57)
		ipucu.color=Color("f5dfa4")
		if Dil.dokunmatik:
			ipucu.text="TAP TO SHIFT" if Dil.ingilizce() else "EVREN İÇİN DOKUN"
		else:
			ipucu.text="E / R3  SHIFT" if Dil.ingilizce() else "E / R3  EVREN"
		rozet.add_child(ipucu)
	_etiket()

func _etiket()->void:
	var kalan := maxi(0,son[oyuncu]+72-d.frame)
	yazi.color=RENK[cag[oyuncu]]
	yazi.text=("%d > %d" % [cag[oyuncu],_siradaki(oyuncu)]) if kalan==0 else ("%d" % cag[oyuncu])
	if ana_hd and Ayar.evren==64:
		yazi.text="HD > %d" % _siradaki(oyuncu)
	elif ana_hd:
		yazi.text="%d > HD" % Ayar.evren
	cizim.queue_redraw()

func _siradaki(i:int)->int:
	return SIRA[(SIRA.find(cag[i])+1)%3]

func tus(i:int)->void:
	if d.tamam or d.duraklatildi or i<0 or i>1 or i>=d.girdiler.size():
		return
	if bag and bag.konuk():
		if i==0 and not bag.donuyor:
			bag._yolla(1,PackedByteArray([86,1]))
		return
	if bag and bag.evde() and i!=0:
		return
	d.girdiler[i].dokunus |= 1024

func girdi(e:InputEvent, ekran)->bool:
	if d.duraklatildi or d.tamam or (bag and bag.acik and bag.panel and bag.panel.visible):
		return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_E,KEY_H]:
		tus(0 if e.keycode==KEY_E else 1)
		return true
	if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_STICK:
		tus(maxi(0,Input.get_connected_joypads().find(e.device)))
		return true
	if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)) and e.pressed:
		if Rect2(179,36,68,22).has_point(ekran.oyun_noktasi(e.position)):
			tus(0)
			return true
	return false

func _rozet()->void:
	var c:Color=RENK[cag[oyuncu]]
	cizim.draw_rect(Rect2(181,38,64,14),Color("0c1024e4"))
	cizim.draw_rect(Rect2(181,51,64*clampf((d.frame-son[oyuncu])/72.,0.,1.),1),c)
	for j in [-1,1]:
		cizim.draw_rect(Rect2(212+j*27,42,2,5),c)

func _ada(i:int,o)->void:
	if basamak[i]!=null:
		basamak[i].queue_free()
		basamak[i]=null
	if cag[i]!=8:
		return
	var p:Vector2=o.global_position+Vector2(-46 if o.sola else 46,-12)
	var b := StaticBody2D.new()
	b.collision_layer=Katman.bit(Katman.PLATFORM)
	b.collision_mask=0
	var s := CollisionShape2D.new()
	s.shape=RectangleShape2D.new()
	s.shape.size=Vector2(62,4)
	s.one_way_collision=true
	b.add_child(s)
	b.position=p.round()
	add_child(b)
	basamak[i]=b

func _paylas(i:int,o)->bool:
	if d.oyuncular.size()<2 or d.frame-pay[i]<120:
		return false
	var k = d.oyuncular[1-i]
	if not k.canli() or not o.canli() or o.global_position.distance_to(k.global_position)>60:
		return false
	if o.girdi.basili(Girdi.YUKARI) and o.canlar>1 and k.canlar<99:
		o.canlar-=1
		k.canlar+=1
		d.yazi("+1 CAN",k.global_position+Vector2.UP*36,RENK[16])
	elif o.girdi.basili(Girdi.ASAGI):
		var eski:int=k.silah_no
		var sv:int=k.silah_seviye
		k.silah_no=o.silah_no
		k.silah_seviye=o.silah_seviye
		o.silah_no=eski
		o.silah_seviye=sv
		d.yazi("TAKAS",k.global_position+Vector2.UP*36,RENK[8])
	else:
		return false
	pay[i]=d.frame
	takas+=1
	d.ses("powerup")
	return true

func degis(i:int)->void:
	var o = d.oyuncular[i]
	if not o.canli() or _paylas(i,o) or d.frame-son[i]<72:
		return
	son[i]=d.frame
	gecis_sayi[i]+=1
	cag[i]=_siradaki(i)
	degisim[i]=true
	_ada(i,o)
	match cag[i]:
		8: o.atil_bekleme=0.
		16:
			o.tabanca.isi=0.
			o.tabanca.kilit=0.
		32: o.tabanca.asiri_guc(1.35)
	if d.oyuncular.size()>1 and d.frame-son[1-i]<=24 and d.frame-ikili>240:
		ikili=d.frame
		ortak+=1
		for k in d.oyuncular:
			k.tabanca.asiri_guc(3.)
			k.koruma=maxf(k.koruma,0.65)
		d.yazi("SENKRON",o.global_position+Vector2.UP*46,Color("fff1bc"))
	else:
		d.yazi({8:"BASAMAK",16:"SOĞUTMA",32:"PLAZMA"}[cag[i]],o.global_position+Vector2.UP*44,RENK[cag[i]])
	if i==oyuncu:
		_gorunum(cag[i])
		if ana_hd:
			donus=d.frame+SURE
		isaret=d.frame
		_etiket()
	d.ses("sarj")

func adim()->void:
	if donus>=0 and d.frame>=donus:
		donus=-1
		_gorunum(64)
		_etiket()
	if is_instance_valid(ipucu):
		ipucu.visible=d.frame>70 and d.frame<270 and not degisim[0]
	rozet.visible=not d.duraklatildi and not d.tamam
	for i in d.oyuncular.size():
		if d.girdiler[i].yeni_basildi(1024):
			degis(i)
		if basamak[i]!=null and d.frame-son[i]>300:
			basamak[i].queue_free()
			basamak[i]=null
	if d.frame-son[oyuncu]<=74:
		_etiket()
	if degisim[0] or degisim[1] or d.oyuncular.size()>1:
		queue_redraw()

func _draw()->void:
	for i in d.oyuncular.size():
		var o = d.oyuncular[i]
		if not is_instance_valid(o) or not o.canli():
			continue
		var p:Vector2=o.global_position+Vector2.UP*7
		var c:Color=RENK[cag[i]]
		if basamak[i]!=null and is_instance_valid(basamak[i]):
			var b:Vector2=basamak[i].position
			var f:=clampf((son[i]+300-d.frame)/48.,.16,1.)
			draw_rect(Rect2(b-Vector2(31,2),Vector2(62,4)),Color("241d3b"))
			for j in 10:
				draw_rect(Rect2(b.x-30+j*6,b.y-2,5,2),Color(c,f))
		var t:float=(d.frame-son[i])/24.
		if t>=0 and t<1 and not Erisim.sakin():
			for j in 14:
				var nokta:=p+Vector2.from_angle(j*TAU/14.+t)*t*36.
				draw_rect(Rect2(nokta.round(),Vector2.ONE*2.),Color(c,(1.-t)*Erisim.flas_carpan()))
		if d.oyuncular.size()>1 and i!=oyuncu and not Rect2(d.cam,Dunya.VIEW).has_point(p):
			var ok:=Vector2(clampf(p.x,d.cam.x+10,d.cam.x+416),clampf(p.y,d.cam.y+30,d.cam.y+224))
			var yon:=ok.direction_to(p)
			draw_colored_polygon(PackedVector2Array([ok+yon*6.,ok+yon.orthogonal()*4.,ok-yon.orthogonal()*4.]),c)


func ozet()->void:
	if d.oyuncular.size()!=2:
		rozet.hide()
		return
	cizim.hide()
	yazi.position=Vector2(213,181)
	yazi.color=Color("86f5e3")
	var kalip := "SHIFTS %d + %d   SYNC %d   SHARES %d" if Dil.ingilizce() else "GEÇİŞ %d + %d   SENKRON %d   PAYLAŞIM %d"
	yazi.text=kalip % [gecis_sayi[0],gecis_sayi[1],ortak,takas]
