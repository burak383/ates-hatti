## Savaş başlamadan önce aynı zemini paylaşan birimleri ayır.
## Kutu yerleri, oyuncu rotası, tırmanışlar, bölüm mekanikleri ve patronlar sabittir.
extends RefCounted

const SABIT := ["grenade_thrower", "sandbag_sniper", "sniper", "turret", "lazer_taret", "yumurta_taret"]
const HAREKETLI := ["soldier", "uzayli", "orumcek_bot"]
const SANDIK := "flying_capsule"
const BOMBACI := "grenade_thrower"
const YUKSEKLIK := 42.0


static func kara(tur: String, a: int) -> bool:
	return tur in SABIT or tur in HAREKETLI or (tur == "yaratik" and (a & 15) in [0,1,3,4,5,8,9])


static func pay(t: String, u: String) -> float:
	if t == SANDIK or u == SANDIK:
		return 112.0 if t == BOMBACI or u == BOMBACI else 80.0
	if t == BOMBACI or u == BOMBACI:
		return 80.0
	if t in SABIT or u in SABIT:
		return 64.0
	return 48.0


static func ayak(f: FizikKurucu, m: Dictionary) -> Vector2:
	var p: Vector2 = m.pos
	var kutu: bool = m.tur == SANDIK
	var y := f.zemin_y(p.x, p.y if kutu else p.y - 9)
	if y != INF and y - p.y < (220.0 if kutu else 95.0):
		p.y = y
	elif not kutu:
		p.y += 15
	return p


static func yakin(p: Vector2, t: String, ayrilan: Array) -> bool:
	for s in ayrilan:
		if absf(s.p.y-p.y) < YUKSEKLIK and absf(s.p.x-p.x) < pay(t,s.t):
			return true
	return false


static func _duz(f: FizikKurucu, p: Vector2) -> bool:
	var x := floori(p.x/16)
	var y := floori(p.y/16)
	if not f.kod(x,y) in [1,2,3] or f.titrek.has(Vector2i(x,y)):
		return false
	for i in [-1,0,1]:
		if f.kod(x+i,y-1) != 0 or f.kod(x+i,y-2) != 0:
			return false
		if f.merdiven.has(Vector2i(x+i,y+1)) or f.merdiven.has(Vector2i(x+i,y-1)):
			return false
		if f.kod(x+i,y) in [1,2,3] and f.lav[y*f.gw+x+i] == 0:
			continue
		return false
	return true


static func _bul(f: FizikKurucu, p: Vector2, tur: String, ayrilan: Array, engel: Array) -> Vector2:
	var aday := Vector2.INF
	var skor := INF
	# Aynı kat tercih edilir. Dik geçitlerde yakındaki bir sahanlığa izin ver.
	var ara := 13 if tur == BOMBACI else 9
	for dy in [0,-1,1,-2,2,-3,3]:
		for dx in range(-ara,ara+1):
			var maliyet := absf(dx) + absf(dy)*3.0 + (0.25 if dx < 0 else 0.0)
			if maliyet >= skor:
				continue
			var q := Vector2(p.x+dx*16, floorf(p.y/16)*16+6+dy*16)
			if q.x < 264 or q.x > (f.gw-10)*16 or not _duz(f,q) or yakin(q,tur,ayrilan):
				continue
			var bos := true
			for b in engel:
				if absf(b.x-q.x) < 48.0 and absf(b.y-q.y) < 42:
					bos = false
					break
			if bos:
				aday = q
				skor = maliyet
	return aday


static func kur(f: FizikKurucu, yerler: Array) -> Dictionary:
	var ayrilan := []
	for p in f.sandiklar:
		ayrilan.append({"t":SANDIK,"p":p})
	var engel := []
	var tasinan := 0
	var seyrek := 0
	var gruplar := [[],[],[],[]]
	for m in yerler:
		if m.tur == SANDIK:
			ayrilan.append({"t": SANDIK, "p":ayak(f,m)})
		elif kara(m.tur,m.attrs):
			var sira := 0 if m.tur == BOMBACI else (1 if m.tur in SABIT else (3 if m.tur == "soldier" else 2))
			gruplar[sira].append(m)
		elif m.tur == "soldier_generator" or m.tur in ["elektrik_zemin","alev_jeti","pres","gaz_bacasi"] or m.tur.begins_with("boss_") or m.tur.begins_with("ara_"):
			engel.append(m.pos + Vector2(0,15))
	for grup in gruplar:
		grup.sort_custom(func(a,b): return a.pos.x < b.pos.x)
		for m in grup:
			var p := ayak(f,m)
			var merdiven := f.merdiven.has(Vector2i(floori(p.x/16),floori(p.y/16)+1))
			if yakin(p,m.tur,ayrilan) or merdiven:
				p = _bul(f,p,m.tur,ayrilan,engel)
				if p == Vector2.INF:
					# Dar bir çıkıntıda ödülü veya geçişi kapatan fazladan devriyeyi koyma.
					yerler.erase(m)
					seyrek += 1
					continue
				m.pos = p - Vector2(0,15)
				tasinan += 1
			ayrilan.append({"t":m.tur,"p":p})
	return {"tasinan":tasinan,"seyrek":seyrek,"ayrilan":ayrilan}
