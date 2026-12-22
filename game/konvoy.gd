## Özel mod. Mantık sabit 60 Hz. Ana hikâyenin kayıt ve fiziğinden bağımsızdır.
extends Node2D

signal don
const AD := ["MOTOSİKLET KAÇIŞI","ZIRHLI TREN","JETPACK • YÜKSELİŞ","DENİZALTI","HELİKOPTER","SAVAŞ ZIRHI","YÖRÜNGE AVCISI","ÇÖKÜŞTEN KAÇIŞ"]
const EN := ["BIKE PURSUIT","ARMORED TRAIN","JETPACK ASCENT","SUBMARINE","HELICOPTER","POWER ARMOR","ORBITAL FIGHTER","COLLAPSE ESCAPE"]
const NOT := [
	"Barikatları aş. Zıpla ile ön tekeri kaldır.",
	"Vagonların üstünde koş. Köprü mayınlarını vur.",
	"Sola ve sağa süzül. Maden şaftı yukarı uzanıyor.",
	"Akıntıyı dengele. Mayınları torpidoyla vur.",
	"Yüksel ve alçal. Dronlara karşı irtifanı koru.",
	"Ağır silah çift vurur. Enkazın üzerinden sıçra.",
	"İkiz topunla yörüngeyi temizle. Sürüklenmeye dikkat.",
	"Düşen enkazı atlat. Tünel çökmeden çıkışa ulaş."]
const INFO := [
	"Jump the barricades and fire on patrols.",
	"Run on the moving train. Shoot the bridge mines.",
	"Steer through the rising mine shaft.",
	"Fight the current. Fire torpedoes at mines.",
	"Change altitude and intercept the drones.",
	"Heavy rounds hit twice. Leap over the ruins.",
	"Fire twin cannons. Compensate for drift.",
	"Dodge falling rubble. Reach the tunnel exit."]
const SARKI := ["bolum4","bolum8","asansor","batik","nehir","bolum2","bolum9","kalp"]
const RENK := ["ff9050","efb758","78eee7","33caff","aff2b7","e5cf6a","b1adff","ff675b"]
const GOK := ["452947","343659","1a2843","0b405a","34566d","502d33","161634","481938"]
const MESAFE := [1800,1920,1680,1800,1800,1740,1740,1560]
const C := Color("0a1021")
const BEYAZ := Color("e5efff")
const MUTLU := Color("7ef0ca")
const KIRMIZI := Color("ff634c")
const KAYIT := "user://konvoy1080.cfg"
const SOL := Rect2(12,37,52,76)
const SAG := Rect2(362,37,52,76)
const TAKIM := Rect2(103,137,220,32)
const GERI := Rect2(12,188,90,39)
const OYNA := Rect2(114,188,198,39)
const ILERI := Rect2(324,188,90,39)
enum { LISTE, OYUN, MOLA, ZAFER, KAYIP }
var ana
var durum := LISTE
var bolum := 0
var iki := false
var t := 0
var sayac := 0
var can := 5
var puan := 0
var bekle := 0
var kalkan := 0
var koruma := 0
var atil := 0
var ilerleme := 0
var yon := Vector2.RIGHT
var p := Vector2.ZERO
var v := Vector2.ZERO
var son := 0
var hedefler: Array = []
var mermi: Array = []
var parcacik: Array = []
var etiket: Array[Yazi] = []
var cfg := ConfigFile.new()

func _ready() -> void:
	if Ayar.evren==64:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_fon = ColorRect.new()
		_fon.size = Vector2(426,240)
		_fon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fon.show_behind_parent = true
		var fm := ShaderMaterial.new()
		fm.shader = preload("res://game/hd_manzara.gdshader")
		_fon.material = fm
		add_child(_fon)
	cfg.load(KAYIT)
	for i in 11:
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		add_child(y)
		etiket.append(y)
	_gec(LISTE)

func _ad() -> String:
	return EN[bolum] if Dil.ingilizce() else AD[bolum]

func _ikili(tr: String,en: String) -> String:
	return en if Dil.ingilizce() else tr

func _yazi(i: int, s: String, x: int,y: int,c := BEYAZ,big := false) -> void:
	var a: Yazi = etiket[i]
	a.visible = true
	a.position = Vector2(x,y)
	a.boyut = Yazi.BUYUK if big else Yazi.KUCUK
	a.color = c
	if a.text!=s:
		a.text = s

func _rekor() -> int:
	return int(cfg.get_value("ikili" if iki else "tek",str(bolum),0))

