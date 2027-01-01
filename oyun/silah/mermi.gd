## v5 motoru: oyuncu mermisi. Area2D: düşmanın HasarKutusu'na değince
## vurur, zemine değince patlar. Davranışı silahın türüne göre: düz, lazer
## (arka arkaya dizilen parçalar), alev (dalgalanan), güdümlü (en yakın
## hedefe döner), roket (hızlanır, patlayınca çevresini vurur).
## v5.4: şimşek (hızlı ok; vurduğu düşmandan en yakın 3 düşmana sıçrar),
## sekme (yay çizen bomba: zeminde ve duvarda seker, düşmana değince ya da
## üçüncü sekişte patlar, çevresini vurur).
class_name Mermi
extends Area2D

const ROKET_SON_HIZ := 336.0
const ROKET_IVME := 320.0
const GUDUM_DONUS := 6.6            # rad/s
const ROKET_ALAN := 36.0
const ZINCIR_MENZIL := 96.0
const SEKME_YERCEKIMI := 560.0
const SEKME_ALAN := 34.0
## v5.35: seviye 1'de kendi izi olan silah türleri -> iz boyu (düz ve güdümlü zaten izli)
const IZ_BOY_1 := { "roket": 7, "sekme": 5, "simsek": 3 }

var dunya
var sahip                            # ateş eden oyuncu
var veri: SilahVerisi
var hiz := Vector2.ZERO
var hasar := 1
var kizgin := false
var sarmal := 0
var zincirli := false
var asiri := false
var bekle := 0.0                     # lazer parçası: sırası gelene kadar gizli
var omur := 0.0
var hedef: Node2D = null
var kay := Vector2.ZERO              # HD: çizim namludan çıkıp yoluna oturur
var _parlak: Sprite2D
var _giysi: Sprite2D                 # 13.1: dron gövdesinin mermi resmi
var _bitti := false
var _sekis := 0
var _iz: MermiIzi
var _renk := Color.WHITE             # iz ve namlu: silahın ya da mağazadan alınan mermi renginin tonu
const Temas := preload("res://oyun/efekt/temas_izi.gd")
var _delinen := []
var _yuzey := Isabet.METAL           # v5.32: patla() kıvılcımının yüzeyi (isabette belirlenir)


static var _sekiller := {}


static func _sekil(r: float) -> CircleShape2D:
	if not _sekiller.has(r):
		var sh := CircleShape2D.new()
		sh.radius = r
		_sekiller[r] = sh
	return _sekiller[r]


func kur(d, s, v: SilahVerisi, yon: Vector2, k: bool, gecikme := 0.0) -> void:
	dunya = d
	sahip = s
	veri = v
	hiz = yon.normalized() * v.hiz
	hasar = v.hasar + (1 if k else 0)
	hiz.y -= v.dusus * 0.16           # yay önce hafif yükselir
	kizgin = k
	bekle = gecikme
	collision_layer = Katman.bit(Katman.OYUNCU_MERMI)
	collision_mask = Katman.maske([Katman.DUSMAN_HASAR, Katman.ZEMIN])
	if v.tur == "sekme":
		# zemine değince patlamaz, seker (kendi denetler)
		collision_mask = Katman.maske([Katman.DUSMAN_HASAR])
		hiz = (yon.normalized() * v.hiz + Vector2(0, -150)).limit_length(v.hiz * 1.3)
	var cs := CollisionShape2D.new()
	cs.shape = _sekil(3.0 if v.tur != "alev" else 6.0)     # v5.62: atış başına yeni Shape yok
	add_child(cs)
	_parlak = Parlak.sprite()
	_renk = Gorunum.ton("b", s.no if s else 0, v.renk)
	if _renk != v.renk:
		_parlak.material = Gorunum.ton_malzeme(_renk)
	add_child(_parlak)

	Parlak.goster(_parlak, v.parlak, hiz)
	_parlak.scale = Vector2.ONE * v.olcek
	area_entered.connect(_alana_degdi)
	body_entered.connect(_yuzeye)
	visible = bekle <= 0.0
	monitoring = bekle <= 0.0


