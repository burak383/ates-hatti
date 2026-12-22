## Yalnız çizim. Yüzeyler, fizik kurulurken kullanılan 16 px ızgaradan
## çıkarılır. Hiçbir dekor oyuncuya, mermiye ya da oyun RNG'sine dokunmaz.
extends Node2D

const OT := [1,7,8,17]
const GOK := [1,4,5,6,8,9,10,12,13,17,18,19]
const YAPRAK := [Color("476237"),Color("7ea640"),Color("b3c552")]
const TAS := [Color("755343"),Color("c79b63"),Color("dcc393")]
const KAR := [Color("5b7fa9"),Color("9dc9e8"),Color("eaffff")]
var d
var yesil := false
var kar := false
var yaprak: Array = []
var esya: Dictionary = {}
var cizik: Array = []
var iz: Array = []
var kirinti: Array = []
var once := {}
var vakit := -1
var merkez := Vector2i(-999,-999)
var dip := Node2D.new()
var ucak := Node2D.new()
var zemin := Node2D.new()
var renk := Color("97c446")
var ruzgar := 0.0
var darbe := Vector2.ZERO
var basinc_sonu := -1

func kur(sahne) -> void:
	d = sahne
	name = "Izler1040"
	yesil = d.bolum_no in OT
	kar = d.bolum_no==5
	if d.bolum_no==17:
		renk = Color("5ed192")
	d.add_child(self)
	# Önce uzaktaki çatışma, sonra yüzey çizgisi, son olarak ayak izleri.
	ucak.z_index = -1
	ucak.draw.connect(_gok)
	add_child(ucak)
	zemin.z_index = 1
	zemin.draw.connect(_zemin)
	add_child(zemin)
	dip.z_index = 1
	dip.draw.connect(_canli)
	add_child(dip)
	_alan()

func _alan() -> void:
	var yeni := Vector2i(floori(d.cam.x/64.0),floori(d.cam.y/64.0))
	if yeni!=merkez:
		merkez = yeni
		zemin.queue_redraw()

func _zemin() -> void:
	yaprak.clear()
	var hd: bool = Ayar.evren==64
	var f: FizikKurucu = d.fizik
	var kok := merkez*4
	for x in range(maxi(kok.x-2,0),mini(kok.x+33,f.gw)):
		for y in range(maxi(kok.y-2,0),mini(kok.y+21,f.gh)):
			var k := f.kod(x,y)
			if k<1 or k==4 or k==5 or k>11 or f.kati_mi(x,y-1):
				continue
			var h := Vector2i(x,y)
			if f.titrek.has(h) or f.lav[y*f.gw+x]!=0:
				continue
			var td: TileData = d.tiles.get_cell_tile_data(h)
			if td==null:
				continue
			var tur := str(td.get_custom_data("ad"))
			var egim := k>=6
			var ot := yesil and (tur.begins_with("ot_") or egim)
			var buz := kar and (tur.begins_with("buz_ust") or egim)
			if not ot and not buz:
				continue
			var parlak: Color = KAR[2] if buz else renk
			var koyu: Color = KAR[1] if buz else renk.darkened(0.44)
			var aralik := 2 if egim else 16
			var tohum := x*37+y*17
			for i in range(0,0 if hd else 16,aralik):
				# Yüzeyin merkezinden örnekle. Çıkış ve iniş yarım karo
				# farklarının tümü FizikKurucu ile aynı eşikten hesaplanır.
				var px := x*16+i
				var py := floori(f.zemin_y(px+0.5,y*16))
				zemin.draw_rect(Rect2(px,py,aralik,2),koyu)
				zemin.draw_rect(Rect2(px,py,aralik,1),parlak)
			if ot:
				for i in range(1+tohum%3,16,5):
					var px := x*16+i
					yaprak.append(Vector3(px,floorf(f.zemin_y(px+0.5,y*16)),2+(tohum+i)%4))
			# Kırılabilen ahşap yol işaretleri. Kırıklar tekrar üretilmez.
			if not egim and x%17==9 and f.kod(x,y-1)==0 and not esya.has(h):
				esya[h] = Vector2(x*16+7,y*16+6)