func _gec(n: int) -> void:
	durum = n
	set_meta("konvoy_menu",durum!=OYUN)
	for y in etiket:
		y.hide()
	if durum==OYUN:
		_hud()
	elif durum==LISTE:
		_yazi(0,"%02d / 08    %s"%[bolum+1,_ad()],213,15,BEYAZ,true)
		_yazi(1,"<",38,68,MUTLU,true)
		_yazi(2,">",388,68,MUTLU,true)
		_yazi(3,INFO[bolum] if Dil.ingilizce() else NOT[bolum],213,117)
		_yazi(4,_ikili("2P • SÜRÜCÜ + NİŞANCI","2P • DRIVER + GUNNER") if iki else _ikili("1P • TEK PİLOT","1P • SOLO PILOT"),213,148,MUTLU)
		_yazi(5,_ikili("2P yerel • IJKL + O veya ikinci oyun kolu","Local 2P • IJKL + O or second pad") if iki else _ikili("Yön • Ateş • Zıpla • Atıl ile kalkan","Move • Fire • Jump • Dash to shield"),213,173)
		_yazi(6,_ikili("GERİ","BACK"),57,202)
		_yazi(7,_ikili("GÖREVE BAŞLA","LAUNCH"),213,199,BEYAZ,true)
		_yazi(8,"%06d"%_rekor(),369,202)
	else:
		_yazi(0,_ad(),213,42)
		_yazi(1,_ikili("MOLA","PAUSED") if n==MOLA else (_ikili("GÖREV TAMAM","MISSION CLEAR") if n==ZAFER else _ikili("ARAÇ KAYBI","VEHICLE LOST")),213,69,MUTLU if n!=KAYIP else KIRMIZI,true)
		_yazi(2,"%06d   /   %s  %06d"%[puan,_ikili("REKOR","BEST"),_rekor()],213,102)
		_yazi(3,_ikili("KALKAN • ATIL   /   ATEŞ • BASILI TUT","SHIELD • DASH   /   HOLD FIRE"),213,135)
		_yazi(6,_ikili("LİSTE","LIST"),57,202)
		_yazi(7,_ikili("DEVAM ET","RESUME") if n==MOLA else _ikili("YENİDEN","RETRY"),213,199,BEYAZ,true)
		if n==ZAFER:
			_yazi(8,_ikili("SONRAKİ","NEXT"),369,202,MUTLU)
	queue_redraw()

func _hud() -> void:
	_yazi(0,"%02d  %s"%[bolum+1,_ad()],106,7)
	_yazi(1,"%06d"%puan,322,7)
	_yazi(2,"%02d"%ceili((MESAFE[bolum]-ilerleme)/60.0),382,7,MUTLU)

func _sec(delta_i: int) -> void:
	bolum = posmod(bolum+delta_i,8)
	Ses.play("menu")
	_gec(LISTE)

func _basla() -> void:
	if durum==MOLA:
		_gec(OYUN)
		return
	p = Vector2(210,180) if bolum==2 else Vector2(100,180 if _yer() else 120)
	v = Vector2.ZERO
	yon = Vector2.UP if bolum==2 else Vector2.RIGHT
	t = 0
	puan = 0
	ilerleme = 0
	can = 5
	bekle = 0
	koruma = 0
	kalkan = 0
	atil = 0
	hedefler.clear()
	mermi.clear()
	parcacik.clear()
	Ses.song(SARKI[bolum])
	Ses.play("start")
	_gec(OYUN)

func mola() -> void:
	if durum==OYUN:
		_gec(MOLA)

func esc() -> bool:
	if durum==OYUN:
		mola()
	elif durum==LISTE:
		don.emit()
	else:
		_gec(LISTE)
	return true

func tikla(q: Vector2) -> bool:
	if durum==OYUN:
		return false
	if GERI.has_point(q):
		return esc()
	if OYNA.has_point(q):
		_basla()
	elif durum==LISTE:
		if SOL.has_point(q) or SAG.has_point(q):
			_sec(1 if SAG.has_point(q) else -1)
		elif TAKIM.has_point(q):
			iki = not iki
			_gec(LISTE)
	elif durum==ZAFER and ILERI.has_point(q):
		_sec(1)
		_basla()
	return true