## 13.1: mermiyi dron gövdesinin resmiyle çizer. `yer`: namlunun mermi başlangıcına uzaklığı.
func giydir(govde: String, yer: Vector2) -> void:
	_giysi = DronGovde.mermi(govde)
	_giysi.rotation = hiz.angle()
	_giysi.position = yer
	kay = yer
	_renk = DronGovde.TUR[govde][2]
	_parlak.visible = false
	add_child(_giysi)


func _yuzeye(_b: Node) -> void:
	if _bitti or dunya.gucler and dunya.gucler.sekti(self):
		return
	var yer := global_position + hiz.normalized()*3
	if dunya.cevre_izleri!=null and dunya.fizik.kod_px(yer)!=4:
		dunya.cevre_izleri.duvar(yer)
	var geri := -hiz.normalized()
	# Yansımayı yüzeyin katı eksenine göre çiz. Mermi yönü ve hasarı değişmez.
	if veri.tur == "lazer":
		var enine: bool = dunya.fizik.kod_px(global_position + Vector2(-geri.x * 4.0,0)) in [2,3]
		var normal := Vector2.RIGHT if enine else Vector2.UP
		Temas.birak(dunya,yer,(-geri).bounce(normal),"yansima",veri.renk,0.095)
	if veri.tur == "alev" and dunya.fizik.kod_px(yer) != 4:
		Temas.birak(dunya,yer,-geri,"yanik",veri.renk,1.15)
	if dunya.fizik.kod_px(yer)==4:
		Parcacik.kivilcim(yer,Vector2.UP,4,Color("89deff"))
	elif dunya.tema in ["orman","yaban","tren"] or dunya.bolum_no==1:
		Temas.birak(dunya,yer,-geri,"tahta",Color("c58b47"),0.27)
		Parcacik.kivilcim(yer,geri,3,Color("ce995b"))
	elif dunya.tema in ["col","kalinti","magara","buzul"]:
		Temas.birak(dunya,yer,-geri,"tas",Color("b7adb1"),0.21)
		Parcacik.duman(yer,1,Color("aea39660"))
	else:
		Parcacik.kivilcim(yer,geri,4,Color("ffde8c"))
	patla()


