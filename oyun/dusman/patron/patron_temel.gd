## v5 motoru: patron ve ara patronların temeli (eski AraPatron). Ekranı
## kilitler, can çubuğu vardır ve TEK TEK saldırır: her saldırıyı yanıp
## sönen bir "!" (ve bir poz) haber verir, ardından bir mola gelir.
##
## Alt sınıf `_kur()` içinde resmi ve sayıları kurar, `_sira()` ile
## saldırılarını sıralar, her saldırıyı "_<ad>()" yöntemi olarak yazar ve
## `_end_act()` ile bitirir. Kutular sağa bakan patron içindir (sola bakınca
## aynalanır). Patron mantığı kare tabanlıdır (60 Hz; hızlar px/kare).
class_name PatronTemel
extends Dusman

const KAT := 2.0
const G := 0.22                 # zıplamalarda yerçekimi (px/kare²)

var boss_adi := ""
var serit: Serit
var max_hp := 1
var hp_taban := 30
var govde := Rect2(-24, -70, 48, 70)
## v5.36: mermi isabetinin gövde kutusu (ayağa göre, sağa bakan). Boşsa `govde` kullanılır.
## `govde` temas tehlikesi ve arena payı için aynı kalır (denge); bu kutu görünür gövdeyle örtüşür.
var gorunur_kutu := Rect2()
## v5.42: kare animasyonlu (iskeletsiz) patronda kare başına vuruş kutuları: kutular.json
## ("kutu": {şerit adı: [{g: görünür gövde, s: saldırı kolu, e: el}, ...]}), ayağa göre, sağa bakan, px.
## Boşsa patron iskeletli ya da eski şeritlidir ve kutular eskisi gibi sabittir.
var kare_kutu := {}
var anim := "Idle"
var anim_i := 0
var anim_t := 0
var anim_speed := 6
var anim_loop := true
var warn: Yazi
var warn_t := 0
var act := ""
var last_act := ""
var act_no := 0
var adim := 0
var t := 0
var delay := 0
var queue: Array = []
# v5.19: saldırının hangi biçimi oynanıyor (0 asıl, 1 ve 2 yeni biçimler);
# _next_act her saldırıda seçer, VeriPatronu / alt sınıflar saldırıda okur.
var varyant := 0
# v5.19: canın %30'u kalınca öfke evresi bir kez duyurulur (sarsıntı + ses)
var _ofke_duyuruldu := false
# v5.33: öfke evresine girince patron müziği yoğun sürüme geçer (bir kez)
var _ofke_muzik := false
var facing_left := true
var floor_y := 0.0
var x_min := 0.0
var x_max := 0.0
var air := false
var air_vel := Vector2.ZERO
var explosions_left := 0
var fade := 0
var alpha := 1.0
var lock_screen_x := Dunya.VIEW.x - 110.0
var geri_sicra := 70.0
var temas := {}
var evre := 0                   # 0 giriş, 1 dövüş, 2 ölüm, 3-4 bitti (son patron)
var vel := Vector2.ZERO         # px/kare (kare tabanlı patron mantığı)
var frame := 0                  # alt sınıfların kendi kare sayaçları için
var parcalar: Array = []        # vurulup parçalanan silahlar (PatronParcasi)
# eski düşman tabanlı patronlardan kalan bayraklar (Faz 7'de sadeleşecek)
var no_player_hit := true
var box := Rect2()
var firing_delay := 0

## Eski kodla aynı: patronun kökü (ayakları) dünyada.
var pos: Vector2:
	get:
		return global_position
	set(v):
		global_position = v

var hp: int:
	get:
		return can.kalan
	set(v):
		can.kalan = maxi(0, v)
		if can.kalan > can.en_cok:
			can.en_cok = can.kalan
var eski_tip := false            # eski düşman tabanlı patron (kendi isabet testleri var)


## Zorluğun patron canı; iki kişi iki kat ateş ettiği için patron da dayanıklıdır (12.65).
func can_kati() -> float:
	return float(Ayar.d("patron_can")) * (1.6 if dunya.oyuncular.size() > 1 else 1.0)


## 12.79: patronun canı en erken kaç saniyede biter [ara patron, bölüm sonu patronu]: güçlü silah patronu
## birkaç saniyede bitirmesin. Süre canı değil hızı sınırlar; birikmiş pay (birikim) ilk atışları tam sayar.
const EN_AZ_SURE := {Ayar.KOLAY: [6.0, 10.0], Ayar.NORMAL: [8.0, 13.0], Ayar.ZOR: [9.0, 15.0]}
const SIZAN := 0.35             # zırha gelen merminin silahlara geçen payı
var birikim := 0.15             # az görünen patronda (yer altına giren) yüksek
var _pay := -1.0
var _pay_kare := 0
var _kesir := 0.0
var _sizan := 0.0


## Bu isabetin götüreceği can (tam sayı; artan kesir sonraki isabete kalır).
func hasar_payi(n: int) -> int:
	var tam := 0.0
	for pp in parcalar:
		tam += pp.max_hp
	if tam <= 0.0:
		tam = max_hp
	var ara := "/ara_" in (get_script() as Script).resource_path
	var guc := 1.25 if Magaza.var_mi("avci") else 1.0
	var hiz: float = guc * tam / (EN_AZ_SURE[Ayar.zorluk][0 if ara else 1] * 60.0)
	_pay = tam * birikim if _pay < 0.0 else minf(tam * birikim, _pay + hiz * (dunya.frame - _pay_kare))
	_pay_kare = dunya.frame
	var d := minf(n * guc, _pay)
	_pay -= d
	_kesir += d
	var sonuc := int(_kesir)
	_kesir -= sonuc
	return sonuc


