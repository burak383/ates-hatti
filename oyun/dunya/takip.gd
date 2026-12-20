extends Node2D
# Kargo avı. Yolcuların hareketini veya ana görevi kilitlemez.
const PLAN := [0,1,2,0,1,2,0,1,2,1,0,1,2,0,1,0,2,0,1,2,1]
# Her araziye bir araç ve yedi manevradan biri. Ad, vurulacak kargo sayısı ve rota.
const SAHNELER := [
	["SINIR KURYESİ",3,0],["POTA VİNCİ",3,1],["LAV TANKERİ",4,2],
	["NEON KAÇIŞI",4,3],["BUZ KIRICI",3,4],["YAKIT KONVOYU",3,5],
	["BATAKLIK İZCİSİ",3,6],["NEHİR KURTARMA",4,0],["ZIRHLI VAGON",5,1],
	["YÖRÜNGE SONDASI",3,2],["ÇEKİRDEK NAKLİ",4,4],["DÜŞEN KAPSÜL",4,3],
	["KARANTİNA HATTI",3,6],["KANAL KAÇAĞI",3,5],["BASINÇ HATTI",4,0],
	["KOVAN AVCISI",4,1],["ORMAN EKSPRESİ",3,4],["KUTSAL EMANET",3,2],
	["YÜK ASANSÖRÜ",4,5],["ANA GEMİ KARGOSU",4,3],["SON TAHLİYE",5,6]]
var hedef_sayi := 3
var rota := 0
var sure := 540
var renk := Color.WHITE

func manevra(kare:int) -> Vector2:
	var t := float(kare)/60.0
	match rota:
		0: return Vector2(24*sin(t*2.4),0)
		1: return Vector2(0,15*absf(sin(t*3.1)))
		2: return Vector2(45 if kare%120<40 else -14,6 if kare%120<40 else 0)
		3: return Vector2(38*cos(t*3.2),12*maxf(0,sin(t*3.2)))
		4: return Vector2(-25 if kare%150<80 else 36,8*sin(t*2))
		5: return Vector2(-18 if kare%100<60 else 40,18 if kare%100>60 else 0)
		_: return Vector2(sin(t*4)*30,absf(sin(t*4))*15)

const MAVI := Color("63e5f4")
const DEMIR := Color("24304a")
const SARI := Color("ffc35c")
var d
var tur := 0
var bas := 0.0
var saat := -1
var darbe := 0
var temas := {}
var hedef := Vector2.ZERO
var ara := 0
var bitti := false

func planla(yerler: Array) -> void:
	tur = PLAN[d.bolum_no-1]
	var sahne: Array = SAHNELER[d.bolum_no-1]
	hedef_sayi = sahne[1]
	rota = sahne[2]
	sure = 480+hedef_sayi*30
	renk = Color.from_hsv(fposmod(d.bolum_no*0.118,1.0),0.58,1.0)
	var son: float = maxf(320.0,d.level_size.x-800)
	var en := -1.0
	var noktalar := [180.0,son]
	for e in yerler:
		if e.pos.x>180 and e.pos.x<son:
			noktalar.append(e.pos.x)
	noktalar.sort()
	for j in range(1,noktalar.size()):
		var bos: float = noktalar[j]-noktalar[j-1]
		if bos>en:
			en = bos
			bas = noktalar[j-1]+bos*0.20
	if OS.has_feature("editor"):
		print("TAKIP ",d.bolum_no," x=",roundi(bas)," boşluk=",roundi(en)," araç=",tur)
	z_index = 0
	d.aktorler.move_child(self,0)