func _physics_process(delta: float) -> void:
	if _bitti:
		return
	if bekle > 0.0:
		bekle -= delta
		if bekle <= 0.0:
			visible = true
			monitoring = true
		return
	omur += delta
	if veri.kimlik == "plazma" and omur >= 0.72:
		patla()
		return
	if veri.omur > 0.0 and omur >= veri.omur:
		Parcacik.kivilcim(global_position, -hiz.normalized(), 1, veri.renk)
		queue_free()
		return
	match veri.tur:
		"gudumlu":
			_gudum(delta)
			if omur > 1.8:
				queue_free()
				return
		"roket":
			hiz = hiz.normalized() * minf(ROKET_SON_HIZ, hiz.length() + ROKET_IVME * delta)
		"sekme":
			hiz.y = minf(hiz.y + SEKME_YERCEKIMI * delta, 360.0)
			if _sek(delta) or omur > 2.4:
				patla()
				return
	hiz.y += veri.dusus * delta
	if sarmal!=0:
		position += hiz.orthogonal().normalized()*sarmal*10.0*(sin(omur*24)-sin((omur-delta)*24))
	position += hiz * delta
	if dunya.cevre_izleri!=null:
		dunya.cevre_izleri.mermi(global_position)
	# bir alana girip de henüz vurmadıysa (patronun kaba kutusu) her kare yeniden dene
	for a in get_overlapping_areas():
		_alana_degdi(a)
		if _bitti:
			return
	if not dunya.ekranda(global_position, 8.0):
		Kacan.birak(self, hiz, _giysi if _giysi else _parlak)
		queue_free()
		return
	Parlak.goster(_parlak, veri.parlak, hiz)
	_parlak.position = kay * maxf(0.0, 1.0 - omur * 8.0)
	_parlak.scale = Vector2.ONE * veri.olcek
	if _giysi:
		_giysi.position = _parlak.position
		_parlak.visible = false      # Parlak.goster yeniden açar
	if asiri:
		_parlak.modulate = Color(0.62,1.65,1.58)
	elif veri.seviye >= 2 and not kizgin:
		# 2: daha parlak, 3: altın sarısı çekirdek ve iz
		_parlak.modulate = Color(1.25, 1.25, 1.25) if veri.seviye == 2 else Color(1.45, 1.3, 0.85)
	if veri.seviye == 3 and Engine.get_physics_frames() % 3 == 0 and veri.tur != "lazer":
		Parcacik.kivilcim(global_position, -hiz.normalized(), 1, Color(1.0, 0.85, 0.45))
	# v5.5: seviye 2'de kısa, 3'te uzun ve altın renkli iz (lazerin ışını zaten uzun)
	# v5.32: seviye 1'de de hızlı mermilere (düz, güdümlü) silah renginde kısa, ince iz
	# v5.35: roket / bomba / şimşek de seviye 1'de kendi izini taşır (silah kimliği)
	var kimlik_izi: bool = veri.seviye == 1 and IZ_BOY_1.has(veri.tur)
	if asiri or veri.seviye >= 2 or veri.tur in ["duz","lazer"] or veri.tur == "gudumlu" or kimlik_izi:
		if _iz == null:
			_iz = MermiIzi.new()
			_iz.renk = _renk
			_iz.altin = veri.seviye >= 3
			_iz.boy = IZ_BOY_1.get(veri.tur, 3) if veri.seviye == 1 else (4 if veri.seviye == 2 else 8)
			_iz.kalin = veri.olcek * (1.0 if veri.seviye == 1 else 2.0)
			_iz.guc = 0.7 if veri.seviye == 1 else 1.0
			if asiri or veri.tur == "lazer":
				_iz.renk = Color("54ffed") if asiri else _renk
				_iz.boy = 5 + veri.seviye
				_iz.kalin = 1.5 + veri.seviye*0.45
			dunya.efektler.add_child(_iz)
		_iz.ekle(global_position + _parlak.position)
	_kimlik_dumani()
	if veri.kimlik == "plazma":
		_parlak.scale *= 1.0 + 0.22 * sin(omur * 18.0)
		_parlak.modulate = Color(0.50,1.28,1.48)
	if veri.tur == "alev":
		if dunya.frame % 3 == 0:
			Temas.birak(dunya,global_position,hiz,"ates",veri.renk,0.17)
		_parlak.scale = Vector2.ONE * veri.olcek * (1.0 + 0.15 * sin(omur * 48.0))
	elif veri.tur == "simsek":
		_parlak.modulate = Color(0.7, 1.0, 1.0) * (1.2 + 0.4 * sin(omur * 90.0))
	elif veri.tur == "sekme":
		_parlak.rotation = omur * 14.0
	if kizgin:
		_parlak.modulate = Color(1.0, 0.62, 0.38)


func _alana_degdi(a: Area2D) -> void:
	if _bitti:
		return
	var hk = a.get_meta("hasar_kutusu", null)
	if hk == null or not is_instance_valid(hk):
		return
	if hk in _delinen:
		return
	Isabet.sekme_bayragi = false
	if hk.vur(dunya.gucler.hasar(self, hk) if dunya.gucler else hasar, self):
		dunya.isabet += 1
		if sahip != null:
			dunya.oyuncu_say(sahip.no, "isabet")
			if sahip is Oyuncu and not Isabet.sekme_bayragi:
				sahip.zincir_artir()
		# v5.32: yüzeye göre renkli, mermi yönünün tersine saçılan kıvılcım
		_yuzey = Isabet.KALKAN if Isabet.sekme_bayragi else Isabet.yuzey(hk)
		Isabet.sekme_bayragi = false
		if _yuzey == Isabet.KALKAN or (_yuzey == Isabet.METAL and hk.get("patron") == true):
			Temas.birak(dunya,global_position,hiz,"zirh",Color("9aaabb"),0.26)
		elif _yuzey == Isabet.ORGANIK:
			Temas.birak(dunya,global_position,hiz,"organik",Color("d68663"),0.16)
		if veri.kimlik == "yayilim" and _yuzey != Isabet.KALKAN:
			Temas.birak(dunya,global_position,hiz,"yayilim",Color("ffd994"),0.14)
		if veri.kimlik == "plazma":
			_delinen.append(hk)
		var durdur: bool = veri.kimlik == "keskin" and (_yuzey == Isabet.KALKAN or _delinen.size() >= veri.seviye)
		if veri.delici and hk.get("patron") != true and not durdur:
			Temas.birak(dunya,global_position,hiz,"delici",Color("bcffff"),0.135)
			# lazer 3: delip geçer
			_delinen.append(hk)
			_vurus_efekti()
			return
		if dunya.denetci and hk is Dusman:
			dunya.denetci.dusman_vuruldu(dunya, hk)
		if veri.tur == "simsek":
			_zincir(hk)
		if dunya.gucler and _yuzey != Isabet.KALKAN and dunya.gucler.vurdu(self, hk):
			_vurus_efekti()
			return
		patla()


