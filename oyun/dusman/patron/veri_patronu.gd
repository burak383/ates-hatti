## v5 motoru: veriyle tanımlanan patron / ara patron (eski GenelPatron).
## Alt sınıf _kur() içinde resmi (kare kare bir Serit), silahlarını
## (PatronParcasi; resimdeki kutusu ve namlusu) ve saldırılarını kurar;
## gerisi - saldırıları "!" ile haber vermek, can çubukları, silahların tek
## tek patlaması, ölüm - ortaktır.
##
## Saldırılar (her biri hâlâ duran bir silaha bağlı olabilir, bkz. `gerek`):
##   ates     bir namludan nişanlı seriler
##   yelpaze  yelpaze şeklinde mermiler
##   fuze     kırmızı hedef işaretli güdümlü roketler
##   bomba    üstüne savrulan top mermileri
##   lazer    kırmızı uyarı çizgisi, sonra arena boyunca ışın (göğüs
##            hizasında: yat; ayak hizasında: zıpla)
##   hucum    arenayı koşarak geçer (atıl ya da zıpla)
##   sicra    yanına sıçrar; indiği yerden şok dalgaları
##   cagir    yardımcı çağırır (dron, asker...)
##   yagmur   yerde kırmızı işaretler, sonra yukarıdan bir şeyler düşer
##   dalis    (uçan) arenayı alçaktan süpürür
## Uçan patron (ucan) yerin üstünde süzülür. Son silah gidince ölür; son
## patron (son) bölümü bitirir.
##
## v5.19: SALDIRI BİÇİMLERİ. Her saldırının iki ek biçimi vardır; PatronTemel
## her saldırıda `varyant` seçer (0 asıl, 1 ve 2 yeni). Saldırı yöntemleri
## `match varyant` / `if varyant == ...` ile süpürme, kaydırmalı yelpaze,
## roket duvarı, aldatmalı hücum, çift sıçrayış, iki dalga yağmur, gidip
## dönen dalış gibi farklı davranır. `_tekrar` biçimlerin tur / alt sayacıdır
## (her yeni saldırıda 0'lanır, bkz. _next_act).
class_name VeriPatronu
extends PatronTemel

var kopuk := {}      # parça -> HD gövdede kopunca kalan kesik uç (kare pikseli); alev ve duman oradan çıkar
var son := false
var ucan := false
var ucus_y := -78.0
var hiz := 1.4
var kutu := {}
var namlu := {}
var gerek := {}
var ayar := {}
# İlk hamle -> devam hamlesi. İkisi de turda zaten bulunmalıdır.
var zincir: Dictionary = {}
var _devam := ""
var saldiri_1: Array = []
var saldiri_2: Array = []
var yardimci := "drone"
var yagmur_tur := "dusen"
var yagmur_attrs := 1
var hasar_klasor := ""
var hasar_esik := 1
var giris_tur := "dus"
var sabit_yon := false
var kilit := {}
var isabet_derinligi := 76.0
var target_x := 0.0
var _sway := 0.0
var _isaretler: Array = []
var _isin: ColorRect
var _isin_alan: Area2D
var _isin_y := 0.0
var _kalan := 0
var _hedefler: Array = []
var _giris_x := 0.0
var _tekrar := 0    # saldırı biçimlerinin ek sayacı (tekrar / ikinci tur bayrağı)
var sesi := ""                    # 12.25: patronun kendi sesi; doluysa yarı canda _kukre ile evre değiştirir
var gezinti := 0.0                # molada oyuncuya göre yer tutarken yürüme hızı (px/kare)
var suzul := Vector2(30, 8)       # uçan patronun moladaki salınımı
var _kukredi := false


## Bir silah: ad, can (zorluğun patron_can'ı ile çarpılır), resimdeki kutu
## ve namlu.
func parca(ad: String, can_: int, r: Rect2, agiz := Vector2(-1, -1)) -> PatronParcasi:
	var k := float(Ayar.d("patron_can"))
	# ikinci aşamada yeniden karşılaşılan bir ara patron orada daha sağlam
	if dunya and dunya.bolum_no >= 12 and "/ara_" in get_script().resource_path:
		k *= 1.6
	var pp := PatronParcasi.new(ad, maxi(3, roundi(can_ * k)))
	parcalar.append(pp)
	kutu[pp] = r
	namlu[pp] = agiz if agiz.x >= 0 else r.get_center()
	pp.kur(self)
	return pp


func kur() -> void:
	super.kur()
	var toplam := 0
	for pp in parcalar:
		toplam += pp.max_hp
	max_hp = maxi(1, toplam)
	can.kur(max_hp)
	_isin = ColorRect.new()
	_isin.top_level = true
	_isin.visible = false
	_isin.material = ShaderMaterial.new()
	_isin.material.shader = preload("res://oyun/dusman/patron/isin.gdshader")
	add_child(_isin)
	_isin_alan = tehlike(Rect2(0, 0, 1, 1), tur + ":lazer")
	_isin_alan.top_level = true
	for i in 4:
		var m := ColorRect.new()
		m.top_level = true
		m.color = Color("ff4040")
		m.size = Vector2(24, 3)
		Hamle.isaret(m)
		m.visible = false
		add_child(m)
		_isaretler.append(m)