func _physics_process(_dt: float) -> void:
	if d.duraklatildi or bitti or d.oyuncular.is_empty():
		return
	var o = d.oyuncular[0]
	for a in d.oyuncular:
		if a.canli() and (not o.canli() or a.global_position.x>o.global_position.x):
			o = a
	if not o.canli():
		return
	if saat<0:
		if is_instance_valid(d.patron):
			return
		if o.global_position.x<bas or o.global_position.x>bas+350:
			return
		saat = 0
		hedef = Vector2(o.global_position.x+110,o.global_position.y-20)
		d.yazi(Dil.cevir(SAHNELER[d.bolum_no-1][0])+"  x%d"%hedef_sayi,o.global_position+Vector2(0,-46),SARI)
	if is_instance_valid(d.patron) or saat>sure or hedef.x>d.cam.x+470:
		bitti = true
		hide()
		return
	saat += 1
	ara = maxi(0,ara-1)
	var hiz := 49+posmod(d.bolum_no*7,22)
	var hareket := manevra(saat)
	hedef.x = clampf(hedef.x+(hiz+hareket.x)/60.0,o.global_position.x+64.0,o.global_position.x+205.0)
	var taban: float = d.fizik.zemin_y(hedef.x,o.global_position.y-33)
	if taban==INF or absf(taban-o.global_position.y)>42:
		taban = o.global_position.y
	var yuk := 46+sin(saat*0.048)*16 if tur==1 else (15.0 if tur==0 else 21.0)
	hedef.y = move_toward(hedef.y,taban-yuk-hareket.y,1.65)
	position = hedef.round()
	if saat%(4 if Ayar.etkin_kalite()==0 else 2)==0:
		queue_redraw()
	if ara>0 or not d.ekranda(position,0):
		return
	for kisi in d.oyuncular:
		for m in get_tree().get_nodes_in_group("oyuncu_mermisi_%d"%kisi.no):
			if not m.visible or m.is_queued_for_deletion() or temas.has(m.get_instance_id()):
				continue
			if Rect2(-21,-14,42,28).has_point(m.global_position-position):
				temas[m.get_instance_id()] = true
				ara = 15
				darbe += 1
				d.kivilcim(position,MAVI)
				d.ses("hit")
				if darbe>=hedef_sayi:
					var odul := 350+100*hedef_sayi+maxi(0,(sure-saat)/60)*25
					d.puan_ekle(odul)
					d.yazi("+%d"%odul,position-Vector2(0,18),MAVI)
					kisi.tabanca.asiri_guc(1.75)
					bitti = true
					hide()
				return

func kutu(x:int,y:int,w:int,h:int,c:Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw() -> void:
	if saat<0 or bitti:
		return
	var isik := SARI if ara>0 else renk
	if not Erisim.sakin():
		for i in 4:
			var iz := (saat*2+i*10)%40
			kutu(-18-iz,4+(i%2)*3,5,1,renk.darkened(iz/52.0))
	if tur==1:
		kutu(-28,-2,28,4,DEMIR)
		kutu(-30,-7,5,12,DEMIR)
		kutu(-8,-9,20,18,DEMIR)
		kutu(10,-6,8,11,DEMIR)
		kutu(6,-6,9,6,isik)
		kutu(-2,-14,3,6,DEMIR)
		var r := 22 if saat%6<3 or Erisim.sakin() else 11
		kutu(-r,-15,2*r,2,Color("889fba"))
		kutu(-10,11,26,2,DEMIR)
		kutu(-3,8,2,4,DEMIR)
	else:
		if tur==2:
			for j in range(3):
				var u := -21-j*46
				kutu(u,-11,44,24,DEMIR)
				kutu(u,-11,44,2,Color("869da8"))
				for k in 4:
					kutu(u+3+k*10,-7,7,7,isik.darkened(0.25))
				kutu(u,4,43,2,SARI)
			kutu(-125,17,160,2,DEMIR)
		else:
			kutu(-12,-3,27,8,DEMIR)
			kutu(-9,-8,19,6,SARI)
			kutu(0,-17,8,8,DEMIR)
			kutu(3,-15,6,3,isik)
			kutu(-4,-11,6,6,DEMIR)
		for x in [-13,14]:
			draw_circle(Vector2(x,9),7,Color("0c1328"))
			draw_circle(Vector2(x,9),4,Color("60758e"))
			kutu(x-1,7,2,4,DEMIR)
	var x0 := -hedef_sayi*5/2
	kutu(x0-1,-26,hedef_sayi*5+1,7,DEMIR)
	for i in range(hedef_sayi-darbe):
		kutu(x0+i*5,-25,4,3,SARI)
	kutu(x0,-21,roundi(hedef_sayi*5.0*(sure-saat)/sure),1,renk)
	kutu(-18,0,4,3,Color("ff7855"))