func patla() -> void:
	if _bitti:
		return
	_bitti = true
	if veri.kimlik == "plazma":
		# İlk hedef doğrudan hasarı aldı. Aynı hedefi iki kere vurma;
		# duvarın arkasına geçen bir alan hasarı üretme.
		var merkez_p := global_position - hiz.normalized() * 4.0
		Temas.birak(dunya,global_position,hiz,"basinc",veri.renk,0.18)
		_vurus_efekti()
		for aday in dunya.alan_icindeki_hedefler(merkez_p,veri.alan):
			if aday in _delinen or merkez_p.distance_to(aday.global_position) > veri.alan:
				continue
			var isin := PhysicsRayQueryParameters2D.create(merkez_p,aday.global_position,Katman.bit(Katman.ZEMIN))
			isin.hit_from_inside = true
			if get_world_2d().direct_space_state.intersect_ray(isin).is_empty():
				aday.vur(1 if veri.seviye < 3 else 2,self)
	elif veri.tur == "roket":
		Temas.birak(dunya,global_position,hiz,"basinc",Color("ffbd70"),0.21)
		dunya.patlama(global_position, true)
		_vurus_efekti()
		for a in dunya.alan_icindeki_hedefler(global_position, veri.alan if veri.alan > 0.0 else ROKET_ALAN):
			if a is Dusman and a.tur in ["soldier","orumcek_bot","uzayli"] and not a.can.zirhli:
				a.savrul = 150.0 if a.global_position.x >= global_position.x else -150.0
			a.vur(1, self)
	elif veri.tur == "sekme":
		dunya.patlama(global_position, veri.seviye >= 2)
		dunya.ses("explosion")
		hiz = Vector2.DOWN
		_vurus_efekti()
		var alan_: float = veri.alan if veri.alan > 0.0 else SEKME_ALAN
		for a in dunya.alan_icindeki_hedefler(global_position, alan_):
			a.vur(2, self)
		if zincirli:
			# En fazla iki ikincil patlama. Aynı hedef zincirde tekrar vurulmaz.
			var merkez := global_position
			var gorulen: Array = dunya.alan_icindeki_hedefler(merkez,alan_)
			for adim in 2:
				var sonraki = null
				var uzak := 72.0
				for e in dunya.alan_icindeki_hedefler(merkez,60):
					if e in gorulen or e.global_position.distance_to(merkez)>=uzak:
						continue
					var q := PhysicsRayQueryParameters2D.create(merkez,e.global_position,Katman.bit(Katman.ZEMIN))
					if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
						sonraki = e
						uzak = e.global_position.distance_to(merkez)
				if sonraki==null:
					break
				merkez = sonraki.global_position
				gorulen.append(sonraki)
				dunya.patlama(merkez,false)
				sonraki.vur(1,self)
		if veri.parcala:
			# bomba 3: üç küçük patlama daha
			for k in 3:
				var p := global_position + Vector2.from_angle(-PI / 2.0 + (k - 1) * 0.9) * 26.0
				dunya.patlama(p, false)
				for a in dunya.alan_icindeki_hedefler(p, 22.0):
					a.vur(1, self)
	else:
		_vurus_efekti()
		if _giysi:
			Parcacik.kivilcim(global_position, -hiz.normalized(), 5, _renk)
	queue_free()