## Zırha ya da kırılmış parçaya gelen mermi seker ama boşa gitmez: bir payı en yakın silaha geçer.
## Kapalı (kilitli) silahı bitiremez, onu ancak doğrudan isabet kırar.
func zirh_vur(miktar: int, kaynak) -> void:
	Isabet.sekme(dunya)
	if not vurulabilir():
		return
	_sizan += miktar * SIZAN
	if _sizan < 1.0:
		return
	var n := int(_sizan)
	_sizan -= n
	var yer: Vector2 = (kaynak.global_position if kaynak else pos) - pos
	var h: PatronParcasi = null
	for pp in parcalar:
		if not pp.canli() or (h != null and _acik(h) and not _acik(pp)):
			continue
		if h == null or (_acik(pp) and not _acik(h)) or pp.position.distance_squared_to(yer) < h.position.distance_squared_to(yer):
			h = pp
	if h == null:
		return
	if not _acik(h):
		n = mini(n, h.hp - 1)
	if n > 0 and h.vur(n):
		call("_parca_patladi", h)
	if evre != 2:
		hp = parcalar.reduce(func(a, pp): return a + pp.hp, 0)


func _acik(_pp: PatronParcasi) -> bool:
	return true


func kur() -> void:
	patron = true
	puan = 5000
	_kur()
	max_hp = maxi(8, roundi(hp_taban * can_kati()))
	can.kur(max_hp)
	kutular(0, Rect2(-1, -1, 2, 2), Rect2(-1, -1, 2, 2))
	govde_kutu.monitorable = false
	ekrandan_cikinca_git = false
	yere_otur(-3.0)
	floor_y = global_position.y
	dunya.patron_geldi(self)
	if "--kutu-goster" in OS.get_cmdline_user_args():
		add_child(PatronKutuCizici.new(self))
	_arena(dunya.arena_kilitle(global_position.x - lock_screen_x))
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.visible = false
	add_child(warn)
	evre = 0
	_giris_basla()


func _kur() -> void:
	pass


## v5.42: <klasör>/kutular.json'dan kare tabanlı Serit kurar (kare boyu ve çapa dosyadan).
## Dosya yoksa null döner (çağıran eski yola düşer).
func kare_serit_kur(klasor: String) -> Serit:
	var yol := klasor + "/kutular.json"
	if not FileAccess.file_exists(yol):
		return null
	var j = JSON.parse_string(FileAccess.get_file_as_string(yol))
	if not (j is Dictionary):
		return null
	kare_kutu = j.get("kutu", {})
	var c: Array = j.get("capa", [0, 0])
	return Serit.new(klasor, int(j.get("kare", 96)), 1.0, Vector2(c[0], c[1]))


## Şimdi gösterilen karenin sırası (Serit ile aynı kural).
func kare_sirasi() -> int:
	var l = kare_kutu.get(anim)
	if l == null or l.is_empty():
		return 0
	return posmod(anim_i, l.size()) if anim_loop else mini(anim_i, l.size() - 1)


## Şimdiki karenin kutu alanı ("g", "s", "e"); yoksa null.
func kare_veri(alan: String):
	var l = kare_kutu.get(anim)
	if l == null or l.is_empty():
		return null
	return l[kare_sirasi()].get(alan)


## Şimdiki karenin saldırı kutusu (sağa bakan, ayağa göre), `sinir` (değişmeyen tasarım
## kutusunun payla büyütülmüşü) ile kesilir: hasar erişimi eskisinden büyümez. Kol uzanmamışsa boş.
func kare_saldiri(sinir: Rect2, pay := 0.0, uzat := 0.0) -> Rect2:
	var v = kare_veri("s")
	if v == null or float(v[2]) < 14.0:
		return Rect2()
	var r := Rect2(v[0], v[1], float(v[2]) + uzat, v[3])
	return r.intersection(sinir.grow(pay))


## Alanı boş kutu hiçbir oyuncuya değmez.
func kare_vurdu_mu(r: Rect2) -> bool:
	return r.has_area() and vurdu_mu(r)


## Şimdiki karenin el noktası (sağa bakan, ayağa göre); yoksa `yedek`.
func kare_el(yedek: Vector2) -> Vector2:
	var v = kare_veri("e")
	return yedek if v == null else Vector2(v[0], v[1])


func _sira(_phase2: bool) -> Array:
	return []


func _giris_basla() -> void:
	pos.y = dunya.cam.y - 20
	air = true
	air_vel = Vector2.ZERO


func _arena(lock: float) -> void:
	x_min = lock + 40
	x_max = lock + Dunya.VIEW.x - 40
	var x := pos.x
	while x > x_min and _floor_same(x - 8):
		x -= 8
	x_min = maxf(x_min, x + absf(govde.position.x) + 8)
	x = pos.x
	while x < x_max and _floor_same(x + 8):
		x += 8
	x_max = minf(x_max, x - absf(govde.position.x) - 8)


func _floor_same(x: float) -> bool:
	return dunya.col_at(x, floor_y + 4) != 0 and dunya.col_at(x, floor_y - 12) == 0 \
			and dunya.col_at(x, floor_y - 40) == 0


func phase2() -> bool:
	return hp * 2 <= max_hp


func davran(_delta: float) -> void:
	match evre:
		0: _giris()
		1: _fight()
		2: _die()
		_: _bitis()
	anim_t += 1
	if anim_t >= anim_speed:
		anim_t = 0
		anim_i += 1


