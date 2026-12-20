## Cihaz içi günlük görev. Oyuncu numarası çevrimiçi kimlik değildir.
## 00:00 UTC'de yenilenir. Koşu sırasında tarih değişirse başladığı gün sayılır.
extends Node2D
signal ayril(g: Dictionary)
const DOSYA := "user://gunluk1160.json"
const SOL := Rect2(9,28,48,34)
const SAG := Rect2(369,28,48,34)
const GERI := Rect2(9,193,77,38)
const KIM := Rect2(93,193,122,38)
const OYNA := Rect2(222,193,195,38)
const MAVI := Color("77e6ec")
const SARI := Color("ffbf63")
const GRI := Color("abbeda")
static var son_kisi := 1
static var son_tip := 0
var tip := 0
var kisi := 1
var g := {}
var kutu: Array[Yazi] = []
var veri := {}
var zaman := 0

static func _d(tr: String,en: String) -> String:
	return en if Dil.ingilizce() else tr

static func bugun() -> int:
	return floori(Time.get_unix_time_from_system()/86400.0)

static func _ad(no: int) -> String:
	var id := Gorunum.secili(no)
	for kayit in Gorunum.LISTE:
		if kayit.id==id:
			return Dil.cevir(kayit.ad)
	return id

static func gorev(tur: int, oyuncu: int, gun: int) -> Dictionary:
	var h := 64+posmod(gun*7,28)
	var silah: String = ["Y","L","R"][posmod(gun+tur,3)]
	var derece := 1+posmod(gun/3+tur,3)
	var adlar := [_d("SINIR SÜRATİ","BORDER DASH"),_d("ZIRH AVCISI","TANK HUNTER"),_d("SESSİZ ADIM","SILENT STEP")]
	var tanim := _d("%d. sütuna ulaş.","Reach column %d.")%h
	var m := {"id":"yerel_%d_%d"%[gun,tur],"ad":adlar[tur],"bolum":1,"bas":0,"hedef":h,
		"sure":[34,50,78],"silah":silah,"seviye":derece,"yerel_gun":gun,"tip":tur,
		"kisi":oyuncu,"oyuncular":Ayar.oyuncu_sayisi,"zorluk":Ayar.zorluk,
		"takim":Gorunum.secili(1),"ad1":_ad(1)}
	if Ayar.oyuncu_sayisi==2:
		m.takim += "+"+Gorunum.secili(2)
		m.ad1 += " + "+_ad(2)
	if tur==1:
		m.bas = "patron"
		m.hedef = "patron"
		m.sure = [30,60,140]
		tanim = _d("Zehir Tankı'nı yok et.","Destroy the Poison Tank.")
	elif tur==2:
		m.erase("silah")
		m.erase("seviye")
		m.atessiz = true
		m.hedef = 43+posmod(gun*11,19)
		m.sure = [24,42,74]
		tanim = _d("Ateş etmeden %d. sütuna ulaş.","Reach column %d without firing.")%m.hedef
	if tur!=2:
		var isim := _d("YAYILIM","SPREAD") if silah=="Y" else (_d("LAZER","LASER") if silah=="L" else _d("ROKET","ROCKET"))
		tanim += "   •   %s %d"%[isim,derece]
	m.aciklama = tanim
	return m

static func _oku() -> Dictionary:
	var ham = Kayit.json_yukle(DOSYA)
	if ham is Dictionary and ham.get("liste") is Array:
		return ham
	return {"kayit_surumu":Kayit.SURUM,"liste":[]}

static func _grup(m: Dictionary) -> String:
	return "%s_%d_%d"%[m.id,m.oyuncular,m.zorluk]

static func sirala(veri_: Dictionary,m: Dictionary) -> Array:
	var a := []
	for satir in veri_.get("liste",[]):
		if satir is Dictionary and satir.get("grup")==_grup(m) and satir.has_all(["puan","kare","kisi","takim","ad"]):
			a.append(satir)
	a.sort_custom(func(x,y):
		if x.puan!=y.puan:
			return x.puan>y.puan
		if x.kare!=y.kare:
			return x.kare<y.kare
		return str(x.kisi)+str(x.takim)<str(y.kisi)+str(y.takim))
	return a

static func ekle(v: Dictionary,m: Dictionary,kare: int,skor: int,hasar: int) -> Dictionary:
	var puan := maxi(0,skor)+maxi(0,int(m.sure[2])*60-kare)*2+maxi(0,3-hasar)*500
	var onceki := -1
	var sonuclar := []
	for s in v.get("liste",[]):
		if not s is Dictionary or int(s.get("gun",0))<int(m.yerel_gun)-29:
			continue
		if s.get("grup")==_grup(m) and s.get("kisi")==m.kisi and s.get("takim")==m.takim:
			onceki = int(s.get("puan",0))
			if puan>onceki or (puan==onceki and kare<int(s.get("kare",0))):
				continue
		sonuclar.append(s)
	var degisti := true
	for s in sonuclar:
		if s.get("grup")==_grup(m) and s.get("kisi")==m.kisi and s.get("takim")==m.takim:
			degisti = false
			break
	if degisti:
		sonuclar.append({"grup":_grup(m),"gun":m.yerel_gun,"kisi":m.kisi,"takim":m.takim,
			"ad":m.ad1,"puan":puan,"kare":kare})
	v.liste = sonuclar
	var sira := 0
	for s in sirala(v,m):
		sira += 1
		if s.kisi==m.kisi and s.takim==m.takim:
			break
	return {"sira":sira,"puan":puan,"en_iyi":maxi(onceki,puan),"yeni":degisti}