## v5.35: silah kimliği: mermiden saçılan duman / kor (HD parçacıkları; klasikte
## yalnızca MermiIzi görünür). Roket kalın gri duman + kor, bomba ince koyu duman,
## güdümlü açık, kısa itki dumanı. Parçacık tavanı Parcacik.EN_FAZLA'dır.
func _kimlik_dumani() -> void:
	var f := Engine.get_physics_frames()
	if hiz == Vector2.ZERO:
		return
	var geri := -hiz.normalized()
	match veri.tur:
		"roket":
			if f % 2 == 0:
				Parcacik.kivilcim(global_position + geri * 5.0, geri, 1, veri.renk)
			if f % 3 == 0:
				Parcacik.duman(global_position + geri * 6.0, 1, Color(0.45, 0.43, 0.48, 0.35))
		"sekme":
			if f % 4 == 0:
				Parcacik.duman(global_position + geri * 3.0, 1, Color(0.3, 0.28, 0.3, 0.45))
		"gudumlu":
			if f % 4 == 0:
				Parcacik.duman(global_position + geri * 4.0, 1, Color(0.8, 0.9, 0.75, 0.3))


## v5.32: isabet / zemin kıvılcımı: silaha ve seviyeye göre parça sayısı,
## mermi yönünün tersine saçılma (Isabet, Parcacik.vurus).
func _vurus_efekti() -> void:
	if not Erisim.sakin() and not Erisim.yumusak():
		var sure := 0.21 if veri.kimlik in ["roket","plazma","alev","sekme"] else 0.14
		Temas.birak(dunya,global_position,hiz,"hd_"+veri.kimlik,veri.renk,sure)
	if veri.tur == "lazer":
		Parcacik.kivilcim(global_position,-hiz.normalized(),3,veri.renk)
	if veri.tur == "roket":
		dunya.salla(0.13)
		Parcacik.kivilcim(global_position,Vector2.UP,8,Color("ffc560"))
	var yon := -hiz.normalized() if hiz != Vector2.ZERO else Vector2.UP
	dunya.isabet_efekti(global_position, yon, _yuzey, Isabet.parca_sayisi(veri.kimlik, veri.seviye),
		Isabet.SILAH_OLCEK.get(veri.kimlik, 1.0))


func _gudum(delta: float) -> void:
	if hedef == null or not is_instance_valid(hedef):
		hedef = dunya.en_yakin_hedef(global_position, hiz, 260.0)
	if hedef == null:
		return
	var istenen := (hedef.global_position - global_position).angle()
	var a := hiz.angle()
	a += clampf(wrapf(istenen - a, -PI, PI), -GUDUM_DONUS * delta, GUDUM_DONUS * delta)
	hiz = Vector2.from_angle(a) * veri.hiz


## v5.4 sekmeli bomba: bu karede bir şeye çarpacaksa seker. Üçüncü sekişte
## (ya da suya / lava düşünce) true: patlasın.
func _sek(delta: float) -> bool:
	var fz = dunya.fizik
	var sonraki := global_position + hiz * delta
	var alt: int = fz.kod_px(sonraki + Vector2(0, 3))
	var on: int = fz.kod_px(sonraki + Vector2(signf(hiz.x) * 3.0, -2))
	if hiz.y > 0.0 and (alt == 2 or alt == 1 or alt >= 6):
		_sekis += 1
		hiz.y = -absf(hiz.y) * 0.62
		hiz.x *= 0.85
		dunya.ses("land")
		Parcacik.kivilcim(global_position + Vector2(0, 3), Vector2.UP, 3, Color(1.0, 0.85, 0.5))
	elif alt == 4:
		return true
	if on == 2:
		hiz.x = -hiz.x * 0.7
		_sekis += 1
	return _sekis >= veri.sekme