var _sahne: ArenaKatmani
var _muhur
var _kilit: Node2D

# Girişte açılan çelik çeneler, faz rengi ve kırılan zırh plakasının balistiği.
class ArenaKatmani extends Node2D:
	var patron
	var t := 0
	var evre := -1
	var plakalar := []
	var renk := Color("6fffee")
	var pil := Vector2.INF
	var pil_t := 0
	var kademe := 0
	var bolge := Vector2.INF
	var pencere := 0
	var tut := [0,0]

	static func asama(canli:int, toplam:int) -> int:
		if canli<=0 or toplam<=0:
			return 0
		return 3 if canli*10<=toplam*3 else (2 if canli*2<=toplam else 1)

	func _istasyon(d) -> void:
		var yeni := asama(patron.hp,patron.max_hp)
		if evre!=1 or yeni==0:
			pencere = 0
			return
		if yeni>kademe:
			kademe = yeni
			pencere = 270 if yeni<3 else 210
			tut = [0,0]
			bolge = Vector2.INF
			var sira := [92,185,132] if d.bolum_no%2==0 else [155,68,199]
			# Kaf Kapısı taretlerinin ortak ateş hattının dışında kal.
			if d.bolum_no==19:
				sira = [52,102,64]
			for ek in [0,-32,32,-56,56]:
				var x: float = d.cam.x+clampi(sira[kademe-1]+ek,42,256)
				var y: float = d.fizik.zemin_y(x,d.cam.y+70)
				if is_finite(y) and y>d.cam.y+78 and y<d.cam.y+231 and d.fizik.kod_px(Vector2(x,y-24))==0:
					bolge = Vector2(x,y)
					break
			if bolge.is_finite():
				d.yazi(["","SOĞUT","KALKAN","GÜÇ"][kademe],bolge-Vector2(0,39),renk)
			else:
				pencere = 0
		if pencere<=0:
			return
		pencere -= 1
		for o in d.oyuncular:
			var i:int = o.no-1
			if not o.canli() or absf(o.global_position.x-bolge.x)>23 or absf(o.global_position.y-bolge.y)>22:
				tut[i] = 0
				continue
			tut[i] += 1
			if tut[i]>=20:
				for dost in d.oyuncular:
					if not dost.canli():
						continue
					match kademe:
						1:
							dost.tabanca.isi = 0
							dost.tabanca.kilit = 0
							dost.atil_bekleme = 0
						2: dost.kalkan = maxf(1.15,dost.kalkan)
						3: dost.tabanca.asiri_guc(1.25)
				pencere = 0
				d.ses("weapon")
				break

	func kir(p: Vector2) -> void:
		for i in 6:
			plakalar.append([p,Vector2(-2.2+0.55*i,-1.5-0.65*(i%3)),i])
		pil = p
		pil_t = 210

	func adim() -> void:
		var d = patron.dunya
		if evre!=patron.evre:
			evre = patron.evre
			t = 0
		t += 1
		_istasyon(d)
		for i in range(plakalar.size()-1,-1,-1):
			var a: Array = plakalar[i]
			a[0] += a[1]
			a[1].y += 0.105
			if a[0].y>d.cam.y+245:
				plakalar.remove_at(i)
		if pil_t>0 and evre==1:
			pil_t -= 1
			# Zırhı kırınca pil karşı kanada kayar. Yaklaşmak riskli, almak isteğe bağlı.
			var hedef := Vector2(d.cam.x+72+(d.bolum_no%3)*35,d.cam.y+145)
			var y: float = d.fizik.zemin_y(hedef.x,d.cam.y+94)
			if y<d.cam.y+235:
				hedef.y = y-15
			pil = pil.move_toward(hedef,3.0)
			for o in d.oyuncular:
				if o.canli() and (o.global_position-Vector2(0,15)).distance_to(pil)<17:
					o.koruma = maxf(o.koruma,0.95)
					d.yazi("+250",pil,renk)
					d.puan_ekle(250)
					d.ses("weapon")
					pil_t = 0
					break
		position = d.cam.round()
		if t%2==0 or evre==2:
			queue_redraw()

	func _draw() -> void:
		var c := Color("ff9061") if patron._ofke_muzik else renk
		if evre==0 and not Erisim.sakin():
			var w := maxi(0,38-t)
			for x in [0,426-w]:
				draw_rect(Rect2(x,0,w,240),Color("081225b0"))
				for j in 8:
					draw_rect(Rect2(x,j*31,w,1),c)
		if evre==1:
			if pencere>0:
				var alt := (bolge-position).round()
				var ton:Color = [renk,Color("74eaf8"),Color("87feab"),Color("ffc151")][kademe]
				# İstasyon sol kenarda kalır, ortada duran oyuncuyu kapatmaz.
				var acik := maxi(tut[0],tut[1]) > 0
				var boy := Vector2(16,12) if acik else Vector2(16,9)
				var kesit := Rect2(262,37,228,184) if acik else Rect2(11,94,228,127)
				SilahKapsul.parca(self,Rect2(alt-Vector2(22,3+boy.y),boy),kesit,ton.lightened(0.6))
				if kademe == 2:
					SilahIkon.hd_ciz(self,"kalkan",Rect2(alt-Vector2(19,25),Vector2(10,10)))
				if maxi(tut[0],tut[1]) > 0:
					draw_rect(Rect2(alt-Vector2(23,3),Vector2(46,3)),Color("142239"))
				draw_rect(Rect2(alt-Vector2(23,3),Vector2(46*maxi(tut[0],tut[1])/20.0,3)),ton)
				for dx in [-23,22]:
					draw_rect(Rect2(alt+Vector2(dx,-15),Vector2(2,15)),ton)
				draw_rect(Rect2(alt-Vector2(23,26),Vector2(46.0*pencere/(210 if kademe==3 else 270),1)),ton)
			for k in 5:
				for x in [2,421]:
					draw_rect(Rect2(x,98+k*10,3,6),c if k<=int(4*patron.hp/maxi(1,patron.max_hp)) else Color("303749"))
			if pil_t>0:
				var u := (pil-position).round()
				SilahKapsul.parca(self,Rect2(u-Vector2(12,8),Vector2(24,16)),Rect2(3,296,246,154))
				draw_rect(Rect2(u-Vector2(4,1),Vector2(8,2)),renk)
				draw_rect(Rect2(u-Vector2(1,4),Vector2(2,8)),renk)
		if evre==2 and t<38 and not Erisim.sakin():
			var merkez: Vector2 = patron.pos+patron.govde.get_center()-position
			draw_arc(merkez,t*3.5,0,TAU,36,Color(c,0.48*(1-t/38.0)),2)
		if not Erisim.sakin():
			for a in plakalar:
				var m: Vector2 = a[0]-position
				draw_set_transform(m,(t+a[2])*0.11)
				draw_rect(Rect2(-4,-2,8,5),Color("2c3450"))
				draw_rect(Rect2(-4,-2,8,1),c)
				draw_rect(Rect2(-3,0,2,1),Color("9babb7"))
			draw_set_transform(Vector2.ZERO)