func _giris_basla() -> void:
	if ucan:
		pos.y = dunya.cam.y - 40
		air = false
		return
	match giris_tur:
		"sur":
			_giris_x = pos.x
			pos.x = dunya.cam.x + Dunya.VIEW.x + 140
			air = false
			return
		"yerinde":
			air = false
			_giris_x = 90.0
			return
	super._giris_basla()


func _giris_bitti() -> void:
	evre = 1
	act = "rest"
	t = 40


func _giris() -> void:
	if ucan:
		pos.y = move_toward(pos.y, floor_y + ucus_y, 1.6)
		_play("Idle", 6)
		if absf(pos.y - (floor_y + ucus_y)) < 1.0:
			_giris_bitti()
		return
	match giris_tur:
		"sur":
			_play("Walk", 4)
			pos.x = move_toward(pos.x, _giris_x, 1.4)
			if dunya.frame % 10 == 0:
				dunya.salla(2 / 60.0)
			if absf(pos.x - _giris_x) < 0.5:
				_landed()
				_giris_bitti()
			return
		"yerinde":
			_play("Idle", 8)
			_giris_x -= 1.0
			alpha = clampf(1.0 - _giris_x / 90.0, 0.0, 1.0)
			if int(_giris_x) % 12 == 0:
				dunya.salla(3 / 60.0)
				dunya.ses("charge")
			if _giris_x <= 0:
				alpha = 1.0
				_landed()
				_giris_bitti()
			return
	super._giris()


func face_player() -> void:
	if sabit_yon:
		facing_left = true
		return
	super.face_player()


func _play(name: String, speed := 6, loop := true) -> void:
	if serit is IskeletSerit and name in ["Attack", "Prepare"]:
		name += "_" + act             # saldırının kendi pozu: iskelet.json "saldiri_<ad>", "hazirla_<ad>"
	elif name != "WalkAttack" and serit and Serit.doku(serit.klasor, name) == null:
		name = "Idle"
	super._play(name, speed, loop)


## 12.25: patronun özel saldırı nesnesi (bkz. hamle.gd). Düşman sınırı doluysa null.
func hamle(p: Vector2, ozellik: Dictionary) -> Hamle:
	var h = dunya.dogur("patron_hamle", p)
	if h:
		h.sahip = self
		for k in ozellik:
			h.set(k, ozellik[k])
	return h


## Zeminde yalnız haber veren iz.
func izle(x: float, sure: int, genis: float, c: Color, guvenli := false) -> Hamle:
	return hamle(Vector2(x, floor_y), {"gecer": true, "uyari": 9999, "omur": sure, "ciz": _iz_ciz.bind(genis, float(sure), c, guvenli)})


func _iz_ciz(h: Hamle, genis: float, sure: float, c: Color, guvenli: bool) -> void:
	Hamle.iz(h, Vector2.ZERO, genis, clampf(h.yas / sure, 0.0, 1.0), c, guvenli)


## Görünmeyen, kısa süre vuran alan (patlama, darbe).
func darbe(p: Vector2, kutu_: Rect2, sure := 8) -> void:
	hamle(p, {"gecer": true, "omur": sure, "kutu": kutu_})


func ekranda_x(x: float, pay := 14.0) -> float:
	return clampf(x, dunya.cam.x + pay, dunya.cam.x + Dunya.VIEW.x - pay)


## Saldırının ilk adımı: oyuncuya dön, haber ver, hazırlık pozunu al. Sayaç `t`, sonraki adım 1.
func _hazirlan(kare: int, ses := "") -> void:
	face_player()
	t = _warn(kare)
	_play("Prepare", 6)
	if ses != "":
		dunya.ses(ses)
	adim = 1


## Vuruş pozu; aynı saldırının sonraki atışlarında geri tepme.
func _vurus() -> void:
	_play("Attack", 6)
	if serit is IskeletSerit:
		serit.tekme()


## Hücum, sıçrama ve dalıştan önce gövdenin gerilmesi (yalnız pozu olan patronda).
func _gerin() -> void:
	_play("Prepare" if serit is IskeletSerit and serit.poz_var("hazirla_" + act) else "Idle", 4)


func oyuncu_x() -> float:
	var o = en_yakin_oyuncu()
	return o.global_position.x if o else pos.x


## Yarı canda bir kez: patron kendi sesiyle kükrer, bu sürede savunmasızdır.
func _kukre() -> void:
	match adim:
		0:
			_hazirlan(14, sesi)
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.salla(0.3)
				var m := _vurus_govde().get_center()
				HDIsik.parla(m, Color(1.0, 0.75, 0.5), 2.6, 26, 1.8)
				Parcacik.kor(m, 16)
				adim = 2
				t = 34
		2:
			t -= 1
			if t <= 0:
				_end_act()


# Her yeni saldırıda biçim sayacı sıfırlanır.
func _next_act() -> void:
	if sesi != "" and not _kukredi and phase2():
		_kukredi = true
		_devam = ""
		act = "kukre"
		act_no += 1
		adim = 0
		return
	var ikinci: bool = not _devam.is_empty() and not queue.is_empty() and queue[0] == _devam
	_devam = ""
	if warn:
		warn.text = "!"
	_sirayla = ikinci
	super._next_act()
	_sirayla = false
	_tekrar = 0
	if ikinci:
		# Devam hamlesinde hızlandırılmış varyant ve ek mermi yok.
		varyant = 0
	elif Ayar.zorluk != Ayar.KOLAY:
		_devam = zincir.get(act, "")