## v5.4 zincir şimşek: vurulan düşmandan en yakın düşmanlara sıçrar.
func _zincir(ilk) -> void:
	var noktalar := [global_position]
	var vurulan := [ilk]
	var son = ilk
	for i in veri.zincir:
		var best = null
		var bd := ZINCIR_MENZIL
		for e in dunya.get_tree().get_nodes_in_group("hedef"):
			if e in vurulan or not is_instance_valid(e) or not e.has_method("vurulabilir") or not e.vurulabilir():
				continue
			var dd: float = e.global_position.distance_to(son.global_position)
			if dd < bd:
				bd = dd
				best = e
		if best == null:
			break
		best.vur(1, self)
		dunya.isabet += 1
		if sahip != null:
			dunya.oyuncu_say(sahip.no, "isabet")
		vurulan.append(best)
		Temas.birak(dunya,best.global_position,hiz,"zincir",veri.renk,0.15)
		noktalar.append(best.global_position)
		son = best
	if noktalar.size() > 1:
		var ef := ZincirIz.new()
		ef.noktalar = noktalar
		dunya.efektler.add_child(ef)
		dunya.ses("zincir")
	Skor.olay("zincir", noktalar.size() - 1)


## Şimşeğin çatallı izi (kısa süre görünür).
class ZincirIz extends Node2D:
	var noktalar: Array = []
	var _t := 0.18
	var _yenileme := 0.0
	var _rng := RandomNumberGenerator.new()
	var _cizgiler: Array = []

	func _ready() -> void:
		_yeniden()

	func _yeniden() -> void:
		_cizgiler.clear()
		for i in range(noktalar.size() - 1):
			var a: Vector2 = noktalar[i]
			var b: Vector2 = noktalar[i + 1]
			var pts := PackedVector2Array([a])
			var n := maxi(3, int(a.distance_to(b) / 9.0))
			var dik := (b - a).orthogonal().normalized()
			for k in range(1, n):
				pts.append(a.lerp(b, float(k) / n) + dik * _rng.randf_range(-5.0, 5.0))
			pts.append(b)
			_cizgiler.append(pts)

	func _process(delta: float) -> void:
		_t -= delta
		if _t <= 0.0:
			queue_free()
			return
		# Her üç fizik adımında bir, ekranın tazelemesinden bağımsız 20 Hz.
		_yenileme += delta
		if _yenileme >= 0.05:
			_yenileme = fmod(_yenileme, 0.05)
			_yeniden()
		queue_redraw()

	func _draw() -> void:
		var a := clampf(_t / 0.18, 0.0, 1.0)
		for pts in _cizgiler:
			draw_polyline(pts, Color(0.35, 0.8, 1.0, 0.55 * a), 3.0)
			draw_polyline(pts, Color(0.85, 1.0, 1.0, a), 1.0)


func _exit_tree() -> void:
	if _iz and is_instance_valid(_iz):
		_iz.birak()


## v5.5: güçlenmiş merminin arkasındaki iz (mermi gidince kendi söner).
class MermiIzi extends Node2D:
	var renk := Color.WHITE
	var altin := false
	var boy := 4
	var kalin := 2.0
	var guc := 1.0                   # v5.32: seviye 1 izi daha sönük
	var _p := PackedVector2Array()
	var _sonuyor := -1.0

	func ekle(p: Vector2) -> void:
		_p.append(p)
		if _p.size() > boy:
			_p.remove_at(0)
		queue_redraw()

	func birak() -> void:
		_sonuyor = 0.12

	# Noktalar fizik adımında eklenir ve aynı hızda geri çekilir.
	func _physics_process(delta: float) -> void:
		if _sonuyor >= 0.0:
			_sonuyor -= delta
			if _p.size() > 1:
				_p.remove_at(0)
			queue_redraw()
			if _sonuyor < 0.0 or _p.size() < 2:
				queue_free()

	func _draw() -> void:
		var n := _p.size()
		if n < 2:
			return
		for i in range(1, n):
			var k := float(i) / n
			var dis := Color(renk, 0.55 * k * guc)
			draw_line(_p[i - 1], _p[i], dis, kalin * (0.4 + 0.6 * k) + 1.0)
			if altin:
				draw_line(_p[i - 1], _p[i], Color(1.0, 0.9, 0.5, 0.8 * k), maxf(1.0, kalin * 0.5 * k))