var _evre_once := -1
var _ipucu := 0

class HedefHalkasi extends Node2D:
	func _draw() -> void:
		for x in [-1,1]:
			for y in [-1,1]:
				var u := Vector2(10*x,9*y)
				for d in [Vector2(-4*x,0),Vector2(0,-4*y)]:
					draw_line(u,u+d,Color("151833"),3)
					draw_line(u,u+d,Color("ffe58b"),1)


func _savasi_goster() -> void:
	if _sahne==null:
		_sahne = ArenaKatmani.new()
		_sahne.patron = self
		_sahne.top_level = true
		_sahne.z_index = 4
		_sahne.renk = Color.from_hsv(fposmod(dunya.bolum_no*0.173,1.0),0.48,1.0)
		add_child(_sahne)
		if tur.begins_with("boss_"):
			_muhur = preload("res://oyun/dusman/patron/muhur.gd").new()
			_muhur.kur(self)
			_sahne.add_child(_muhur)
			_sahne.renk = _muhur.ton
	_sahne.adim()
	if _muhur:
		_muhur.adim()
	if evre != _evre_once:
		_evre_once = evre
		if evre == 1:
			_ipucu = 80
			dunya.ses("vent")
		elif evre == 2:
			Parcacik.kor(pos + govde.get_center(), 14)
	if _kilit:
		_kilit.visible = false
	if evre != 1:
		return
	if _ofke_muzik and dunya.frame % 47 == 0 and not Erisim.sakin():
		Parcacik.duman(pos + govde.get_center(), 1)
	if _ipucu > 0:
		_ipucu -= 1
		if has_method("hedef_nokta"):
			var yer: Vector2 = call("hedef_nokta")
			if yer.is_finite() and dunya.ekranda(yer,0.0):
				if not _kilit:
					_kilit = HedefHalkasi.new()
					add_child(_kilit)
					_kilit.z_index = 3
				_kilit.visible = true
				_kilit.global_position = yer.round()
				_kilit.modulate.a = minf(1.0,_ipucu/15.0)


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	# v5.33: öfke evresine girince patron müziği yoğun sürüme geçer (davranışı kendi
	# yazan eski patronlar - tank, mech, akbaba, drake - için de burada)
	if evre == 1 and not _ofke_muzik and ofke_evresi():
		_ofke_muzik = true
		Ses.ofke_gecisi()
		_ipucu = 55
	davran(delta)
	if is_queued_for_deletion():
		return
	_kutulari_guncelle()
	_telegraf_adim()
	_savasi_goster()
	_ciz_patron()
	_ciz()
	if evre == 1 or eski_tip:
		for o in dunya.oyuncular:
			if o.canli() and _dokunur(o):
				o.vur(_sebep())


## Gövdeye değmek bu oyuncuyu vurur mu? (Varsayılan: govde_kutu alanı yapar.)
func _dokunur(_o) -> bool:
	return false


func _sebep() -> String:
	return tur + ":" + act


## Eski düşman tabanlı patronlar için: kutular ve patron bayrakları.
func _eski_kur() -> void:
	patron = true
	eski_tip = true
	kutular(0, Rect2(-1, -1, 2, 2), Rect2(-1, -1, 2, 2))
	govde_kutu.monitorable = false
	ekrandan_cikinca_git = false


## Ölüm bittikten sonra (son patronlar için VeriPatronu kullanır).
func _bitis() -> void:
	pass


func _play(name: String, speed := 6, loop := true) -> void:
	# v5.54: kare animasyonunda "Hasar" şeridi varsa öfke evresinde (< %30 can) Idle yerine o oynar
	if name == "Idle" and kare_kutu.has("Hasar") and ofke_evresi():
		name = "Hasar"
	anim_speed = speed
	anim_loop = loop
	if anim != name:
		anim = name
		anim_i = 0
		anim_t = 0


func _warn(frames: int) -> int:
	var n := roundi(frames * lerpf(1.0, float(Ayar.d("ates_arasi")), 0.5))
	warn_t = n
	dunya.ses("charge")
	return n