func _end_act() -> void:
	super._end_act()
	if _devam.is_empty():
		return
	var i := queue.find(_devam)
	if i < 0 or not _var_mi(_devam):
		_devam = ""
		return
	# Toplam salvo sayısı aynı. İkinci hamlenin kendi uyarısı da korunur.
	queue.remove_at(i)
	queue.push_front(_devam)
	t = 30 if Ayar.zorluk == Ayar.ZOR else 42
	if warn:
		warn.text = "!!"
		warn_t = t


func _sira(p2: bool) -> Array:
	var q: Array = (saldiri_2 if p2 and not saldiri_2.is_empty() else saldiri_1).duplicate()
	q = q.filter(_var_mi)
	if q.is_empty():
		q = ["bekle"]
	return q


func _var_mi(a: String) -> bool:
	var p = gerek.get(a, null)
	return p == null or p.canli()


func _a(act_: String, k: String, v):
	return ayar.get(act_, {}).get(k, v)


## 12.30: yatay ya da kavisli atışlarda namlunun tuttuğu açı (derece); öteki saldırılarda namlu oyuncuyu izler.
const NAMLU_ACISI := {"lazer": 0.0, "parcali": 0.0, "perde": 0.0, "alev": 7.0, "bomba": -20.0, "komur": -20.0, "yorunge": -14.0}
var _nisan_act := ""


func _fight() -> void:
	if act != _nisan_act and serit is IskeletSerit:
		_nisan_act = act
		serit.nisan = NAMLU_ACISI.get(act, INF)
	if ucan and act == "rest":
		if warn_t > 0:
			warn_t -= 1
		face_player()
		_play("Idle", 6)
		_sway += 0.025
		var o = en_yakin_oyuncu()
		var hedef := pos.x
		if o:
			var ox: float = o.global_position.x
			hedef = clampf(ox + (90.0 if ox < (x_min + x_max) / 2.0 else -90.0), x_min, x_max)
		pos.x = move_toward(pos.x, hedef + sin(_sway) * suzul.x, hiz * 0.6)
		pos.y = move_toward(pos.y, floor_y + ucus_y + sin(_sway * 2.0) * suzul.y, 1.0)
		t -= 1
		if t <= 0:
			_next_act()
		return
	var yuruyor := false
	if gezinti > 0.0 and act == "rest" and not air and t > 10:
		var hedef := clampf(oyuncu_x() + (112.0 if pos.x > oyuncu_x() else -112.0), x_min, x_max)
		yuruyor = absf(hedef - pos.x) > 8.0
		if yuruyor:
			pos.x = move_toward(pos.x, hedef, gezinti)
	super._fight()
	if act == "rest" and not air:
		if yuruyor:
			_play("Walk", 6)
		elif t > 14 and t < 46 and act_no % 2 == 0 and serit is IskeletSerit and serit.poz_var("hazirla_rest"):
			_play("Prepare", 6)      # molada kendine özgü bir hareket (iskelet.json "hazirla_rest")


# ------------------------------------------------------------ geometri --

func nokta(v: Vector2) -> Vector2:
	# v5.36: iskeletli patronda nokta çizimin yüzeyine bağlıdır (kemiklerle gider)
	if serit is IskeletSerit:
		v = (serit as IskeletSerit).yuzey_nokta(v)
	return _kareden(v)


func _kareden(v: Vector2) -> Vector2:
	var d := (v - serit.capa) * serit.kat
	if facing_left:
		d.x = -d.x
	return pos + d + serit.position


func kutu_dunya(r: Rect2) -> Rect2:
	if serit is IskeletSerit:
		# v5.36: kutu boyunu korur, merkezi çizimle birlikte gider
		var bs := r.size * serit.kat
		return Rect2(nokta(r.get_center()) - bs / 2.0, bs)
	var a := nokta(r.position)
	var b := nokta(r.end)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


func _namlu(pp: PatronParcasi) -> Vector2:
	return _atis(namlu[pp])


## Atışın çıktığı yer: çizilmiş pozun kendi namlusu (uzanmış yumruk, mızrak ucu), yoksa `v` noktası.
func _atis(v: Vector2) -> Vector2:
	return _kareden((serit as IskeletSerit).namlu_nokta(v, anim)) if serit is IskeletSerit else nokta(v)


# ------------------------------------------------------------ saldırılar --

func _bekle() -> void:
	_play("Idle", 8)
	t += 1
	if t > 40:
		_end_act()


# Birlikte oynarken, açık alanda standardın ikinci mermisi diğer oyuncuya gider.
# Yeni mermi yaratılmaz. Kalkan ve mermi sayısı aynı kalır. Oyuncular yakınsa
# ve dar bir alanda kaçıyorsa standart nişan korunur.
func capraz_hedef():
	if not son or evre!=1 or act!="ates" or varyant!=0 or dunya.oyuncular.size()!=2:
		return null
	if adim!=2 or _tekrar-_kalan!=1:
		return null
	var a = dunya.oyuncular[0]
	var b = dunya.oyuncular[1]
	if not a.canli() or not b.canli() or absf(a.global_position.x-b.global_position.x)<76:
		return null
	return b if en_yakin_oyuncu()==a else a