func _physics_process(_dt: float) -> void:
	if d.duraklatildi or d.frame==vakit:
		return
	vakit = d.frame
	_alan()
	var az := Ayar.etkin_kalite()==0 or Erisim.sakin()
	ruzgar = 0.0 if Erisim.sakin() else sin(vakit*0.045)*0.68+sin(vakit*0.018)*0.46
	for o in d.oyuncular:
		if not is_instance_valid(o) or not o.canli():
			continue
		var p: Vector2 = o.global_position
		var eski: Vector2 = once.get(o.no,p)
		if not once.has(o.no):
			once[o.no] = p
		if not o.is_on_floor() and not o.suda:
			once[o.no] = p
			continue
		if p.distance_squared_to(eski)>1600:
			once[o.no] = p
			continue
		if absf(p.x-eski.x)<(11 if o.suda else 15):
			continue
		once[o.no] = p
		if o.suda:
			_kaydet(p-Vector2(0,FizikKurucu.YUZEY),1,25)
		elif kar:
			_kaydet(p,2,210)
		elif not az and d.bolum_no in [1,6,7,8,12,17,18]:
			_kaydet(p,0,16)
	for i in range(iz.size()-1,-1,-1):
		if iz[i][1]<=vakit:
			iz.remove_at(i)
	for i in range(kirinti.size()-1,-1,-1):
		var a: Array = kirinti[i]
		a[0] += a[1]
		a[1].y += 0.094
		if a[3]<=vakit:
			kirinti.remove_at(i)
	for i in range(cizik.size()-1,-1,-1):
		if cizik[i][1]<=vakit:
			cizik.remove_at(i)
	if not az and d.bolum_no in GOK:
		ucak.queue_redraw()
	ucak.visible = Ayar.evren!=64 and not az and d.bolum_no in GOK
	if not az or vakit%3==0:
		dip.queue_redraw()

func _kaydet(p: Vector2, tur: int, sure: int) -> void:
	if iz.size()>=32:
		iz.pop_front()
	iz.append([p.round(),vakit+sure,tur,sure])

func _kiril(p: Vector2, mesafe: float) -> void:
	for h in esya:
		var q: Vector2 = esya[h]
		if q!=Vector2.INF and (q-Vector2(0,9)).distance_squared_to(p)<mesafe*mesafe:
			esya[h]=Vector2.INF
			_sac(q-Vector2(0,10),6,TAS)

func mermi(p: Vector2) -> void:
	if not esya.is_empty():
		_kiril(p,7.5)

func duvar(p: Vector2) -> void:
	if cizik.size()>=16:
		cizik.pop_front()
	cizik.append([p.round(),vakit+180])

func patla(p: Vector2,buyuk: bool) -> void:
	darbe = p
	basinc_sonu = vakit+18
	_kiril(p,46.0 if buyuk else 22.0)
	_sac(p,9 if buyuk else 4,KAR if kar else (YAPRAK if yesil else TAS))

func _sac(p: Vector2,n: int,palet: Array) -> void:
	if Erisim.sakin():
		return
	for i in mini(n,32-kirinti.size()):
		var yon := Vector2.from_angle(-2.9+2.6*float(i)/maxi(n-1,1))
		kirinti.append([p,yon*(1.0+posmod(vakit+i*7,10)*0.17),palet[i%3],vakit+20+i])

func _hd_canli() -> void:
	for l in yaprak:
		var p := Vector2(l.x,l.y)
		var eg := ruzgar+sin(l.x*0.11)*0.65
		for o in d.oyuncular:
			if is_instance_valid(o) and absf(o.global_position.y-p.y)<5:
				var fark: float = p.x-o.global_position.x
				eg += signf(fark)*maxf(0.0,4.0-absf(fark)*0.42)
		if basinc_sonu>vakit and darbe.distance_squared_to(p)<3600:
			eg += signf(p.x-darbe.x)*(basinc_sonu-vakit)*0.28
		var son := p+Vector2(eg,-maxf(1.0,l.z+0.8-absf(eg)*0.7))
		dip.draw_polygon(PackedVector2Array([p-Vector2(0.55,0),p+Vector2(0.55,0),son]),PackedColorArray([renk.darkened(0.5),renk.darkened(0.4),renk.lightened(0.15)]))
	for h in esya:
		var q: Vector2 = esya[h]
		if q==Vector2.INF or not d.ekranda(q,24):
			continue
		CizHD.levha(dip,Rect2(q.x-1.1,q.y-13,2.6,13),Color("b98457"),Color("583a30"),0.6)
		CizHD.cokgen(dip,PackedVector2Array([q+Vector2(-7,-14),q+Vector2(6,-14),q+Vector2(9.5,-10),q+Vector2(6,-6),q+Vector2(-7,-6)]),Color("c98d5c"),Color("7c4b35"),Color("2a1a26"),0.8)
		dip.draw_line(q+Vector2(-6,-11.6),q+Vector2(6.5,-11.8),Color("8a5a3e",0.7),0.4,true)
		dip.draw_line(q+Vector2(-6,-8),q+Vector2(6.2,-7.8),Color("5e3b30",0.7),0.4,true)
		dip.draw_line(q+Vector2(-4.4,-10),q+Vector2(4.4,-10),Color("ffe9b8"),1.1,true)
		dip.draw_polyline(PackedVector2Array([q+Vector2(2.2,-12),q+Vector2(4.6,-10),q+Vector2(2.2,-8)]),Color("ffe9b8"),1.1,true)
		CizHD.pul(dip,q+Vector2(-5.6,-12.6),0.5,Color("d9c9a4"))
	for a in iz:
		var p: Vector2 = a[0]
		var k := float(a[1]-vakit)/float(a[3])
		match a[2]:
			1:
				for j in [-1,1]:
					var q := p+Vector2(j*(1-k)*13,0.5)
					dip.draw_line(q-Vector2(3,0),q+Vector2(3,0),Color(0.8,0.98,1.0,k),0.8,true)
			2:
				for j in [0.0,4.0]:
					dip.draw_set_transform(p+Vector2(j,0.7),0.0,Vector2(1.0,0.36))
					dip.draw_circle(Vector2.ZERO,2.3,Color(0.16,0.30,0.52,0.6*k),true,-1.0,true)
				dip.draw_set_transform(Vector2.ZERO)
			_:
				for j in 3:
					dip.draw_circle(p+Vector2((j-1)*6,-(3+j)*(1-k)),1.2+1.4*(1-k),Color(0.85,0.67,0.46,k*0.4),true,-1.0,true)
	for a in kirinti:
		var q: Vector2 = a[0]
		var u := Vector2.from_angle(float(a[3]-vakit)*0.35)*1.7
		dip.draw_colored_polygon(PackedVector2Array([q-u,q+u.orthogonal()*0.45,q+u,q-u.orthogonal()*0.4]),a[2])
	for a in cizik:
		var p: Vector2 = a[0]
		var g := clampf((a[1]-vakit)/100.0,0.0,1.0)
		dip.draw_circle(p,1.9,Color(0.06,0.05,0.10,0.28*g),true,-1.0,true)
		dip.draw_circle(p,0.9,Color(0.03,0.02,0.06,0.7*g),true,-1.0,true)


