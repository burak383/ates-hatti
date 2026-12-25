## Koşan asker. attrs bit 0: 1 sağa koşar (soldan girer), 0 sola; bit 1:
## indikten sonra oyuncuya döner; bit 7: kapıdan çıktı (asker kapısı).
## Godot fiziğiyle yürür; alçak duvarı zıplar, yüksek duvarda döner (üç
## kez dönen patlar), kenardan atlar (oyuncu yukarıdaysa daha yükseğe).
extends Dusman

const KOS := 69.0
const HAVADA := 54.0
const SEKME := -48.0
const ZIPLA := -126.0
const DUVAR := -198.0
const YERCEKIMI := 396.0
const KARELER := [0x1b, 0x1c, 0x1d, 0x1e, 0x1f, 0x1c]

# Rol hareketleri tek kullanımlık. Halat yalnız açık alana iner.
enum Rol { PIYADE, KALKAN, SAGLIK, KOMUTAN, HALAT, KANAT }
var rol := Rol.PIYADE
var _kullandi := false
var _halat := 0
var _emir := 0
var _yas := 0

var _tut := 0
var _siper := false
var _saglik_hedefi
var _atlama := 0
var _uyardi := false
var _uyari := 0
var _telsiz := 0
# 12.28: bazı askerler durup nişan alır, yanından geçilince geri döner, önden gelen mermiyi zıplayıp savuşturur
const NISAN := 30
const NAMLU := Vector2(17, -11)
var _atici := false
var _nisan := 0
var _mermi := 0
var _ates_ara := 40
var _ates_iz := 0
var _dondu := false
var _savustu := false

func _birlik() -> void:
	_yas += 1
	_emir = maxi(0,_emir-1)
	_telsiz = maxi(0,_telsiz-1)
	_uyari = maxi(0,_uyari-1)
	_ates_ara = maxi(0,_ates_ara-1)
	if _havada or not is_on_floor():
		_tut = 0
		_atlama = 0
		_nisan = 0
		return
	if _atlama>0:
		_atlama -= 1
		if _atlama==0:
			# Atılmayı önceden belli et. Önü kapandıysa atlamadan ilerle.
			if not dunya.yol_dolu(self,1.0 if _sag() else -1.0,37) and not test_move(global_transform,Vector2.UP*52):
				attrs |= 2
				_zipla(DUVAR)
		return
	if _nisan>0:
		return
	if _tut>0:
		_tut -= 1
		if rol==Rol.KALKAN and _kullandi:
			_tut = 0
		if _tut==0 and rol==Rol.SAGLIK and is_instance_valid(_saglik_hedefi):
			var e = _saglik_hedefi
			if not e.olu and not e.has_meta("ilk_yardim") and e.can.kalan>0 and e.can.kalan<e.can.en_cok and e.global_position.distance_to(global_position)<112 and Takim.goruyor(self,e.global_position):
				e.can.kalan += 1
				e.set_meta("ilk_yardim",true)
				dunya.yazi("+1",e.global_position-Vector2(0,18),Color("63ffb0"))
				_kullandi = true
			_saglik_hedefi = null
		return
	if _yas%6!=0:
		return
	var o = en_yakin_oyuncu()
	if not o:
		return
	var yon := 1.0 if _sag() else -1.0
	var dx:float = yon*(o.global_position.x-global_position.x)
	var dy := absf(o.global_position.y-global_position.y)
	if not _uyardi and dx>18 and dx<62 and dy<34:
		_uyardi = true
		_uyari = 16
	if not _dondu and _yas>40 and dx<-70 and dx>-190 and dy<30:
		_dondu = true
		if randf()<0.5*Takim.zeka() and Takim.guvenli(self,-yon,40):
			attrs ^= 1
			_yuz()
			return
	if not _savustu and Takim.tehdit(self)*yon<0:
		_savustu = true
		if randf()<0.35*Takim.zeka() and not test_move(global_transform,Vector2.UP*40):
			_zipla(ZIPLA)
			return
	if _atici and _ates_ara==0 and dx>78 and dx<210 and dy<26 and Takim.goruyor(self,hedef_noktasi(o)):
		_nisan = NISAN
		_mermi = 2 if Ayar.zorluk==Ayar.ZOR else 1
		return
	if _kullandi:
		return
	match rol:
		Rol.KALKAN:
			if not _siper and dx>52 and dx<205 and dy<36 and Takim.dost(self,false,yon)!=null:
				_siper = true
				_tut = 30
		Rol.SAGLIK:
			_saglik_hedefi = Takim.dost(self,true)
			if _saglik_hedefi:
				_tut = 15
		Rol.KOMUTAN:
			if _yas%12==0 and Takim.takviye(self):
				_telsiz = 28
				_kullandi = true
				return
			for e in get_tree().get_nodes_in_group("dusman"):
				if e!=self and e is Dusman and e.dunya==dunya and e.tur=="soldier" and not e.olu and e.global_position.distance_to(global_position)<108:
					e._emir = 60
					_telsiz = 28
					_kullandi = true
					break
		Rol.KANAT:
			# Bu yayda yatay mesafe 54 px. Oyuncunun arkasına inebiliyorsa kullan.
			if dx<19 or dx>50 or dy>28 or test_move(global_transform,Vector2.UP*52):
				return
			var zemin: float = dunya.fizik.zemin_y(global_position.x+yon*54,global_position.y-20)
			if absf(zemin-global_position.y-15)<9 and not dunya.yol_dolu(self,yon,74):
				_kullandi = true
				_atlama = 10
				_uyari = 0