func _giris() -> void:
	if air:
		_air_step()
		_play("Fall", 6)
		return
	_landed()
	evre = 1
	act = "rest"
	t = 40


func _air_step() -> void:
	air_vel.y += G
	pos += air_vel
	pos.x = clampf(pos.x, x_min, x_max)
	if air_vel.y > 0 and pos.y >= floor_y:
		pos.y = floor_y
		air = false
		air_vel = Vector2.ZERO


func _landed() -> void:
	# v5.42: iniş tozu: ayağın iki yanında duman puf'u (kullanıcının efekt sayfası)
	for yon in [-1.0, 1.0]:
		EfektKare.oynat(dunya.efektler, pos + Vector2(yon * 14.0, -6.0), "puf", 6, 4, 0, false,
			Color(1, 1, 1, 0.85), 1.4)
	dunya.salla(8 / 60.0)
	dunya.ses("punch")


func face_player() -> void:
	var o = en_yakin_oyuncu()
	if o:
		facing_left = o.global_position.x < pos.x


func _fight() -> void:
	_durani_izle()
	if warn_t > 0:
		warn_t -= 1
	if act == "rest":
		if air:
			_air_step()
			_play("Fall", 6)
			if not air:
				_landed()
			return
		face_player()
		_play("Idle", 8)
		t -= 1
		var o = en_yakin_oyuncu()
		if o and absf(o.global_position.x - pos.x) < geri_sicra and t > 20 and t < 50:
			var back := -1.0 if o.global_position.x > pos.x else 1.0
			var to := clampf(pos.x + back * 90.0, x_min, x_max)
			if absf(to - pos.x) > 30:
				air = true
				air_vel = Vector2((to - pos.x) / 40.0, -G * 20.0)
				return
		if t <= 0:
			_next_act()
		return
	call("_" + act)


# v5.19: saldırı sırası her turda karışık gelir ve aynı saldırı art arda
# gelmez (tur sonu ile başı aynıysa başa gelen sona atılır). Patronun ilk
# turunda (act_no == 0) listenin ilk saldırısı yerinde kalır, geri kalanlar
# karışır.
func _next_act() -> void:
	if queue.is_empty():
		queue = _sira(phase2())
		if act_no > 0:
			queue.shuffle()
			if queue.size() > 1 and queue[0] == last_act:
				queue.push_back(queue.pop_front())
		elif queue.size() > 2:
			var ilk = queue.pop_front()
			queue.shuffle()
			queue.push_front(ilk)
	act = queue.pop_at(_uygun_saldiri())
	last_act = act
	act_no += 1
	adim = 0
	t = 0
	# Biçim: %40 asıl, %30 ve %30 diğer ikisi; patronun ilk saldırısı hep asıl.
	var r := randf()
	varyant = 0 if r < 0.4 or act_no == 1 else (1 if r < 0.7 else 2)
	if act_no > 1 and _son_bicim.get(act, -1) == varyant and randf() < Takim.zeka():
		varyant = (varyant + 1) % 3          # aynı saldırı iki kez aynı biçimde gelmez
	_son_bicim[act] = varyant


## 12.28: DURUMA GÖRE SALDIRI. Turda kalan ilk üç saldırıdan o ana en uygun olanı seçilir; torba değişmediği için
## hiçbir saldırı ötekilerden sık gelmez, yalnız doğru anda gelir. Satır: [en az, en çok uzaklık, havadaki oyuncuya
## uygunluk, yerinde duran oyuncuya uygunluk].
const DURUM := {
	"hucum": [70, 400, 0, 1], "yarma": [0, 170, 0, 1], "alev": [0, 130, 0, 0], "nefes": [0, 180, 0, 0], "kamci": [0, 170, 0, 1],
	"yumruk": [0, 170, 0, 1], "pence": [0, 170, 0, 1], "hortum": [0, 190, 0, 0], "savur": [80, 320, 0, 1], "dil": [50, 230, 0, 1],
	"sicra": [60, 320, -1, 1], "gok": [60, 320, -1, 1], "dalis": [0, 220, 0, 1], "deprem": [0, 400, -2, 1], "kokler": [0, 400, -1, 2],
	"gayzer": [0, 400, -1, 2], "filiz": [0, 400, -1, 2], "yagmur": [80, 400, 0, 2], "bomba": [90, 400, 0, 2], "fuze": [100, 400, 0, 2],
	"torpido": [90, 400, -1, 1], "lazer": [90, 400, 1, 0], "tarama": [90, 400, 1, 0], "ates": [70, 400, 1, 0], "yelpaze": [50, 280, 2, 0],
	"throw": [90, 400, 0, 1], "leap": [60, 320, -1, 1], "charge": [70, 400, 0, 1], "sweep": [0, 190, 0, 1], "shards": [60, 400, 1, 0],
	"cig": [0, 400, -2, 1], "kusatma": [60, 400, 0, 1], "simsek": [0, 400, 0, 1], "kor": [90, 400, -1, 1], "kasirga": [0, 400, 0, 1],
	"girdap": [0, 400, -1, 1], "cekic": [90, 400, -1, 1], "kiyamet": [0, 400, 0, 2],
	"cagir": [110, 400, 0, 0], "dose": [100, 400, 0, 1], "shells": [80, 400, 0, 1], "gas": [0, 200, 0, 2], "ram": [60, 400, 0, 1]}