func _canli() -> void:
	if Ayar.evren==64:
		_hd_canli()
		return
	for l in yaprak:
		var p := Vector2(l.x,l.y)
		var eg := ruzgar+sin(l.x*0.11)*0.65
		for o in d.oyuncular:
			if is_instance_valid(o) and absf(o.global_position.y-p.y)<5:
				var fark: float = p.x-o.global_position.x
				eg += signf(fark)*maxf(0.0,4.0-absf(fark)*0.42)
		if basinc_sonu>vakit and darbe.distance_squared_to(p)<3600:
			eg += signf(p.x-darbe.x)*(basinc_sonu-vakit)*0.28
		var son := p+Vector2(roundf(eg),-maxf(1,l.z-floorf(absf(eg)*0.7)))
		dip.draw_line(p,son,renk.darkened(0.26),1.0)
		dip.draw_rect(Rect2(son,Vector2.ONE),renk.lightened(0.18))
	for h in esya:
		var q: Vector2 = esya[h]
		if q==Vector2.INF or not d.ekranda(q,24):
			continue
		for r in [[-1,-14,3,14,"33263a"],[0,-12,1,10,"bc8355"],[-7,-14,16,8,"302437"],[-6,-13,14,6,"94603e"],[-6,-13,14,1,"e0aa74"],[-3,-10,8,1,"ffe1a2"],[2,-11,2,3,"ffe1a2"]]:
			dip.draw_rect(Rect2(q+Vector2(r[0],r[1]),Vector2(r[2],r[3])),Color(r[4]))
	for a in iz:
		var p: Vector2 = a[0]
		var k := float(a[1]-vakit)/float(a[3])
		match a[2]:
			1:
				for j in [-1,1]:
					dip.draw_rect(Rect2(p+Vector2(j*roundf((1-k)*13)-3,0),Vector2(6,1)),Color(0.8,0.98,1.0,k))
			2:
				dip.draw_rect(Rect2(p,Vector2(6,2)),Color(0.16,0.30,0.52,0.74*k))
				dip.draw_rect(Rect2(p-Vector2(2,0),Vector2(1,2)),Color(0.13,0.24,0.42,k))
			_:
				for j in 3:
					var q := p+Vector2((j-1)*6,-(3+j)*(1-k)).round()
					dip.draw_rect(Rect2(q,Vector2(2,2)),Color(0.85,0.67,0.46,k*0.78))
	for a in kirinti:
		var q: Vector2 = a[0]
		dip.draw_rect(Rect2(q.round(),Vector2(3,1)),a[2])
	for a in cizik:
		var p: Vector2 = a[0]
		dip.draw_rect(Rect2(p-Vector2(1,1),Vector2(3,3)),Color(0.06,0.05,0.10,clampf((a[1]-vakit)/100.0,0.0,0.48)))

func _gok() -> void:
	var t := posmod(vakit+71*d.bolum_no,660)
	if t>264:
		return
	var cam: Vector2 = d.cam
	for i in 2:
		var yer := cam+Vector2(t*2-30-i*31,52+i*16+sin(t*0.04+i)*5).round()
		for r in [[-13,0,24,3,"263143"],[-6,-4,6,9,"263143"],[-3,-2,10,3,"425266"],[4,-2,3,1,"86b5be"],[-12,-3,2,4,"263143"],[-17,1,5,1,"f69755"]]:
			ucak.draw_rect(Rect2(yer+Vector2(r[0],r[1]),Vector2(r[2],r[3])),Color(Color(r[4]),0.56))
		if t%80<29:
			var a := yer+Vector2(13,2)+Vector2(3,1)*(t%80)
			ucak.draw_line(a,a+Vector2(9,3),Color(1.0,0.76,0.5,0.34),1.0)