## Durup nişan alır, namlusu parlayınca atar, sonra koşusuna döner.
func _nisan_al() -> void:
	_nisan -= 1
	_ates_iz = maxi(0,_ates_iz-1)
	queue_redraw()
	if _nisan>0:
		return
	_mermi -= 1
	if _mermi>=0 and dunya.ates_sirasi(self) and nisanla_ates(global_position+NAMLU*Vector2(1 if _sag() else -1,1),2,_mermi==0):
		_ates_iz = 5
	else:
		_mermi = -1
	_nisan = 14 if _mermi>=0 else 0
	if _mermi<0:
		_ates_ara = ates_arasi(150)


func _isaret() -> void:
	if _nisan>0 and _nisan<15 and _mermi>0:
		CizHD.blok(self,Rect2(NAMLU*Vector2(1 if _sag() else -1,1)-Vector2(1.5,1.5),Vector2(3,3)),Color("ffcb65") if _nisan>6 else Color("ff7835"))
	var yon := 1.0 if _sag() else -1.0
	if _uyari>0 or _atlama>0:
		Takim.hamle_isareti(self,yon,maxi(_uyari,_atlama))
	if _telsiz>0:
		for i in 3:
			var p := Vector2(yon*5,-21)
			var yaricap := float(4+i*3)
			var aci := 0. if yon>0 else PI
			draw_arc(p,yaricap,aci-0.74,aci+0.74,6,Color("ffce74"),1.5)
	if _tut>0 and rol==Rol.SAGLIK and is_instance_valid(_saglik_hedefi):
		var son := to_local(_saglik_hedefi.global_position)+Vector2(0,-13)
		var nokta := Vector2(0,-10).lerp(son,1.-float(_tut)/15.)
		CizHD.blok(self,Rect2(nokta-Vector2(2,0),Vector2(5,1)),Color("75ffcb"))
		CizHD.blok(self,Rect2(nokta-Vector2(0,2),Vector2(1,5)),Color("75ffcb"))


func vur(miktar:int,kaynak=null) -> bool:
	if rol==Rol.KALKAN and not _kullandi and not olu and kaynak is Mermi and kaynak.hiz.x*(1 if _sag() else -1)<0 and kaynak.veri.tur=="duz":
		_kullandi = true
		Parcacik.kivilcim(global_position,Vector2.UP,4,Color("80daff"))
		queue_redraw()
		if miktar<=1:
			return true
		miktar -= 1
	return super.vur(miktar,kaynak)

func _draw() -> void:
	if olu:
		return
	_isaret()
	if rol==Rol.PIYADE and _emir==0:
		return
	var yon := 1 if _sag() else -1
	if _halat>0:
		draw_line(Vector2(0,-6),Vector2(0,-80),Color("b19b76"),2)
	if rol==Rol.KALKAN and not _kullandi:
		CizHD.blok(self,Rect2(yon*11-2,-9,4,19),Color("223653"))
		CizHD.blok(self,Rect2(yon*12,-8,1,16),Color("72ddff"))
	elif rol==Rol.SAGLIK and not _kullandi:
		CizHD.blok(self,Rect2(-4,-18,8,2),Color("62ffc0"))
		CizHD.blok(self,Rect2(-1,-21,2,8),Color("62ffc0"))
	elif rol==Rol.KOMUTAN or _emir>0:
		for i in 2:
			draw_line(Vector2(-4,-18-i*3),Vector2(0,-16-i*3),Color("ffbe51"),2)
			draw_line(Vector2(0,-16-i*3),Vector2(4,-18-i*3),Color("ffbe51"),2)
	elif rol==Rol.KANAT:
		CizHD.blok(self,Rect2(-5,-13,9,2),Color("ee5555"))

