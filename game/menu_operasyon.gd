## İki perde ortak ilerlemeyi gösterir. Kilitler yalnızca ana kayıt tarafından açılır.
extends Node2D
signal kapat(secili: int)
const RENK := Color("68e7d5")
const SARI := Color("ffc770")
const GRI := Color("a5b3c8")
const KOYU := Color("090f20")
const GERI := Rect2(9,194,74,37)
const SOL := Rect2(89,194,52,37)
const SAG := Rect2(285,194,52,37)
const SEC := Rect2(147,194,132,37)
const PERDE := Rect2(343,194,74,37)
const KUTU := Rect2(8,29,285,160)
var n := 1
var acik := 1
var saat := 0
var belge: Texture2D
var mini: Texture2D
var metin: Array[Yazi] = []
var evre := 1

func _ready() -> void:
	z_index = 12
	for i in 14:
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		add_child(y)
		metin.append(y)
	_sec(n)

func _d(tr: String, en: String) -> String:
	return en if Dil.ingilizce() else tr

func _y(i: int,s: String,x: int,y: int,ton := Color.WHITE,gen := 109) -> void:
	var a: Yazi = metin[i]
	a.text = s
	a.position = Vector2(x,y)
	a.color = ton
	var oran := minf(1.0,float(gen)/maxi(1,Yazi.width_of(a.text)))
	a.scale = Vector2(oran,oran)

func _sec(h: int) -> void:
	n = wrapi(h,1,22)
	saat = 0
	evre = 1 if n<=11 else 2
	belge = load(HaritaEkrani.HARITA_A1 if evre==1 else "res://assets/hikaye/harita.png")
	var brifing := Hikaye.brifing(n)
	if not brifing.is_empty():
		var yol := "res://assets/hikaye/k_%s.png"%str(brifing[0].resim)
		if Dil.ingilizce() and ResourceLoader.exists(yol.replace(".png","_en.png")):
			yol = yol.replace(".png","_en.png")
		mini = load(yol) if ResourceLoader.exists(yol) else belge
	else:
		mini = belge
	var renk := RENK if n<=acik else GRI
	var iz := 64
	if Ayar.evren_modu!=0:
		iz = Ayar.evren_modu
	_y(0,_d("OPERASYON HARİTASI","OPERATION MAP"),81,9,RENK,148)
	_y(1,(_d("I • DEMİR ZİHİN","I • IRON MIND") if evre==1 else _d("II • İSTİLA","II • INVASION")),219,9,SARI,140)
	_y(2,"%02d / 21  •  %s"%[n,"HD" if iz==64 else "%d BIT"%iz],358,9,renk)
	_y(3,Hikaye.bolum_adi(n),358,104,SARI)
	_y(4,_d("EN İYİ NOT","BEST RANK"),358,128,GRI)
	_y(5,str(Ayar.dereceler.get(n,"-")),358,143,SARI)
	_y(6,_d("AÇIK","OPEN") if n<=acik else _d("KİLİTLİ","LOCKED"),358,169,renk)
	_y(7,_d("GERİ","BACK"),46,208)
	_y(8,"<",115,208)
	_y(9,_d("HAZIRLIĞA GEÇ","PREPARE") if n<=acik else _d("KİLİTLİ","LOCKED"),213,208,renk)
	_y(10,">",311,208)
	_y(11,_d("PERDE","ACT")+(" II" if evre==1 else " I"),380,208,SARI)
	queue_redraw()

func _nokta(i: int) -> Vector2:
	var kaynak: Vector2 = HaritaEkrani.yer_tablosu(evre==1)[i]
	return (KUTU.position+kaynak*KUTU.size/Vector2(426,240)).round()

func _onay() -> void:
	if n>acik:
		Ses.play("hit")
		return
	Ses.play("menu")
	kapat.emit(n-1)

func _gec(h: int) -> void:
	Ses.play("menu")
	_sec(h)

func _degistir() -> void:
	_gec(12 if evre==1 else 1)

func tus(b: int) -> void:
	if b&(Girdi.ATES|Girdi.SELECT):
		kapat.emit(-1)
	elif b&(Girdi.ZIPLA|Girdi.START):
		_onay()
	elif b&(Girdi.YUKARI|Girdi.ASAGI):
		_degistir()
	elif b&(Girdi.SOL|Girdi.SAG):
		_gec(n+(-1 if b&Girdi.SOL else 1))

func tikla(p: Vector2) -> void:
	if GERI.has_point(p):
		kapat.emit(-1)
	elif SEC.has_point(p):
		_onay()
	elif SOL.has_point(p) or SAG.has_point(p):
		_gec(n+(-1 if SOL.has_point(p) else 1))
	elif PERDE.has_point(p):
		_degistir()
	elif KUTU.has_point(p):
		var en := 18.0
		var hedef := 0
		for i in range(1 if evre==1 else 12,12 if evre==1 else 22):
			var mesafe := _nokta(i).distance_to(p)
			if mesafe<en:
				en = mesafe
				hedef = i
		if hedef!=0:
			_gec(hedef)

func _physics_process(_delta: float) -> void:
	if not Erisim.sakin():
		saat += 1
		if saat%3==0:
			queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,426,240),KOYU)
	draw_texture_rect(belge,KUTU,false,Color(0.68,0.74,0.88))
	draw_rect(KUTU,Color("456579"),false,1)
	draw_rect(Rect2(300,29,117,160),Color("162439"))
	draw_texture_rect(mini,Rect2(303,32,111,63),false,Color.WHITE if n<=acik else Color(0.43,0.50,0.6))
	for i in range(1 if evre==1 else 12,12 if evre==1 else 22):
		var q := _nokta(i)
		if i!=1 and i!=12:
			var u := _nokta(i-1)
			draw_line(u,q,KOYU,3.0)
			draw_dashed_line(u,q,RENK if i<=acik else GRI,1.0,3.0)
	for i in range(1 if evre==1 else 12,12 if evre==1 else 22):
		var q := _nokta(i)
		draw_circle(q,4,KOYU)
		draw_circle(q,2.5,RENK if i<=acik else GRI)
		if Ayar.dereceler.has(i):
			draw_rect(Rect2(q-Vector2.ONE,Vector2(2,2)),SARI)
	var r := _nokta(n)
	draw_arc(r,7+sin(saat*0.09)*1.3,0,TAU,24,SARI,1.5)
	for b in [GERI,SOL,SAG,SEC,PERDE]:
		var c := RENK if b==SEC and n<=acik else Color("456579")
		draw_rect(b,c.darkened(0.78))
		draw_rect(b,c,false,1)