func _physics_process(_dt: float) -> void:
	var bir: int = ana._oyuncu_tuslari(0) if iki and durum==OYUN else (ana._read_input() | Dokunmatik.bitler)
	var yeni := bir & ~son
	son = bir
	sayac += 1
	if sayac<=10:
		return
	if yeni&Girdi.SELECT:
		esc()
	elif durum!=OYUN:
		if yeni&(Girdi.START|Girdi.ATES|Girdi.ZIPLA):
			_basla()
		elif durum==LISTE and yeni&(Girdi.SOL|Girdi.SAG):
			_sec(1 if yeni&Girdi.SAG else -1)
		elif durum==LISTE and yeni&(Girdi.YUKARI|Girdi.ASAGI):
			iki = not iki
			_gec(LISTE)
		elif durum==ZAFER and yeni&Girdi.SAG:
			_sec(1)
			_basla()
	elif yeni&Girdi.START:
		mola()
	else:
		var top: int = ana._oyuncu_tuslari(1) if iki else bir
		_adim(bir,top,yeni)

func _yer() -> bool:
	return bolum in [0,1,5,7]

func _yon(b: int) -> Vector2:
	return Vector2(int(bool(b&Girdi.SAG))-int(bool(b&Girdi.SOL)),int(bool(b&Girdi.ASAGI))-int(bool(b&Girdi.YUKARI))).normalized()

func _adim(b: int, top: int, yeni: int) -> void:
	t += 1
	ilerleme += 1
	koruma = maxi(0,koruma-1)
	kalkan = maxi(0,kalkan-1)
	atil = maxi(0,atil-1)
	bekle = maxi(0,bekle-1)
	var hareket := _yon(b)
	var dik := bolum==2
	if _yer():
		v.x = move_toward(v.x,hareket.x*(1.9 if bolum==5 else 2.8),0.41)
		if yeni&(Girdi.ZIPLA|Girdi.YUKARI) and p.y>=180.0:
			v.y = -6.5
		v.y += 0.245
		if bolum==7 and t%3==0:
			p.x -= 1.0
			if p.x<42:
				_hasar(p)
				p.x = 87
	else:
		var kuvvet := 0.096 if bolum in [3,6] else 0.34
		v = v.move_toward(hareket*2.8,kuvvet)
		if bolum==3:
			p.y += sin(t*0.034)*0.37
		if yeni&Girdi.ZIPLA:
			v.y = -3.9
	if yeni&Girdi.ATIL and atil==0:
		kalkan = 37
		atil = 168
		Ses.play("weapon")
	p += v
	p.x = clampf(p.x,72 if dik else 36,354 if dik else 340)
	p.y = clampf(p.y,106 if dik else 56,180 if _yer() else 202)
	if _yer() and p.y>=180:
		v.y = 0
	if dik:
		yon = Vector2(_yon(top).x*0.7,-1).normalized() if iki else Vector2.UP
	else:
		yon = Vector2(1,_yon(top).y*0.68).normalized() if iki else Vector2.RIGHT
	if top&Girdi.ATES and bekle<=0:
		bekle = int([9,8,8,17,7,16,9,7][bolum])
		Ses.play("fire_3" if bolum==6 else "fire_0")
		for offset in ([-4,4] if bolum==6 else [0]):
			mermi.append([p+yon*13+Vector2(0,offset),yon*(4.5 if bolum==3 else 6.5),false])
	var siklik := 66 if t<720 else (53 if t<1300 else 47)
	if t%81==36 and t<680 or t>=680 and t%siklik==0:
		_dogur()
	_isle()
	if can<=0:
		_gec(KAYIP)
		Ses.play("player_death")
	elif ilerleme>=int(MESAFE[bolum]):
		puan += can*250+1000
		if puan>_rekor() and not Kayit.yazma_kapali():
			cfg.set_value("ikili" if iki else "tek",str(bolum),puan)
			cfg.save(KAYIT)
		_gec(ZAFER)
		Ses.play("power_up")
	else:
		if t%6==0:
			_hud()
		queue_redraw()

func _dogur() -> void:
	var sirasi := t/41+bolum
	var blok := _yer() and sirasi%3==1
	var konum := Vector2(444,177 if _yer() else 65+posmod(sirasi*41,118))
	var hiz := Vector2(-2.3-t/2300.0,0)
	if bolum==2:
		konum = Vector2(78+posmod(sirasi*79,258),17)
		hiz = Vector2(0,1.36+t/2400.0)
	elif bolum==7 and not blok:
		konum = Vector2(64+posmod(sirasi*29,248),16)
		hiz = Vector2(-0.16,1.6)
	elif bolum==4 or bolum==6:
		hiz.y = -0.36 if sirasi%2==0 else 0.36
	# konum, hız, dayanıklılık, yaş, üzerinden atlanacak bariyer
	hedefler.append([konum,hiz,2 if bolum in [3,5] else 1,0,blok])