var _kapidan := false
var _donus := 3
var _havada := false
var _kare := 0
var _kare_t := 0
var _engel_atlama := false
var _ilk_hiz := 216.0
var _inis := 0

func kare_anahtari(k: int, a: int) -> String:
	if (k == 0x20 or (_inis > 0 and k in KARELER)) and not olu:
		# Kısa sekme de uzun sıçrama da aynı pozlardan geçer.
		var oran := velocity.y / _ilk_hiz
		var faz := 4
		if _inis == 0:
			if oran < -0.60:
				faz = 0
			elif oran < -0.20:
				faz = 1
			elif oran < 0.20:
				faz = 2
			elif oran < 0.62:
				faz = 3
		var ad := "%s_sicra_%d" % [dunya.dusman_seti,faz]
		if Sprites.has(ad):
			return ad
		return super.kare_anahtari(0x1c,a)
	return super.kare_anahtari(k,a)


func govde_pozu() -> float:
	if _atlama>0:
		return 0.16
	if _tut>0:
		return -0.06
	if _inis > 0:
		return [-0.02, 0.02, 0.10, 0.075][_inis-1]
	if _havada:
		return clampf(-velocity.y / 2800.0,-0.055,0.065)
	return 0.055 if absf(velocity.x) > 5 else 0.0


func kur() -> void:
	_kapidan = attrs & 0x80 != 0
	attrs &= 0x7f
	puan = 200
	kutular(2)
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	var cs := CollisionShape2D.new()
	var sh := CapsuleShape2D.new()
	sh.radius = 5.0
	sh.height = 28.0
	cs.shape = sh
	cs.position = Vector2(0, 1)
	add_child(cs)
	if _sag() and not _kapidan:
		global_position.x = dunya.cam.x + 16.0
	yere_otur()
	if not _kapidan and dunya.bolum_no>=2:
		var tip := posmod(floori(global_position.x/16)+dunya.bolum_no*3,11)
		if tip in [1,2,3,4,5]:
			rol = tip
		_atici = rol in [Rol.PIYADE,Rol.KOMUTAN] and randf()<0.6*Takim.zeka()
		if rol==Rol.HALAT:
			var yakin = en_yakin_oyuncu()
			if yakin and absf(yakin.global_position.x-global_position.x)>118 and not test_move(global_transform,Vector2.UP*54):
				global_position.y -= 54
				_halat = 27
			else:
				rol = Rol.PIYADE
	kod = 0x1c
	_yuz()


func _sag() -> bool:
	return attrs & 1 == 1


func _yuz() -> void:
	kod_attr = 3 | (0 if _sag() else 64)


func davran(delta: float) -> void:
	var son_isaret := _uyari>0 or _emir>0
	if _halat>0:
		queue_redraw()
		_halat -= 1
		kod = 0x20
		if move_and_collide(Vector2.DOWN*2):
			_halat = 0
		return
	_birlik()
	if rol!=Rol.PIYADE or son_isaret or _uyari>0:
		queue_redraw()
	if _nisan>0:
		_nisan_al()
	if _tut>0 or _atlama>0 or _nisan>0:
		kod = 0x1c
		yuru(0,0,delta)
		return
	_inis = maxi(0,_inis-1)
	var yon := 1.0 if _sag() else -1.0
	if _havada:
		kod = 0x20
		velocity.y += YERCEKIMI * delta
		velocity.x = (KOS if _engel_atlama else HAVADA) * yon
		move_and_slide()
		if is_on_floor() and velocity.y >= 0.0:
			_havada = false
			_inis = 4
			_engel_atlama = false
			kod = KARELER[_kare]
			if attrs & 2:
				attrs = (attrs & 0xfc) | 2 | (0 if oyuncu_solda() else 1)
				_yuz()
		return
	# Yan yana giren iki çizim yerine, öndeki nöbetçinin / kutunun
	# üzerinden yay çiz. Arada tavan veya güvensiz iniş varsa yön değiştir.
	if is_on_floor() and dunya.yol_dolu(self,yon,37):
		var ayak := global_position + Vector2(0,15)
		var uygun := true
		for u in [12,36,58,74]:
			var x: float = ayak.x + yon*u
			for h in [32,54,80]:
				if dunya.fizik.kod_px(Vector2(x,ayak.y-h)) in [2,3]:
					uygun = false
		var inis := ayak + Vector2(yon*74,4)
		if uygun and dunya.fizik.kod_px(inis) in [1,2,3]:
			_engel_atlama = true
			_zipla(-216.0)
			kod = 0x20
			return
		attrs ^= 1
		_yuz()
		yon = -yon
	velocity.x = KOS * yon * (1.12 if _emir>0 else 1.0)
	velocity.y = maxf(velocity.y, 0.0) + YERCEKIMI * delta
	move_and_slide()
	if is_on_wall():
		# alçak duvar mı? (iki hücre yukarısı boşsa üstünden zıpla)
		var on := global_position + Vector2(16.0 * yon, -32.0)
		if not dunya.fizik.kati_mi(floori(on.x) >> 4, floori(on.y) >> 4):
			_zipla(DUVAR)
			return
		attrs ^= 1
		_yuz()
		_donus -= 1
		if _donus <= 0:
			patla()
		return
	if not is_on_floor():
		# kenardan koştu: atla, oyuncu yukarıdaysa yükseğe
		var o = en_yakin_oyuncu()
		var vy := SEKME
		if o:
			var dy: float = global_position.y + 18.0 - o.global_position.y
			if dy >= 16.0 or (dy <= -16.0 and randf() < 0.5):
				vy = ZIPLA
		_zipla(vy)
		return
	# v5.20: suya inen asker suda dikilip kalmaz; kıvılcımla yok olur.
	# (col_at kodu 4 = su)
	if dunya.col_at(global_position.x, global_position.y + 12.0) == 4:
		Parcacik.kivilcim(global_position + Vector2(0, 10), Vector2.UP, 8, Color(0.6, 0.85, 1.0))
		olu = true
		_kutulari_kapat()
		queue_free()
		return
	_kare_t += 1
	if _kare_t >= 7:
		_kare_t = 0
		_kare = (_kare + 1) % KARELER.size()
	kod = KARELER[_kare]


