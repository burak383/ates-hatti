## Düşmanlar yalnız kendi dünyalarındaki görülebilir hedeflere tepki verir.
## Sırayı sahne ağacı belirler. Duvar saatini ve ortak rastgele üreteci kullanma.
extends RefCounted

static func zeka() -> float:
	return float(Ayar.d("zeka"))


## 12.28: oyuncunun `sure` saniye sonra olacağı yer (gövde ortası). Kolayda daha az, zorda tam öngörü.
static func ongoru(kim, o, sure: float, en_cok := 56.0) -> Vector2:
	return kim.hedef_noktasi(o)+Vector2(clampf(o.velocity.x*sure*zeka(),-en_cok,en_cok),0)


## 12.28: gövdeye `sure` saniye içinde değecek düz mermiden kaçış yönü; tehlike yoksa sıfır.
static func kacis(kim, yaricap: float, sure := 0.3) -> Vector2:
	for o in kim.dunya.oyuncular:
		for m in kim.get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % o.no):
			if not m is Mermi or m.dunya!=kim.dunya or m.bekle>0 or m.is_queued_for_deletion() or m.hiz.length_squared()<6400:
				continue
			var uzak: Vector2 = kim.global_position-m.global_position
			var t: float = uzak.dot(m.hiz)/m.hiz.length_squared()
			if t<=0 or t>sure:
				continue
			var iska: Vector2 = uzak-m.hiz*t
			if iska.length()<yaricap:
				return iska.normalized() if iska.length()>1 else m.hiz.orthogonal().normalized()
	return Vector2.ZERO


static func goruyor(kim, p:Vector2, kayma := 0.0) -> bool:
	var bas: Vector2 = kim.global_position+Vector2(kayma,-5)
	var n := ceili(bas.distance_to(p)/8.)
	for i in range(1,n):
		if kim.dunya.fizik.kod_px(bas.lerp(p,float(i)/n)) in [2,3]:
			return false
	return true


# Hedefe 0,28 saniye içinde ulaşacak düz atışın geliş yönü.
static func tehdit(kim) -> float:
	for o in kim.dunya.oyuncular:
		for m in kim.get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % o.no):
			if not m is Mermi or m.dunya!=kim.dunya or m.bekle>0 or m.is_queued_for_deletion():
				continue
			if absf(m.hiz.x)<80 or m.veri.tur!="duz":
				continue
			var uzak: Vector2 = kim.global_position-m.global_position
			var sure: float = uzak.x/m.hiz.x
			if sure>0 and sure<=0.28 and absf(uzak.y-sure*m.hiz.y)<14 and goruyor(kim,m.global_position):
				return signf(m.hiz.x)
	return 0.0


static func guvenli(kim, yon:float, px:float) -> bool:
	if yon==0 or kim.dunya.yol_dolu(kim,yon,px+28):
		return false
	var f: FizikKurucu = kim.dunya.fizik
	var ayak: Vector2 = kim.global_position+Vector2(0,15)
	for u in [px*0.5,px,px+6.]:
		var p := ayak+Vector2(yon*float(u),2)
		var hucre := Vector2i(floori(p.x/16),floori(p.y/16))
		if f.kod_px(p) not in [1,2,3] or f.titrek.has(hucre) or f.lav[hucre.y*f.gw+hucre.x]!=0:
			return false
		if f.kod_px(p-Vector2(0,16))!=0 or f.kod_px(p-Vector2(0,28))!=0:
			return false
	return true


static func dost(kim, yarali:bool, on:float=0):
	var hedef = null
	var en_iyi := INF
	for e in kim.get_tree().get_nodes_in_group("dusman"):
		if e==kim or not e is Dusman or e.olu or e.is_queued_for_deletion() or e.dunya!=kim.dunya:
			continue
		if e.tur not in Dusman.ASKER_TUR:
			continue
		var fark: Vector2 = e.global_position-kim.global_position
		if absf(fark.y)>32 or absf(fark.x)>108 or (on!=0 and fark.x*on > -24):
			continue
		if yarali and (e.can.kalan<=0 or e.can.kalan>=e.can.en_cok or e.has_meta("ilk_yardim")):
			continue
		if fark.length_squared()<en_iyi and goruyor(kim,e.global_position):
			hedef = e
			en_iyi = fark.length_squared()
	return hedef


# Kapının sıradaki ikilisini veya ekranın hemen dışındaki mevcut devriyeyi
# çağırır. Yeni düşman eklemez. Sonraki normal doğumla aynı kotayı kullanır.
static func takviye(kim) -> bool:
	var d = kim.dunya
	if d.patron!=null or d.dusmansiz:
		return false
	for e in kim.get_tree().get_nodes_in_group("dusman"):
		if e is Dusman and e.tur=="soldier_generator" and e.dunya==d and not e.is_queued_for_deletion():
			if e.global_position.distance_to(kim.global_position)<220 and e.cagir():
				return true
	if not d.kalabalik_izni():
		return false
	for s in d._yerler:
		if s.oldu or s.tur!="soldier" or (s.attrs & 1)!=0:
			continue
		var yer: Vector2 = s.pos-d.cam
		if yer.x<=Dunya.VIEW.x+8 or yer.x>Dunya.VIEW.x+37 or yer.y<16 or yer.y>215:
			continue
		if absf(s.pos.y-kim.global_position.y)>52:
			continue
		for e in kim.get_tree().get_nodes_in_group("dusman"):
			if e is Dusman and e.dunya==d and not e.olu and e.global_position.distance_to(s.pos)<46:
				return false
		if d.dogur("soldier",s.pos,s.attrs):
			s.oldu = true
			d.kalabalik_dogdu()
			return true
	return false


# İleri atılmadan önce hareket yönünü ve yaklaşan tehlikeyi göster.
static func hamle_isareti(kim, yon:float, kalan:int) -> void:
	var p := Vector2(yon*14,-19)
	var ton := Color("ffcb65") if kalan>5 else Color("ff9061")
	for i in 2:
		var c := p+Vector2(yon*4*i,0)
		for j in [-1,1]:
			var uc := c+Vector2(-yon*3,j*3)
			kim.draw_line(uc,c,Color("201d33"),3.)
			kim.draw_line(uc,c,ton,1.)