var _son_bicim := {}
var _sirayla := false           # zincirin ikinci saldırısı: seçim yok
var _isabetler := {}            # saldırı -> oyuncuyu kaç kez vurdu
var _duran := 0                 # en yakın oyuncu kaç karedir aynı yerde
var _duran_x := 0.0


func isabet_etti() -> void:
	_isabetler[last_act] = _isabetler.get(last_act, 0) + 1


func _uygun_saldiri() -> int:
	var o = en_yakin_oyuncu() if dunya else null
	if o == null or _sirayla or act_no == 0 or queue.size() < 2 or randf() > 0.9 * Takim.zeka():
		return 0
	var uzak: float = absf(o.global_position.x - pos.x)
	var iyi := 0
	var en := -INF
	for i in mini(3, queue.size()):
		var ad: String = queue[i]
		var s: Array = DURUM.get(ad, [0, 400, 0, 0])
		var puan_ := 1.0 if uzak >= s[0] and uzak <= s[1] else -0.5
		if not o.is_on_floor():
			puan_ += 0.5 * s[2]
		if _duran > 60:
			puan_ += 0.5 * s[3]
		puan_ += 0.4 * mini(2, _isabetler.get(ad, 0)) - 0.1 * i - (2.0 if ad == last_act else 0.0)
		if puan_ > en:
			en = puan_
			iyi = i
	return iyi


func _durani_izle() -> void:
	var o = en_yakin_oyuncu()
	if o == null or absf(o.global_position.x - _duran_x) > 26.0:
		_duran = 0
		_duran_x = o.global_position.x if o else 0.0
	else:
		_duran += 1


# v5.19: canın %30'u ya da altı (ölmemişse): kısa molalar, kızıl nabız.
func ofke_evresi() -> bool:
	return hp * 10 <= max_hp * 3 and hp > 0


func _end_act() -> void:
	act = "rest"
	# Mola (kare): 1. evrede 70, 2. evrede 40, öfkede 26; her seferinde
	# %75-130 arası değişir. 2. evrede ara sıra (öfkede daha sık) mola 16
	# kareye iner: iki saldırı neredeyse arka arkaya gelir.
	var taban := 40 if phase2() else 70
	if ofke_evresi():
		taban = 26
		if not _ofke_duyuruldu:
			_ofke_duyuruldu = true
			dunya.salla(0.25)
			dunya.ses("charge")
	t = ates_arasi(roundi(taban * randf_range(0.75, 1.3)))
	if phase2() and randf() < (0.4 if ofke_evresi() else 0.25):
		t = mini(t, 16)


## v5.36: sağa bakan, AYAĞA göre bir nokta -> iskeletin şimdiki bükülmüş hali (aynı
## uzayda). Nokta çizimin yüzeyine bağlanır (örgüyle aynı kemik ağırlıkları): patron
## eğilince, öne atılınca nokta da çizimle birlikte gider. İskeletsiz patronda (ya da
## --iskeletsiz / --kutu-sabit ile) aynı nokta döner.
func iskeletli(p: Vector2) -> Vector2:
	var s := serit as IskeletSerit
	if s == null:
		return p
	return (s.yuzey_nokta(s.capa + p / s.kat) - s.capa) * s.kat


## v5.36: sağa bakan, ayağa göre kutu -> iskeletin bükülmüş hali: iki karşıt köşe çizimle
## gider (kutu çömelince küçülür, uzanınca büyür; dönmeyle şişmez).
func iskeletli_kutu(r: Rect2) -> Rect2:
	if not (serit is IskeletSerit):
		return r
	var a := iskeletli(r.position)
	var b := iskeletli(r.end)
	var c := iskeletli(r.get_center())
	var boy := (b - a).abs()
	# aşırı bükülmede (kutu çökmesin / şişmesin) boyut oranı sınırlı
	boy = Vector2(clampf(boy.x, r.size.x * 0.6, r.size.x * 1.4), clampf(boy.y, r.size.y * 0.6, r.size.y * 1.4))
	return Rect2(c - boy / 2.0, boy)


## Sağa bakan patron için verilmiş bir kutu, dünyada ve şimdiki yönde.
## v5.36: iskeletli patronda kutu (boyu aynı) merkezinden çizimin bükülmesini izler.
func dunya_kutu(r: Rect2) -> Rect2:
	if serit is IskeletSerit:
		r = iskeletli_kutu(r)
	if facing_left:
		r = Rect2(-r.position.x - r.size.x, r.position.y, r.size.x, r.size.y)
	r.position += pos
	return r


func vurdu_mu(r: Rect2) -> bool:
	var k := dunya_kutu(r)
	for o in dunya.oyuncular:
		if o.canli() and k.intersects(o.govde_rect()):
			return true
	return false


## Eski kodun "p.pos"u: en yakın oyuncunun gövde ortası (ayağın 18 üstü).
func op(o) -> Vector2:
	return hedef_noktasi(o) if o else pos


# ------------------------------------------------------------- isabetler --

## Mermilerin hedefi: gövde (alt sınıflar parçaları da ekler).
func hedef_dunya() -> Rect2:
	if eski_tip:
		# eski patronlar isabeti vur() içinde kendileri sınar: kaba kutu bütün ekran
		return Rect2(dunya.cam - Vector2(16, 16), Dunya.VIEW + Vector2(32, 32))
	return _vurus_govde()


## v5.36: mermiyle vurulan gövde kutusu (dünyada): görünür gövde kutusu varsa o.
func _vurus_govde() -> Rect2:
	var g = kare_veri("g")
	if g != null:    # v5.42: kare animasyonunda kutu karenin alfa sınırından
		return dunya_kutu(Rect2(g[0], g[1], g[2], g[3]))
	return dunya_kutu(gorunur_kutu if gorunur_kutu.has_area() else govde)