func _zipla(vy: float) -> void:
	kod = 0x20
	_inis = 0
	_ilk_hiz = maxf(1.0,absf(vy))
	velocity.y = vy
	_havada = true


func oldu() -> void:
	queue_redraw()
	velocity = Vector2.ZERO
	dusus_baslat(0x1c)

# Zırhlı asker atlası; ölüm kareleriyle (dusme05, olum10) aynı karakter. Gövde eksenleri ve
# tabanlar atlas koordinatlarında, tüm pozlarda ölçek sabit.
const HD_PIYADE := preload("res://assets/hd/piyade.png")
const EKSEN := [140,448,770,1090,146,459,778,1091,133,455,764,1083,136,428,727,1060]
const TABAN := [302,302,302,301,613,611,613,613,932,925,886,914,1240,1240,1240,1240]
const ADIM := [0,4,6,7,2,1,3,5]
var _piyade: Sprite2D

func _ciz() -> void:
	super._ciz()
	if _piyade:
		_piyade.hide()
	if olu or not sprite.visible or _dusus_t >= 0.0:
		return
	if _piyade == null:
		_piyade = Sprite2D.new()
		_piyade.texture = HD_PIYADE
		_piyade.centered = false
		_piyade.region_enabled = true
		_piyade.region_filter_clip_enabled = true
		_piyade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if bulasik:
			_piyade.material = sprite.material
		add_child(_piyade)
	var n: int = ADIM[(int(dunya.frame * 2 / 11) + int(get_instance_id() % 8)) % 8]
	if _inis > 0:
		n = 12
	elif _havada or _halat > 0:
		var vy := velocity.y / _ilk_hiz
		n = 8 if vy < -0.60 else (9 if vy < -0.20 else (10 if vy < 0.20 else 11))
	elif _darbe_kare > 0:
		n = 15
	elif _ates_iz > 2 and Erisim.flas_kademe() == Erisim.FLAS_NORMAL:
		n = 14
	elif _tut > 0 or _atlama > 0 or absf(velocity.x) < 5.0:
		n = 13
	var ara := AraKare.sec(_piyade, "piyade_%d" % n)
	_piyade.texture = AraKare.atlas("piyade") if ara else HD_PIYADE
	if ara:
		var c: Array = AraKare.tablo["piyade"].capa
		_piyade.region_rect = AraKare.hucre("piyade", ara[1])
		_piyade.offset = -Vector2(c[0], c[1])
	else:
		var x := floori(n % 4 * 313.5)
		var y := floori(floori(n / 4.0) * 313.5)
		_piyade.region_rect = Rect2(x, y, 313, 313)
		_piyade.offset = Vector2(x - EKSEN[n], y - TABAN[n])
	_piyade.position = Vector2(0, 15)
	var ters_dondu := (_piyade.scale.x > 0) != _sag()
	_piyade.scale = Vector2(0.12 if _sag() else -0.12, 0.12)
	if ters_dondu and _piyade.is_inside_tree():
		_piyade.reset_physics_interpolation()
	_piyade.skew = sprite.skew
	_piyade.show()
	sprite.hide()