static func kaydet(m: Dictionary,kare: int,skor: int,hasar: int) -> String:
	var v := _oku()
	var r := ekle(v,m,kare,skor,hasar)
	var kayit := not Kayit.yazma_kapali() and Kayit.json_kaydet(DOSYA,v)
	if not kayit:
		return "%d • "%r.puan+_d("KAYDEDİLMEDİ","NOT SAVED")
	return _d("PUAN %d  •  EN İYİ %d  •  YEREL #%d","SCORE %d  •  BEST %d  •  LOCAL #%d")%[r.puan,r.en_iyi,r.sira]

func _ready() -> void:
	z_index = 12
	veri = _oku()
	kisi = son_kisi
	tip = son_tip
	for i in 28:
		var a := Yazi.new()
		a.hiza = Yazi.Hiza.ORTA
		add_child(a)
		kutu.append(a)
	_yenile()

func _y(i: int,t: String,x: int,y: int,c := Color.WHITE,w := 410) -> void:
	var a := kutu[i]
	a.show()
	a.text = t
	a.color = c
	a.position = Vector2(x,y)
	var oran := minf(1.0,float(w)/maxi(1,Yazi.width_of(a.text)))
	a.scale = Vector2(oran,oran)

func _yenile() -> void:
	g = gorev(tip,kisi,bugun())
	son_kisi = kisi
	son_tip = tip
	for a in kutu:
		a.hide()
	_y(0,_d("GÜNLÜK GÖREVLER","DAILY MISSIONS"),76,9,MAVI,135)
	_y(1,Time.get_date_string_from_unix_time(g.yerel_gun*86400)+" UTC",348,9,GRI,135)
	_y(2,"<",33,40,MAVI)
	_y(3,"%d / 3   •   %s   •   %d SN"%[tip+1,g.ad,g.sure[2]] if not Dil.ingilizce() else "%d / 3   •   %s   •   %d S"%[tip+1,g.ad,g.sure[2]],213,34,SARI,291)
	_y(4,g.aciklama,213,49,Color.WHITE,298)
	_y(5,">",393,40,MAVI)
	_y(6,_d("BU CİHAZ","THIS DEVICE")+"   •   "+str(g.oyuncular)+"P   •   "+Dil.cevir(Ayar.ad()),213,71,MAVI)
	var a := sirala(veri,g)
	var rekor := 0
	for i in a.size():
		var s: Dictionary = a[i]
		var ben: bool = s.kisi==kisi and s.takim==g.takim
		if ben:
			rekor = int(s.puan)
		if i>=5:
			continue
		var c := SARI if ben else GRI
		var y := 90+15*i
		_y(7+i*3,"%02d  P%d"%[i+1,s.kisi],41,y,c)
		_y(8+i*3,s.ad,170,y,c,188)
		_y(9+i*3,"%06d    %s"%[s.puan,Meydan.sure_yazi(s.kare)],342,y,c,128)
	if a.is_empty():
		_y(7,_d("İlk dereceyi sen kaydet.","Set the first score."),213,108)
		_y(8,_d("Puan = oyun + süre + az hasar bonusu","Score = game + time + low damage bonus"),213,132,GRI)
	_y(23,"%s  •  %s  %06d"%[g.ad1,_d("KİŞİSEL","PERSONAL"),rekor],213,171,SARI)
	_y(24,_d("GERİ","BACK"),48,207)
	_y(25,_d("OYUNCU %d","PLAYER %d")%kisi,154,207,MAVI)
	_y(26,_d("GÖREVE BAŞLA","START MISSION"),319,207)
	queue_redraw()

func _physics_process(_dt: float) -> void:
	zaman+=1
	if zaman%60==0 and bugun()!=g.yerel_gun:
		_yenile()

func tus(b: int) -> void:
	if b&(Girdi.ATES|Girdi.SELECT):
		ayril.emit({})
	elif b&(Girdi.ZIPLA|Girdi.START):
		if bugun()!=g.yerel_gun:
			_yenile()
			return
		ayril.emit(g)
	elif b&(Girdi.YUKARI|Girdi.ASAGI|Girdi.SOL|Girdi.SAG):
		if b&(Girdi.SOL|Girdi.SAG):
			tip = posmod(tip+(1 if b&Girdi.SAG else -1),3)
		else:
			kisi = wrapi(kisi+(1 if b&Girdi.ASAGI else -1),1,5)
		Ses.play("menu")
		_yenile()

func tikla(p: Vector2) -> void:
	if GERI.has_point(p):
		tus(Girdi.SELECT)
	elif OYNA.has_point(p):
		tus(Girdi.START)
	elif KIM.has_point(p):
		tus(Girdi.ASAGI)
	elif SOL.has_point(p) or SAG.has_point(p):
		tus(Girdi.SOL if SOL.has_point(p) else Girdi.SAG)

func _draw() -> void:
	draw_rect(Rect2(0,0,426,240),Color("091323"))
	for i in 5:
		draw_rect(Rect2(10,87+i*15,406,14),Color("192d46") if i%2==0 else Color("12233a"))
	for r in [SOL,SAG,GERI,KIM,OYNA]:
		draw_rect(r,Color("9e3229") if r==OYNA else Color("17304a"))
		draw_rect(r,SARI if r==OYNA else Color("3c6b81"),false,1)