func vur(miktar: int, _kaynak = null) -> bool:
	if evre >= 2:
		return false
	if not _vurus_govde().has_point(_kaynak.global_position if _kaynak else pos):
		return false
	dunya.ses(Isabet.ses_hasar(self))
	if evre == 1:
		hp -= hasar_payi(miktar)
		if _parla_ara <= 0:    # v5.32: parlama kısmi ve sınırlı (Isabet)
			_parla = Isabet.PARLA_KARE
			_parla_ara = Isabet.PARLA_ARA
		if hp <= 0:
			_start_death()
	return true


func vurulabilir() -> bool:
	return not olu if eski_tip else evre == 1


## Soğutma dalgası patronu öldürmez (ölüm sırası kendi işlemeli): yalnızca
## bir silahından biraz koparır.
func dalga_vurur() -> bool:
	for pp in parcalar:
		if pp.hp > 1:
			pp.hp = maxi(1, pp.hp - 3)
			pp.flash = 4
			break
	if has_method("_hp_topla"):
		call("_hp_topla")
	return false


func tehlikeli() -> bool:
	if air and air_vel.y > 0:
		return true
	return temas.has(act) and adim in temas[act]


func _govde_tehlike() -> Rect2:
	return dunya_kutu(govde.grow(-4))


## v5.36 hata ayıklama (--kutu-goster, PatronKutuCizici): [[dünya Rect2, renk], ...]
func kutu_cizimi() -> Array:
	var l: Array = [[_vurus_govde(), Color(0.2, 1.0, 0.2)], [_govde_tehlike(), Color(1.0, 0.9, 0.2)]]
	return l


func nokta_cizimi() -> Array:
	return []


func _kutulari_guncelle() -> void:
	var h := hedef_dunya()
	Kutular.boyutla(hedef_kutu, Rect2(h.position - global_position, h.size))
	hedef_kutu.monitorable = (not olu) if eski_tip else evre <= 1
	var acik := evre == 1 and tehlikeli() and not eski_tip
	govde_kutu.monitorable = acik
	govde_kutu.set_meta("sebep", tur + ":" + act)
	if acik:
		var g := _govde_tehlike()
		Kutular.boyutla(govde_kutu, Rect2(g.position - global_position, g.size))


# ------------------------------------------------------------ telegraf ----

## v5.35: SALDIRI TELEGRAFI. Saldırıdan önceki son TELEGRAF_KARE karede (warn_t): gövde
## ısınır (_ciz), görüntü yarım piksel titrer (yalnız görsel katman: Serit.gorsel_ofset,
## çarpışma ve parça kutuları aynı kalır) ve bir kez kısa "tık" sesi çalar.
## Titreme EKRAN SARSINTISI KAPALI ya da YUMUŞAK yanıp sönme açıkken yok.
const TELEGRAF_KARE := 10
const TELEGRAF_SES := 6


## 0 (telegraf yok) .. 1 (saldırı anı): warn_t azaldıkça artar.
func _telegraf_g() -> float:
	if evre != 1 or warn_t <= 0 or warn_t > TELEGRAF_KARE:
		return 0.0
	return float(TELEGRAF_KARE + 1 - warn_t) / float(TELEGRAF_KARE)


func _telegraf_adim() -> void:
	var g := _telegraf_g()
	if warn_t == TELEGRAF_SES and evre == 1:
		dunya.yonlu_ses("turret",global_position.x)
	if serit:
		var o := Vector2.ZERO
		if g > 0.4 and GeriBildirim.sarsinti_carpani() > 0.0 and not Erisim.yumusak():
			o.x = 1.0 if (dunya.frame & 1) == 0 else -1.0
		serit.gorsel_ofset = o


## v5.35: patronun ölümünün ilk karesi: 9 karelik donma + beyaz flaş (EKRAN FLAŞLARI
## ayarına göre yumuşar ya da hiç çıkmaz). Sarsıntı / titreşim GeriBildirim.patron_oldu'da.
func _olum_hissi() -> void:
	dunya.donma(9, "patron_olum_" + tur)
	# Opus: flaş daha kısa ve hafif (0.5 alfa ekranı ~6 kare bembeyaz bırakıyordu);
	# ara patronlarda ilk flaş yok, yalnız donma.
	if not tur.begins_with("ara"):
		GeriBildirim.flas(dunya, Color(1.0, 0.97, 0.88), 0.28, 0.18)
	if serit:
		serit.gorsel_ofset = Vector2.ZERO


## Ölüm patlama zinciri aralığı (kare): zincir ZINCIR_KARE (~1,75 sn) sürer, patlamalar
## sıklaşır (başta seyrek, sonda 2 karede bir). `kalan`: kalan patlama sayısı.
const ZINCIR_KARE := 105
var _zincir_toplam := 0


func _zincir_ara(kalan: int) -> int:
	if kalan > _zincir_toplam:
		_zincir_toplam = kalan
	var n := maxi(1, _zincir_toplam)
	var ilk := maxf(3.0, 2.0 * ZINCIR_KARE / n - 2.0)
	return maxi(2, roundi(lerpf(2.0, ilk, float(kalan) / n)))