func _etki(q: Vector2,c: Color) -> void:
	if not Erisim.sakin():
		for i in 6:
			parcacik.append([q,Vector2.from_angle(i*TAU/6.0)*1.4,11,c])

func _hasar(q: Vector2) -> void:
	if kalkan>0 or koruma>0:
		return
	can -= 1
	koruma = 72
	Ses.play("player_hurt")
	_etki(q,KIRMIZI)

func _isle() -> void:
	for i in range(parcacik.size()-1,-1,-1):
		var a: Array = parcacik[i]
		a[0]+=a[1]
		a[2]-=1
		if a[2]<=0:
			parcacik.remove_at(i)
	for i in range(mermi.size()-1,-1,-1):
		var m: Array = mermi[i]
		m[0] += m[1]
		var q: Vector2 = m[0]
		if not Rect2(-12,16,458,230).has_point(q):
			mermi.remove_at(i)
		elif m[2]:
			if q.distance_squared_to(p)<121:
				_hasar(q)
				mermi.remove_at(i)
		else:
			for e in hedefler:
				if e[4] or e[2]<=0 or q.distance_squared_to(e[0])>169:
					continue
				e[2]-=2 if bolum==5 else 1
				mermi.remove_at(i)
				_etki(q,MUTLU)
				if e[2]<=0:
					puan += 120
					Ses.play("enemy_down")
				break
	for i in range(hedefler.size()-1,-1,-1):
		var e: Array = hedefler[i]
		e[0]+=e[1]
		e[3]+=1
		var q: Vector2 = e[0]
		if e[2]<=0 or not Rect2(-24,0,486,240).has_point(q):
			hedefler.remove_at(i)
		elif q.distance_squared_to(p)<(529 if e[4] else 324):
			_hasar(q)
			hedefler.remove_at(i)
		elif e[3]==44 and not e[4] and bolum not in [3,7]:
			mermi.append([q,q.direction_to(p)*2.15,true])