func _ates() -> void:
	var pp: PatronParcasi = gerek.get("ates", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(34)
			_play("Prepare", 6)
			_kalan = int(_a("ates", "sayi", 6)) + (2 if phase2() else 0)
			_tekrar = _kalan
			adim = 1
		1:
			t -= 1
			if t <= 0:
				adim = 2
				t = 0
		2:
			t -= 1
			if varyant == 1 and serit is IskeletSerit:      # süpürme: namlu mermiyle birlikte kayar
				serit.nisan = rad_to_deg(lerpf(-0.55, 0.35, 1.0 - float(_kalan - 1) / maxf(_tekrar - 1, 1)))
			if t <= 0:
				if not pp.canli():
					_end_act()
					return
				_vurus()
				var from := _namlu(pp)
				match varyant:
					1:
						# SÜPÜRME: seri boyunca namlu açısı -0,55 rad'dan 0,35'e kayar,
						# nişansız bir ateş perdesi çeker; aralar daha kısadır.
						var k := 1.0 - float(_kalan - 1) / maxf(_tekrar - 1, 1)
						var a := lerpf(-0.55, 0.35, k)
						var yon := Vector2(-1.0 if facing_left else 1.0, 0).rotated(a if not facing_left else -a)
						dunya.dusman_mermisi(from, yon * 1.7 * Ayar.mermi_ayari() * 60.0, tur)
						dunya.yonlu_ses("enemy_fire",global_position.x)
					2:
						# ÇİFT ATIŞ: nişanlı mermi ve yanında 0,14 rad sapmış bir
						# eşi gider; aralar iki kat uzundur (aşağıda).
						var m := nisanla_ates(from, int(_a("ates", "hiz", 1)))
						if m:
							dunya.dusman_mermisi(from, m.hiz.rotated(0.14) / maxf(Ayar.mermi_carpani(), 0.01), tur)
					_:
						var hedef = capraz_hedef()
						var sinif := int(_a("ates","hiz",1))
						if hedef:
							var yon := Dunya.nisanli_hiz(from,hedef_noktasi(hedef),sinif)
							dunya.dusman_mermisi(from,yon,tur)
							dunya.yonlu_ses("enemy_fire",global_position.x)
						else:
							nisanla_ates(from,sinif,_kalan % 3 == 0)      # 12.28: her üç mermiden biri önünü keser
				_kalan -= 1
				t = int(_a("ates", "ara", 9)) * (2 if varyant == 2 else 1)
				if varyant == 1:
					t = maxi(5, t - 3)
				if _kalan <= 0:
					_end_act()


func _yelpaze() -> void:
	var pp: PatronParcasi = gerek.get("yelpaze", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(36)
			_play("Prepare", 6)
			_kalan = int(_a("yelpaze", "tekrar", 3)) + (1 if varyant == 2 else 0)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				if not pp.canli():
					_end_act()
					return
				_vurus()
				var from := _namlu(pp)
				var o = en_yakin_oyuncu()
				var ana: float = (Takim.ongoru(self, o, 0.5 if phase2() else 0.0) + Vector2(0, -12) - from).angle() if o else (PI if facing_left else 0.0)
				var n := int(_a("yelpaze", "adet", 5))
				var aci := float(_a("yelpaze", "aci", 0.22))
				var v := float(_a("yelpaze", "v", 1.6)) * Ayar.mermi_ayari() * 60.0
				# Biçim 1: tek sıradaki yelpaze yarım aralık kayar (kaydırmalı
				# yelpaze: boşluklar yer değiştirir); biçim 2: mermi %20 hızlı,
				# bir tekrar fazla, aralar kısa.
				var kay := 0.0
				if varyant == 1 and _kalan % 2 == 0:
					kay = aci * 0.5
				elif varyant == 2:
					v *= 1.2
				for i in n:
					var a: float = ana + (i - (n - 1) / 2.0) * aci + kay
					dunya.dusman_mermisi(from, Vector2.from_angle(a) * v, tur)
				dunya.yonlu_ses("enemy_fire",global_position.x)
				_kalan -= 1
				t = 34 if not phase2() else 26
				if varyant == 2:
					t = roundi(t * 0.6)
				if _kalan <= 0:
					_end_act()


func _isaret_goster(xler: Array) -> void:
	for i in _isaretler.size():
		_isaretler[i].visible = i < xler.size()
		if i < xler.size():
			_isaretler[i].position = Vector2(xler[i] - 12, floor_y - 2)


func _isaretleri_sakla() -> void:
	for m in _isaretler:
		m.visible = false


func _fuze() -> void:
	var pp: PatronParcasi = gerek.get("fuze", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(int(_a("fuze", "uyari", 40)))
			_play("Prepare", 6)
			var aralik := float(_a("fuze", "bosluk", 46.0))
			_kalan = int(_a("fuze", "sayi", 3)) + (1 if phase2() and aralik <= 46.0 else 0)
			if aralik > 46.0:
				# İki sabit işaretin arasında her evrede güvenli bir aralık kalır.
				varyant = 0
			_hedefler = []
			var o = en_yakin_oyuncu()
			var px: float = o.global_position.x if o else pos.x
			var xler := []
			# yon: oyuncudan patronun ters yönü. Hedef dizilimi: asıl biçimde
			# oyuncunun çevresine 46 px aralıkla; biçim 1 (roket duvarı) 36 px
			# aralıkla oyuncudan patronun ters yönüne doğru sıralanır, geri
			# çekilme yolunu kapatır; biçim 2 hepsini oyuncunun üstüne yığar ve
			# her roketin hedefi fırlatılırken oyuncuya yeniden çevrilir (aşağıda).
			var yon := -1.0 if pos.x > px else 1.0
			for i in _kalan:
				var dx: float = (i - (_kalan - 1) / 2.0) * aralik
				if varyant == 1:
					dx = (i - 0.5) * 36.0 * yon
				elif varyant == 2:
					dx = 0.0
				var x := clampf(px + dx, dunya.cam.x + 20, dunya.cam.x + Dunya.VIEW.x - 20)
				_hedefler.append(Vector2(x, floor_y))
				xler.append(x)
			_isaret_goster(xler)
			adim = 1
		1:
			t -= 1
			for m in _isaretler:
				m.modulate.a = 0.4 + 0.6 * float(Erisim.bit(dunya.frame, 2))
			if t <= 0:
				adim = 2
				t = 0
		2:
			t -= 1
			if t <= 0:
				if not pp.canli() or _kalan <= 0:
					_isaretleri_sakla()
					_end_act()
					return
				_vurus()
				var r = dunya.dogur("akbaba_fuze", _namlu(pp), 0)
				Oz.giydir(r, tur, dunya.tema, Oz.ROKET)
				if r:
					r.velocity = Vector2(1.6 * (-1.0 if facing_left else 1.0), -2.4) * 60.0
					r.hedef = _hedefler[_hedefler.size() - _kalan]
					if varyant == 2:
						# Güdümlü: her roket çıkarken oyuncunun o anki yerine kilitlenir
						# (aralar uzar, 28 kare).
						var o2 =en_yakin_oyuncu()
						if o2:
							r.hedef = Vector2(o2.global_position.x, floor_y)
							_isaret_goster([o2.global_position.x])
					r.hiz = (3.0 if phase2() else 2.6) * Ayar.mermi_ayari()
				dunya.ses("cannon")
				_kalan -= 1
				t = 16 if varyant != 2 else 28


func _bomba() -> void:
	var pp: PatronParcasi = gerek.get("bomba", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(34)
			_play("Prepare", 6)
			_kalan = int(_a("bomba", "sayi", 3)) + (1 if phase2() else 0) + (2 if varyant == 2 else 0)
			_tekrar = _kalan
			adim = 1
		1:
			t -= 1
			if t <= 0:
				if not pp.canli() or _kalan <= 0:
					_end_act()
					return
				var o = en_yakin_oyuncu()
				_vurus()
				var from := _namlu(pp)
				# k: bombanın oyuncuya göre kayma sırası ((k - 1) * 30 px). Biçim 1
				# tersten, biçim 2 üçlü döngüde ve rastgele sapmayla düşürür
				# (biçim 2'de iki bomba fazla, aralar 13 kare).
				var k: int = int(_a("bomba", "sayi", 3)) - _kalan
				if varyant == 1:
					k = _kalan - 2
				elif varyant == 2:
					k = (_tekrar - _kalan) % 3 + randi_range(-1, 1)
				var to := Vector2((Takim.ongoru(self, o, 0.35, 36.0).x if o else pos.x) + (k - 1) * 30.0, floor_y)
				var b = dunya.dogur("tank_mermisi", from, 0)
				Oz.giydir(b, tur, dunya.tema, Oz.GULLE)
				if b:
					var fl := 40.0 + k * 6
					b.velocity = Vector2((to.x - from.x) / fl, (to.y - from.y) / fl - 0.5 * 0.14 * fl) * 60.0
				dunya.ses("cannon")
				_kalan -= 1
				t = 22 if varyant != 2 else 13


func _isin_yer(kal: float) -> void:
	var b := kal * 3.0      # HD: ışığın halesi
	_isin.size = Vector2(Dunya.VIEW.x, b)
	_isin.position = Vector2(dunya.cam.x, _isin_y - (b / 2.0 if b > 1.0 else 0.0))


func _lazer() -> void:
	var pp: PatronParcasi = gerek.get("lazer", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(30)
			_play("Prepare", 6)
			var alcak: bool = _a("lazer", "alcak", false) if not phase2() else (act_no % 2 == 0)
			# Yeni biçimlerde ışının hizası (göğüs / ayak) rastgele seçilir; yat /
			# zıpla kararı önceden bilinemez.
			if varyant != 0:
				alcak = randf() < 0.5
			_isin_y = floor_y - (8.0 if alcak else 26.0)
			_isin.color = Color(1, 0.2, 0.2, 0.7)
			_isin_yer(1.0)
			_isin.visible = true
			adim = 1
			t = int(_a("lazer", "uyari", 50))
		1:
			t -= 1
			_isin.visible = Erisim.bit(t, 2) == 0 or t < 12
			if t <= 0:
				if not pp.canli():
					_isin.visible = false
					_end_act()
					return
				_vurus()
				adim = 2
				t = int(_a("lazer", "sure", 34))
				dunya.ses("charge")
				dunya.salla(6 / 60.0)
		2:
			t -= 1
			var kal := 6.0 + sin(t * 0.9) * 1.5
			_isin.color = Color(1, 0.85, 0.85) if Erisim.bit(t, 1) else Color(1, 0.35, 0.3)
			_isin_yer(kal)
			_isin_alan.monitorable = true
			_isin_alan.global_position = Vector2.ZERO
			Kutular.boyutla(_isin_alan, Rect2(dunya.cam.x, _isin_y - kal / 2.0, Dunya.VIEW.x, kal))
			for i in 3:
				HDIsik.parla(Vector2(dunya.cam.x + 70.0 + i * 140.0, _isin_y), Color(1.0, 0.3, 0.25), 1.4, 2, 1.1)
			if t <= 0:
				_isin.visible = false
				_isin_alan.monitorable = false
				_end_act()


func _hucum() -> void:
	match adim:
		0:
			face_player()
			t = _warn(int(_a("hucum", "uyari", 36)))
			_gerin()
			adim = 1
		1:
			t -= 1
			if t <= 0:
				adim = 2
				target_x = x_min if facing_left else x_max
				dunya.ses("punch")
				_tekrar = 0
		2:
			_play("Walk", 3)
			# Biçim 1 (ALDATMALI HÜCUM): önce arenanın ortasına koşar, 14 kare
			# durup (adim 4) asıl yöne atılır. Biçim 2: bir uca varınca dönüp
			# geri koşar (adim 3). _tekrar ilk / ikinci yarıyı ayırır.
			var hedef := target_x
			if varyant == 1 and _tekrar == 0:
				hedef = (x_min + x_max) / 2.0
			pos.x = move_toward(pos.x, hedef, hiz * (2.6 if phase2() else 2.2))
			if absf(pos.x - hedef) < 1.0:
				if varyant == 1 and _tekrar == 0:
					_tekrar = 1
					adim = 4
					t = 14
					_play("Idle", 4)
					return
				adim = 3
				t = 20
				dunya.salla(8 / 60.0)
		3:
			t -= 1
			if t <= 0:
				if varyant == 2 and _tekrar == 0:
					_tekrar = 1
					facing_left = not facing_left
					target_x = x_min if facing_left else x_max
					dunya.ses("punch")
					adim = 2
					return
				_end_act()
		4:
			# Aldatma molası bitti: yeniden atıl (biçim 1).
			t -= 1
			if t <= 0:
				dunya.ses("punch")
				adim = 2


func _sicra() -> void:
	match adim:
		0:
			face_player()
			var o = en_yakin_oyuncu()
			target_x = clampf(Takim.ongoru(self, o, 0.5).x if o else pos.x, x_min, x_max)
			t = _warn(int(_a("sicra", "uyari", 30)))
			_gerin()
			_isaret_goster([target_x])
			# Biçim 1 (ÇİFT SIÇRAYIŞ): _tekrar = 2 ikinci bir sıçrayış hakkı demektir;
			# biçim 2 daha uzun (62 kare) havada kalır, şok dalgaları %25 hızlıdır.
			if varyant == 1:
				_tekrar = 2
			adim = 1
		1:
			t -= 1
			if t <= 0:
				air = true
				var fl := 44.0 if varyant != 2 else 62.0
				air_vel = Vector2((target_x - pos.x) / fl, -G * fl / 2.0)
				adim = 2
		2:
			_air_step()
			_play("Jump" if air_vel.y < 0 else "Fall", 6)
			if not air:
				_isaretleri_sakla()
				_landed()
				for dir in [-1, 1]:
					var w = dunya.dogur("shockwave", Vector2(pos.x + dir * 30, floor_y), 0 if dir < 0 else 1)
					if w:
						w.hiz = (2.6 if phase2() else 2.1) * (1.25 if varyant == 2 else 1.0)
				adim = 3
				t = 26
		3:
			t -= 1
			if t <= 0:
				if _tekrar > 1:
					# İkinci sıçrayış: oyuncunun yeni yerine hedef alıp yeniden hazırlan.
					_tekrar = 1
					var o = en_yakin_oyuncu()
					target_x = clampf(o.global_position.x if o else pos.x, x_min, x_max)
					_isaret_goster([target_x])
					t = 16
					adim = 1
					return
				_tekrar = 0
				_end_act()


func _cagir() -> void:
	match adim:
		0:
			t = _warn(40)
			_play("Prepare", 6)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				_vurus()
				var n := 0
				for e in get_tree().get_nodes_in_group("dusman"):
					if e.tur == yardimci and not e.olu:
						n += 1
				if n < 1:
					var sag := act_no % 2 == 0
					dunya.dogur(yardimci, dunya.cam + Vector2(Dunya.VIEW.x + 24 if sag else -24, 50 + 20 * n),
						1 if sag else 0)
				adim = 2
				t = 30
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _yagmur() -> void:
	match adim:
		0:
			t = _warn(52 if dunya.bolum_no==19 else 36)
			_play("Prepare", 6)
			var o = en_yakin_oyuncu()
			var px: float = o.global_position.x if o else pos.x
			_hedefler = []
			if varyant == 1:
				# YAĞMUR DUVARI: ekranı 48 px aralıkla baştan sona işaretler, yalnız
				# oyuncunun bir yanındaki (40 px) boşluğu açık bırakır.
				var bosluk :=px + (40.0 if randf() < 0.5 else -40.0)
				var x: float = dunya.cam.x + 24.0
				while x < dunya.cam.x + Dunya.VIEW.x - 16 and _hedefler.size() < _isaretler.size():
					if absf(x - bosluk) > 30.0:
						_hedefler.append(x)
					x += 48.0
			else:
				for i in 3 + (1 if phase2() else 0):
					_hedefler.append(clampf(px + (i - 1) * 52.0 + randf_range(-10, 10), dunya.cam.x + 16, dunya.cam.x + Dunya.VIEW.x - 16))
			# Kaf Kapısında alçak yerçekimi yüzünden oyuncu ilk sahanlığa
			# yavaş iner. Bu sahanlığı taretlerle aynı anda hedefleme.
			if tur=="boss_asansor_kapisi":
				_hedefler = _hedefler.filter(func(x):return x>dunya.cam.x+182.0)
				if _hedefler.is_empty():
					_hedefler.append(dunya.cam.x+200.0)
			_isaret_goster(_hedefler)
			_tekrar = 1 if varyant == 2 and tur!="boss_asansor_kapisi" else 0
			adim = 1
			t = 50
		1:
			t -= 1
			for m in _isaretler:
				m.modulate.a = 0.4 + 0.6 * float(Erisim.bit(dunya.frame, 2))
			if t <= 0:
				_vurus()
				for x in _hedefler:
					var r = dunya.dogur(yagmur_tur, Vector2(x, dunya.cam.y - 10), yagmur_attrs)
					if yagmur_attrs == 3:      # sıvı damla: patronun kendi mermisi
						Oz.giydir(r, tur, dunya.tema)
					if r:
						r.velocity = Vector2(0, 120.0)
				_isaretleri_sakla()
				dunya.salla(6 / 60.0)
				adim = 2
				t = 40
				if _tekrar > 0:
					# Biçim 2, İKİ DALGA: ilk yağmur bitince oyuncunun yeni yerine
					# ikinci, daha dar (40 px) bir dalga işaretlenir.
					_tekrar = 0
					var o = en_yakin_oyuncu()
					var px: float = o.global_position.x if o else pos.x
					_hedefler = []
					for i in 3:
						_hedefler.append(clampf(px + (i - 1) * 40.0, dunya.cam.x + 16, dunya.cam.x + Dunya.VIEW.x - 16))
					_isaret_goster(_hedefler)
					adim = 1
					t = 34
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _dalis() -> void:
	match adim:
		0:
			face_player()
			t = _warn(int(_a("dalis", "uyari", 34)))
			_gerin()
			adim = 1
			_tekrar = 1 if varyant == 2 else 0
			target_x = x_min if facing_left else x_max
		1:
			t -= 1
			pos.y = move_toward(pos.y, floor_y + ucus_y - 20, 1.0)
			if t <= 0:
				adim = 2
				_vurus()
				dunya.ses("dive")
		2:
			pos.x = move_toward(pos.x, target_x, hiz * 2.4)
			# Biçim 1 daha yüksekten (44 px) süpürür; biçim 2 karşı uca varınca
			# dönüp geri dalar (GİDİP DÖNEN DALIŞ).
			var yuk := float(_a("dalis", "yukseklik", 24))
			if varyant == 1:
				yuk = 44.0
			yuk = maxf(yuk, float(_a("dalis", "alt_sinir", 0.0)))
			pos.y = move_toward(pos.y, floor_y - yuk, 3.0)
			if absf(pos.x - target_x) < 2.0:
				if _tekrar > 0:
					_tekrar = 0
					facing_left = not facing_left
					target_x = x_min if facing_left else x_max
					dunya.ses("dive")
					return
				adim = 3
		3:
			pos.y = move_toward(pos.y, floor_y + ucus_y, 1.8)
			if absf(pos.y - (floor_y + ucus_y)) < 2.0:
				_end_act()


# ------------------------------------------------------------- isabetler --

func hedef_dunya() -> Rect2:
	var r := _vurus_govde()
	for pp in parcalar:
		if pp.canli():
			r = r.merge(kutu_dunya(kutu[pp]))
	return r


func vur(miktar: int, kaynak = null) -> bool:
	if evre >= 2:
		return false
	var p: Vector2 = kaynak.global_position if kaynak else pos
	var h: PatronParcasi = null
	var zirh := false
	for pp in parcalar:
		if pp.canli() and kutu_dunya(kutu[pp]).has_point(p):
			if not _acik(pp):
				zirh = true
				continue
			h = pp
			break
	if h == null and not zirh and not _vurus_govde().has_point(p):
		return false
	if h == null and not zirh and kaynak and "hiz" in kaynak and kaynak.hiz is Vector2:
		# mermi zırhta: yolu hemen arkadaki bir silaha çıkıyor mu?
		var v: Vector2 = kaynak.hiz.normalized() * 4.0
		for k in range(1, ceili(isabet_derinligi / 4.0) + 1):
			var q: Vector2 = p + v * k
			for pp in parcalar:
				if pp.canli() and _acik(pp) and kutu_dunya(kutu[pp]).grow(3).has_point(q):
					h = pp
					break
			if h != null:
				break
	if h == null or evre != 1:
		Isabet.sekme(dunya)
		return true
	dunya.ses("part_hit")
	if h.vur(miktar):
		_parca_patladi(h)
	_hp_topla()
	return true


func _acik(pp: PatronParcasi) -> bool:
	for k in kilit.get(pp, []):
		if k.canli():
			return false
	return true


func _hp_topla() -> void:
	var toplam := 0
	for pp in parcalar:
		toplam += pp.hp
	can.kalan = toplam


func _parca_patladi(pp: PatronParcasi) -> void:
	if _sahne and kutu.has(pp):
		_sahne.kir(kutu_dunya(kutu[pp]).get_center())
		if tur=="boss_asansor_kapisi" and _muhur and pp==gerek.get("ates"):
			_muhur.plaka_dus(kutu_dunya(kutu[pp]).get_center())
		_ipucu = 65
	dunya.donma(4, "parca_yikim")    # v5.35: 4 karelik donma
	dunya.puan_ekle(2500)
	dunya.salla(10 / 60.0)
	dunya.ses("big_explosion")
	var giden := parcalar.filter(func(q): return not q.canli()).size()
	if hasar_klasor != "" and giden >= hasar_esik and serit.klasor != hasar_klasor:
		serit.klasor = hasar_klasor
		serit.anim = ""
		dunya.salla(20 / 60.0)
		dunya.hud.not_goster("ÇEKİRDEK AÇIKTA!")
	_hp_topla()
	if hp <= 0:
		_start_death()
		return
	dunya.hud.not_goster("%s PATLADI!" % pp.ad)
	if gerek.get(act, null) == pp:
		_isin.visible = false
		_isin_alan.set_deferred("monitorable", false)
		_isaretleri_sakla()
		_end_act()


## Test botu için: vurulmaya değer silah (en alçaktaki açık silah).
func kutu_cizimi() -> Array:
	var l := super.kutu_cizimi()
	for pp in parcalar:
		if pp.canli():
			l.append([kutu_dunya(kutu[pp]), Color(1.0, 0.2, 0.2)])
	return l


func nokta_cizimi() -> Array:
	var l: Array = []
	for pp in parcalar:
		if pp.canli():
			l.append(_namlu(pp))
	return l


func hedef_nokta() -> Vector2:
	var best := Vector2.ZERO
	var var_ := false
	for pp in parcalar:
		if pp.canli() and _acik(pp):
			var c := kutu_dunya(kutu[pp]).get_center()
			if not var_ or c.y > best.y:
				best = c
				var_ = true
	return best if var_ else _vurus_govde().get_center()


func tehlikeli() -> bool:
	if (ucan and act == "dalis" and adim == 2) or (act == "hucum" and adim == 2):
		return true
	return super.tehlikeli()


func _start_death() -> void:
	_isin.visible = false
	_isin_alan.set_deferred("monitorable", false)
	_isaretleri_sakla()
	var y := pos.y
	super._start_death()
	for e in get_tree().get_nodes_in_group("dusman"):
		if e != self and e.tur in ["akbaba_fuze", "tank_mermisi", "drone", "patron_hamle"]:
			e.queue_free()
	if son:
		explosions_left = 24
		delay = 10
	if ucan:      # uçan patron vurulduğu yükseklikten süzülür, gövdesinin altı yere değince durur
		pos.y = minf(y, _inis_y())


func _inis_y() -> float:      # eğilen gövdenin alçalan ucu da zemine gömülmez
	return floor_y - govde.end.y - govde.size.x * 0.35 * absf(sin(rotation))


func _bitis() -> void:
	# son patron gitti: bir an sessizlik, sonra bölüm kazanıldı
	delay -= 1
	if delay <= 0 and evre == 3:
		evre = 4
		dunya.bolum_bitti()


func _die() -> void:
	if ucan and pos.y < _inis_y():
		pos.y = move_toward(pos.y, _inis_y(), 1.2)
		rotation = move_toward(rotation, 0.3 * (-1.0 if facing_left else 1.0), 0.01)
	if not son:
		super._die()
		return
	delay -= 1
	if delay > 0:
		return
	if explosions_left > 0:
		delay = _zincir_ara(explosions_left)    # v5.35: sıklaşan zincir
		var r := _vurus_govde()
		dunya.patlama(Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			randi() % 3 == 0)
		if explosions_left % 4 == 0:
			dunya.ses("big_explosion")
		explosions_left -= 1
		dunya.salla(4 / 60.0)
		if explosions_left == 0:
			_son_patlama()    # v5.35: son büyük patlama
			fade = 30
		return
	fade -= 1
	delay = 1
	alpha = maxf(0.0, fade / 30.0)
	if fade <= 0:
		visible = false
		evre = 3
		delay = 100


func _ciz_patron() -> void:
	super._ciz_patron()
	for pp in parcalar:
		pp.position = (nokta(kopuk[pp]) if kopuk.has(pp) and not pp.canli() else kutu_dunya(kutu[pp]).get_center()) - pos
		pp.tick(dunya, pos)
		pp.parlat_serit(serit, kutu[pp])
		if HDIsik.hd():
			var l: PointLight2D = pp.get_meta("isik") if pp.has_meta("isik") else null
			if l == null and pp.canli():
				l = HDIsik.isik_ekle(pp, Color(1.0, 0.4, 0.3), 0.7, 0.0)
				pp.set_meta("isik", l)
			if l:
				l.energy = (0.35 + 0.25 * sin(dunya.frame * 0.12)) * (1.0 if _acik(pp) else 0.35) if pp.canli() else 0.0