## Zincirin sonundaki büyük patlama: patlama topluluğu, ışık, beyaz flaş, en büyük
## sarsıntı (trauma 1,0), alçak "büyük patlama" sesi ve metal parça yağmuru.
func _son_patlama(merkez := Vector2.INF) -> void:
	var m := _vurus_govde().get_center() if merkez == Vector2.INF else merkez
	for k in 7:
		dunya.patlama(m + Vector2(randf_range(-56, 56), randf_range(-40, 18)), true)
	GeriBildirim.sars(dunya, 1.0)
	dunya.ses("big_explosion")
	GeriBildirim.flas(dunya, Color(1.0, 0.93, 0.78), 0.18 if tur.begins_with("ara") else 0.32, 0.25)
	HDIsik.parla(m, Color(1.0, 0.72, 0.38), 4.0, 44, 1.8)
	Parcacik.parca(m, Vector2.ZERO, 18, Parcacik.PALET_SICAK, 1.7)
	Parcacik.kivilcim(m, Vector2.ZERO, 22, Color(1.0, 0.88, 0.55))
	Parcacik.duman(m, 5)


# ----------------------------------------------------------------- ölüm --

func _start_death() -> void:
	evre = 2
	explosions_left = 16
	delay = 20
	warn_t = 0
	renk = Color.WHITE
	air = false
	pos.y = floor_y
	dunya.puan_ekle(puan)
	# v5.44 başarım: 3+ silah parçalı patron, bütün parçaları yok edilerek öldü (SİLAHSIZLANDIRMA)
	if parcalar.size() >= 3 and parcalar.all(func(q): return not q.canli()):
		Skor.olay("silahsiz")
	Skor.olay("patron")
	DusenEsya.dusur(self)              # v5.43: ara patron kredi saçar / kask bırakır (boss_* hiçbir şey)
	GeriBildirim.patron_oldu(dunya)    # v5.32: sarsıntı + titreşim
	_olum_hissi()                      # v5.35: donma + flaş
	dunya.oldurulen += 1
	dunya.dron_tecrubesi(1, 10)
	# v5.21 ARCADE puan çarpanı
	dunya.carpan =minf(dunya.carpan + Dunya.CARPAN_ADIM, Dunya.CARPAN_SINIR)
	_play("Death", 7, false)
	dunya.mermileri_sil()
	for e in get_tree().get_nodes_in_group("dusman"):
		if e != self and e.tur in ["kaya_tasi", "shockwave", "grenade"]:
			e.queue_free()
	dunya.ses("big_explosion")


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	if explosions_left > 0:
		delay = _zincir_ara(explosions_left)    # v5.35: sıklaşan zincir (~1,75 sn)
		var r := _vurus_govde()
		dunya.patlama(Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			randi() & 1 == 0)
		explosions_left -= 1
		if explosions_left == 0:
			_son_patlama()                      # v5.35: son büyük patlama
			fade = 60
			dunya.ara_patron_bitti(self)
		return
	fade -= 1
	delay = 1
	alpha = fade / 60.0
	if fade <= 0:
		queue_free()


# --------------------------------------------------------------- çizim --

func _ciz() -> void:
	var kalan := _parla
	if _parla > 0:
		_parla -= 1
	if _parla_ara > 0:
		_parla_ara -= 1
	var r := renk
	# v5.35: saldırı telegrafı: son TELEGRAF_KARE karede gövde giderek ısınır (tek yönlü artış,
	# yanıp sönme yok); KAPALI / AZALTILMIŞ flaş ayarında parlama sönük ya da hiç.
	var tg := _telegraf_g()
	if tg > 0.0:
		var k := 1.0 + 0.55 * tg * Erisim.flas_carpan()
		r = Color(r.r * k, r.g * k * 0.96, r.b * k * 0.85, r.a)
	# Öfke evresinde patron kızıla doğru nabız gibi atar (v5.19).
	if evre == 1 and ofke_evresi():
		# v5.32: EKRAN FLAŞLARI açıkken kızıl nabız yok: sabit, hafif kızıl ton
		if Erisim.flas_kademe() > 0 or Erisim.yumusak():
			r = renk.lerp(Color(1.5, 0.55, 0.45), 0.15)
		else:
			r = renk.lerp(Color(1.5, 0.55, 0.45), 0.25 + 0.2 * sin(dunya.frame * 0.15))
	modulate = Isabet.parlama_rengi(kalan, Color(r, alpha))


func _ciz_patron() -> void:
	sprite.visible = false
	if serit:
		var i := anim_i
		if not anim_loop:
			i = mini(i, serit.uzunluk(anim) - 1)
		serit.sola = facing_left
		serit.goster(anim, i, float(anim_t) / maxi(1, anim_speed), anim_loop)
	warn.visible = warn_t > 0 and Erisim.bit(warn_t, 2) == 0
	# Gövde kutusu alçak bir şerit olan patronlarda da ünlem çizimin üstünde, ekranın içinde dursun.
	var ust := govde.position.y if gorunur_kutu.size == Vector2.ZERO else minf(govde.position.y, gorunur_kutu.position.y)
	warn.position = Vector2(-8, maxf(ust - 26, dunya.cam.y + 44 - pos.y))


## Bir parça patladı: sarsıntı, puan, ses. Son parçaysa patronu öldürür ve true döner.
func _son_parca_mi(pp: PatronParcasi) -> bool:
	dunya.donma(4, "parca_yikim")    # v5.35: 4 karelik donma
	dunya.puan_ekle(2500)
	dunya.salla(10 / 60.0)
	dunya.ses("big_explosion")
	var kalan := 0
	for q in parcalar:
		kalan += q.hp
	if kalan <= 0:
		hp = 0
		_start_death()
		return true
	dunya.hud.not_goster("%s PATLADI!" % pp.ad)
	return false