func _kutu(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

var _fon: ColorRect
## Her görevin HD ufku: hikâye bölümü (assets/hd/ufuk).
const UFUK := [4,9,19,15,8,6,10,20]
var _ufuk := -1

func _hd_ciz() -> void:
	var a := Color(RENK[bolum])
	var g := Color(GOK[bolum])
	var fm: ShaderMaterial = _fon.material
	if _ufuk!=bolum:      # listede gezerken eski ufuk kalır, yenisi arkada hazırlanır
		if _ufuk>=0:
			CizHD.ufuk_hazirla(UFUK[bolum])
		if _ufuk<0 or CizHD.ufuk_hazir(UFUK[bolum]):
			fm.set_shader_parameter("manzara",CizHD.ufuk(UFUK[bolum]))
			_ufuk = bolum
	fm.set_shader_parameter("an",0.0 if Erisim.sakin() else t/60.0)
	fm.set_shader_parameter("kay",clampf(ilerleme/float(MESAFE[bolum]),0.0,1.0) if durum!=LISTE else 0.4)
	var hiz := 0 if Erisim.sakin() else t
	# hız çizgileri, kabarcıklar, yıldız tozu
	for i in 22:
		var kat := 1.0+i%3
		if bolum==2:
			var q := Vector2(60+posmod(i*73,306),fposmod(i*53.0+hiz*kat*1.4,250.0)-5.0)
			draw_line(q,q-Vector2(0,5+kat*3),Color(a,0.10+0.05*kat),0.8,true)
		elif bolum==3:
			var q := Vector2(fposmod(i*61.0-hiz*kat*0.6,440.0)-7.0,fposmod(i*47.0-hiz*kat*0.35,240.0))
			draw_arc(q,0.8+kat*0.5,0,TAU,12,Color(0.7,0.95,1.0,0.35),0.5,true)
		else:
			var q := Vector2(fposmod(i*83.0-hiz*kat*2.6,470.0)-20.0,30.0+posmod(i*47,150))
			draw_line(q,q+Vector2(5+kat*5,0),Color(a.lightened(0.3),0.05+0.04*kat),0.7,true)
	if bolum==2:
		for j in [0,374]:
			CizHD.levha(self,Rect2(j-2,-4,56,248),g.lightened(0.05),g.darkened(0.5),0.0)
			for i in 10:
				var y := fposmod(hiz*2.0+i*30.0,300.0)-34.0
				CizHD.levha(self,Rect2(j+3,y,46,26),g.lightened(0.22),g.darkened(0.15),2.0)
				for k in [Vector2(6.5,3.5),Vector2(45.5,3.5),Vector2(6.5,22.5),Vector2(45.5,22.5)]:
					CizHD.pul(self,Vector2(j,y)+k,1.1,a.darkened(0.25))
				if i%3==0:
					CizHD.isik(self,Vector2(j+13,y+13),Vector2(j+39,y+13),a,1.2)
	if _yer():
		draw_polygon(PackedVector2Array([Vector2(0,191),Vector2(426,191),Vector2(426,240),Vector2(0,240)]),PackedColorArray([g.darkened(0.25),g.darkened(0.25),g.darkened(0.8),g.darkened(0.8)]))
		for sira in 3:
			for i in 11:
				var x := i*48.0-fposmod(hiz*3.0+sira*24.0,48.0)
				CizHD.levha(self,Rect2(x+0.6,193.4+sira*16,46.8,14.8),g.lightened(0.20-sira*0.08),g.darkened(0.35+sira*0.12),1.6)
				CizHD.pul(self,Vector2(x+4,197+sira*16),0.8,a.darkened(0.2+sira*0.2))
				CizHD.pul(self,Vector2(x+44,197+sira*16),0.8,a.darkened(0.2+sira*0.2))
				if (i+sira)%3==0:
					for k in 5:
						draw_line(Vector2(x+16+k*3.4,204+sira*16),Vector2(x+20+k*3.4,197.5+sira*16),Color(0,0,0,0.32),1.0,true)
		if bolum==1:
			for i in 9:
				CizHD.pul(self,Vector2(i*56-fposmod(hiz*3.0,56.0),236),7.0,Color("6b7892"))
		CizHD.isik(self,Vector2(0,191.6),Vector2(426,191.6),a,1.0)
	if bolum==7 and durum==OYUN:
		for j in 15:
			var w := 27.0+posmod(j*7+t/4,11)
			var y := 24.0+j*12.0
			CizHD.cokgen(self,PackedVector2Array([Vector2(-4,y-2),Vector2(w*0.7,y-3),Vector2(w,y+4),Vector2(w*0.8,y+13),Vector2(-4,y+14)]),Color("9c4440"),Color("3b1420"),Color("160810"),0.8)
			CizHD.bulut(self,Vector2(w+4,y+5),9.0,Color(1.0,0.45,0.25,0.22))
	if durum==LISTE:
		draw_rect(Rect2(0,108,426,132),Color(0.03,0.05,0.10,0.88))
		CizHD.isik(self,Vector2(0,108),Vector2(426,108),a,0.8)
		for b in [SOL,SAG,TAKIM]:
			CizHD.levha(self,b,a.darkened(0.62),a.darkened(0.86),4.0,a.darkened(0.2),1.0)
		CizHD.bulut(self,Vector2(213,75),92.0,Color(a,0.20))
		draw_set_transform(Vector2(213,75),0.0,Vector2(2.6,2.6))
		_arac(a)
		draw_set_transform(Vector2.ZERO)
	else:
		for e in hedefler:
			var q: Vector2 = e[0]
			if e[4]:
				CizHD.levha(self,Rect2(q+Vector2(-9.5,-13),Vector2(19,27)),Color("6d7890"),Color("232b41"),2.0)
				for j in 3:
					var y := q.y-10.5+j*8
					CizHD.levha(self,Rect2(q.x-7.8,y,15.6,5.4),KIRMIZI.lightened(0.12),KIRMIZI.darkened(0.45),1.2)
					for k in 2:
						draw_colored_polygon(PackedVector2Array([Vector2(q.x-5+k*6,y+5),Vector2(q.x-2.4+k*6,y+0.5),Vector2(q.x+0.4+k*6,y+0.5),Vector2(q.x-2.2+k*6,y+5)]),Color("ffcb55"))
			else:
				for j in [-1,1]:
					var pr := q+Vector2(j*9.5,-6.5)
					CizHD.levha(self,Rect2(q.x+j*9.5-1.8,q.y-6,3.6,11),Color("7e8aa6"),Color("283148"),1.6)
					draw_line(pr-Vector2(6*absf(cos(t*0.9)),0),pr+Vector2(6*absf(cos(t*0.9)),0),Color(0.85,0.92,1.0,0.75),0.9,true)
				CizHD.levha(self,Rect2(q+Vector2(-9,-2.4),Vector2(18,4.4)),Color("56637f"),Color("202940"),1.6)
				CizHD.levha(self,Rect2(q+Vector2(-6.4,-6.4),Vector2(12.8,13)),KIRMIZI.darkened(0.12),KIRMIZI.darkened(0.68),4.4)
				CizHD.bulut(self,q,7.5,Color(1.0,0.75,0.35,0.6))
				CizHD.pul(self,q,2.9,Color("ffd070"))
		for m in mermi:
			if m[2]:
				CizHD.bulut(self,m[0],9.0,Color(KIRMIZI,0.55))
				CizHD.pul(self,m[0],3.6,Color("ff8a6a"))
			else:
				CizHD.isik(self,m[0]-m[1]*1.3,m[0],MUTLU,1.6)
		for z in parcacik:
			CizHD.bulut(self,z[0],4.6,Color(z[3],clampf(z[2]/9.0,0.0,1.0)))
			draw_circle(z[0],0.9,Color(1,1,1,clampf(z[2]/9.0,0.0,1.0)),true,-1.0,true)
		draw_set_transform(p)
		_arac(a)
		if kalkan>0 or koruma>0:
			var kr := MUTLU if kalkan>0 else KIRMIZI
			CizHD.bulut(self,Vector2.ZERO,30.0,Color(kr,0.20))
			draw_arc(Vector2.ZERO,22,0,TAU,48,kr,1.4,true)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(0,0,426,25),Color(0.03,0.05,0.10,0.86))
		for j in 5:
			CizHD.levha(self,Rect2(205+13*j,7,11,9),(MUTLU if j<can else g).lightened(0.2),(MUTLU if j<can else g).darkened(0.45),2.0)
		draw_line(Vector2(205,19.2),Vector2(268,19.2),Color(0.3,0.4,0.6,0.4),1.4,true)
		draw_line(Vector2(205,19.2),Vector2(205+63*(1-atil/168.0),19.2),Color("6da6eb"),1.4,true)
		draw_line(Vector2(0,25),Vector2(426,25),Color(a,0.25),1.6,true)
		CizHD.isik(self,Vector2(0,25),Vector2(426.0*ilerleme/MESAFE[bolum],25),a,1.2)
		if durum!=OYUN:
			draw_rect(Rect2(0,0,426,240),Color(0.02,0.04,0.10,0.82))
	if durum!=OYUN:
		for b in [GERI,OYNA,ILERI]:
			if b==ILERI and durum not in [LISTE,ZAFER]:
				continue
			CizHD.levha(self,b,a.darkened(0.38 if b==OYNA else 0.66),a.darkened(0.72 if b==OYNA else 0.88),4.0,a if b==OYNA else a.darkened(0.3),1.0)


func _draw() -> void:
	if Ayar.evren==64 and _fon!=null:
		_hd_ciz()
		return
	var a := Color(RENK[bolum])
	var g := Color(GOK[bolum])
	_kutu(0,0,426,240,C)
	for r in 12:
		_kutu(0,r*20,426,20,C.lerp(g,r*0.086))
	if bolum in [2,3,6]:
		for i in 54:
			var x := posmod(i*73-(0 if bolum==2 else t/(1+i%3)),426)
			var y := posmod(i*53+(t/2 if bolum==2 else (-t/3 if bolum==3 else 0)),231)
			_kutu(x,y,1+i%2,1,a.darkened(0.35))
		if bolum==2:
			for j in [0,372]:
				_kutu(j,0,54,240,C)
				for i in 9:
					var y := posmod(t*2+i*32,288)-32
					_kutu(j+4,y,46,23,g)
					_kutu(j+4,y+21,46,2,a.darkened(0.5))
	else:
		draw_circle(Vector2(324,73),29,g.lightened(0.17))
		for i in 17:
			var x := i*30-(t/3)%30-30
			var y := 85+posmod((i+t/90)*31,53)
			_kutu(x,y,29,240-y,g.darkened(0.44))
			for j in 3:
				_kutu(x+5+j*6,y+8,3,2,a.darkened(0.45))
	if _yer():
		_kutu(0,191,426,49,C)
		for i in 10:
			var x := i*56-posmod(t*3,56)
			_kutu(x,191,56,2,a)
			_kutu(x+2,195,53,7,g)
			if bolum==1:
				_kutu(x+2,203,53,27,g.darkened(0.34))
				_kutu(x+6,208,19,11,a.darkened(0.68))
				_kutu(x+28,208,19,11,a.darkened(0.68))
			else:
				_kutu(x,215,21,3,g.lightened(0.24))
	if bolum==7 and durum==OYUN:
		for j in 14:
			_kutu(0,26+12*j,26+posmod(j*7+t/4,11),11,Color("88373a"))
			_kutu(26+posmod(j*7+t/4,11),26+12*j,3,11,a)
	if durum==LISTE:
		_kutu(0,108,426,132,C)
		for b in [SOL,SAG,TAKIM]:
			draw_rect(b,a.darkened(0.77))
			draw_rect(b,a.darkened(0.35),false,1)
		draw_set_transform(Vector2(213,75),0.0,Vector2(2.6,2.6))
		_arac(a)
		draw_set_transform(Vector2.ZERO)
	else:
		for e in hedefler:
			var q: Vector2 = e[0]
			draw_set_transform(q.round())
			if e[4]:
				_kutu(-9,-13,18,27,C)
				for j in 3:
					_kutu(-8,-11+j*8,16,5,KIRMIZI)
					_kutu(-4,-11+j*8,6,5,Color("ffcb55"))
			else:
				_kutu(-11,-4,22,9,C)
				_kutu(-6,-7,12,14,KIRMIZI.darkened(0.36))
				_kutu(-5,-5,10,5,KIRMIZI)
				_kutu(-3,-3,6,3,Color("ffe18e"))
				for j in [-1,1]:
					_kutu(j*9-2,-7,4,13,KIRMIZI)
			draw_set_transform(Vector2.ZERO)
		for m in mermi:
			if m[2]:
				draw_circle(m[0],4,KIRMIZI)
				draw_circle(m[0],2,Color("ffeeb4"))
			else:
				draw_line(m[0]-m[1],m[0],MUTLU,2)
		for z in parcacik:
			draw_rect(Rect2(z[0],Vector2(2,2)),z[3])
		draw_set_transform(p.round())
		_arac(a)
		if kalkan>0 or koruma>0:
			draw_arc(Vector2.ZERO,22,0,TAU,24,MUTLU if kalkan>0 else KIRMIZI,1.5)
		draw_set_transform(Vector2.ZERO)
		_kutu(0,0,426,26,C)
		for j in 5:
			_kutu(205+13*j,7,11,9,MUTLU if j<can else g)
		_kutu(205,18,63*(1-atil/168.0),2,Color("6da6eb"))
		_kutu(0,24,426.0*ilerleme/MESAFE[bolum],2,a)
		if durum!=OYUN:
			_kutu(0,0,426,240,Color(0.02,0.04,0.10,0.85))
	if durum!=OYUN:
		for b in [GERI,OYNA,ILERI]:
			if b==ILERI and durum not in [LISTE,ZAFER]:
				continue
			draw_rect(b,a.darkened(0.59 if b==OYNA else 0.81))
			draw_rect(b,a,false,1)

# HD atlası: motosiklet, tren muhafızı, jetpack, denizaltı, helikopter,
# mekanik zırh, yörünge avcısı. Kaçışta motosiklet hasarlı egzozla döner.
const KES_HD := [
	Rect2(2200,54,766,562),Rect2(212,710,670,580),Rect2(1362,674,298,580),
	Rect2(2150,708,816,554),Rect2(10,1414,1070,492),Rect2(1166,1302,820,658),
	Rect2(2092,1378,966,578),Rect2(2200,54,766,562)]
const KASA_HD := [
	Rect2(-18,-15,36,27),Rect2(-17,-18,34,30),Rect2(-8,-16,16,31),
	Rect2(-18,-12,36,24),Rect2(-24,-10,45,21),Rect2(-18,-18,37,30),
	Rect2(-20,-12,40,24),Rect2(-18,-15,36,27)]

func _hd_arac(u: Vector2) -> void:
	var hedef: Rect2 = KASA_HD[bolum]
	var hareket := durum==OYUN and not Erisim.sakin()
	var faz := t if hareket else 0
	if bolum in [1,5] and hareket and absf(v.x)>0.5:
		hedef.position.y -= absf(sin(faz*0.23))*0.86
	if bolum==2:
		for j in [-1,1]:
			var konum := Vector2(j*3-2,3)
			draw_rect(Rect2(konum,Vector2(3,9+faz%4)),Color("f46c32"))
			draw_rect(Rect2(konum,Vector2(2,6+faz%4)),Color("ffda61"))
	elif bolum==6:
		for j in [-1,1]:
			var uzun := 6+faz%4
			draw_rect(Rect2(-17-uzun,j*3-1,uzun,2),Color("9561ef"))
			draw_rect(Rect2(-17-uzun*0.5,j*3,uzun*0.5,1),Color("caf9ff"))
	elif bolum==3 and hareket:
		for i in 3:
			var yas := (faz+i*7)%21
			draw_circle(Vector2(-18-yas*0.5,-yas*0.24),1.1,Color(0.5,0.9,1,1.0-yas/21.0))
	draw_texture_rect_region(_atlas06(),hedef,KES_HD[bolum])
	if bolum in [0,7]:
		for x in [-11.4,11.0]:
			var merkez := Vector2(x,5.7)
			for j in 3:
				var aci := faz*0.32+j*TAU/3
				draw_line(merkez,merkez+Vector2.from_angle(aci)*2.5,Color("cbd5ed9c"),0.55)
		if bolum==7:
			draw_line(Vector2(-17,-2),Vector2(-20-faz%3,-2),Color("ff9961"),1.0)
	elif bolum==4:
		var r := 8.0+absf(cos(faz*0.38))*14.0
		draw_line(Vector2(5-r,-8),Vector2(5+r,-8),Color("bbcfd6"),1.2)
		draw_line(Vector2(-16,-8),Vector2(26,-8),Color("aac3d34f"),2.2)
	if iki or bolum==2:
		draw_line(u*5,u*15,C,3.6)
		draw_line(u*6,u*16,Color("93b6c9"),1.8)
	if bekle>=6 and not Erisim.sakin():
		draw_circle(u*17,1.8,MUTLU)


func _arac(a: Color) -> void:
	var sa := Color("607091")
	var cam := Color("87f7ff")
	var u := Vector2.UP if bolum==2 else Vector2.RIGHT
	if durum!=LISTE:
		u = yon
	if Ayar.evren==64:
		_hd_arac(u)
		return
	if bolum in [0,7]:
		for j in [-10,10]:
			draw_circle(Vector2(j,5),6,C)
			draw_circle(Vector2(j,5),3,sa)
			_kutu(j-1,4,2,2,BEYAZ)
		_kutu(-15,-4,26,6,a)
		_kutu(-10,0,16,4,a.darkened(0.45))
		_kutu(7,-7,10,6,a)
		_kutu(14,-6,3,3,cam)
		_kutu(-6,-10,8,9,sa)
		_kutu(-2,-15,8,7,C)
		_kutu(1,-13,5,3,cam)
		_kutu(-18,0,7,2,sa)
	elif bolum in [1,2,5]:
		var faz := int(sin(t*0.23)*3.0) if bolum!=2 and absf(v.x)>0.1 else 0
		for j in [-1,1]:
			_kutu(j*5-3,1,6,8,sa)
			_kutu(j*(5+faz)-3,7,8,4,a)
			_kutu(j*10-4,-9,7,10,a)
			if bolum==2:
				_kutu(j*10-2,2,3,8+t%3,Color("ffba55"))
		_kutu(-7,-10,14,14,a.darkened(0.25))
		_kutu(-5,-15,10,9,C)
		_kutu(-2,-13,7,3,cam)
		_kutu(-5,-5,9,3,a)
	elif bolum==6:
		for j in [-1,1]:
			_kutu(-13,j*8-2,10,4,a)
			_kutu(-7,j*5-2,15,4,sa)
			_kutu(-17,j*8-1,3+t%3,2,cam)
		_kutu(-10,-3,26,6,a)
		_kutu(2,-4,8,4,cam)
	else:
		_kutu(-21,-3,18,5,a.darkened(0.24))
		_kutu(-22,-7,4,14,sa)
		_kutu(-11,-6,23,13,a)
		_kutu(-7,-8,15,17,a)
		_kutu(3,-5,9,6,cam)
		_kutu(-9,3,18,2,a.darkened(0.4))
		if bolum==4:
			_kutu(-3,-13,3,6,sa)
			var largo := 10+absi(9-t%18)
			_kutu(-largo,-13,2*largo,2,BEYAZ)
			_kutu(-10,10,23,2,sa)
		else:
			_kutu(-5,-14,3,7,sa)
			_kutu(-5,-14,7,3,cam)
			for i in 3:
				_kutu(-25-i*4,2-i*2,2,2,cam)
	draw_line(u*6,u*16,C,5.0)
	draw_line(u*6,u*16,sa,3.0)
	if bekle>=6 and not Erisim.sakin():
		draw_rect(Rect2((u*17).round()-Vector2(1,1),Vector2(3,3)),MUTLU)

static var _doku06: Texture2D

static func _atlas06() -> Texture2D:
	if not _doku06:
		_doku06 = load("res://assets/hd/arac06.png")
	return _doku06
