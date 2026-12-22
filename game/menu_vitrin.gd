## Menüdeki levha ile başlık düğmeleri aynı seçim kaynağını kullanır.
extends Node2D
const AC := Color("74edd7")
const SARI := Color("ffd38a")
const KOYU := Color("090f20e8")
const FOTO := {
	"atlas":"karakol_safak","gunluk":"asansor_kalkis","arcade":"ikili","konvoy":"tren_kacis",
	"meydan":"rafineri_yangin","hat":"kalinti_kesif","tur":"kovan_zihin_yuz",
	"savun":"giris_ordu","magaza":"fabrika_enkaz","tekvurus":"lab_enkaz",
	"zorluk":"buzul_verici","testbotu":"general_koltuk","geri":"giris_gece"}
var ana := false
var saat := 0
var kayit := ""
var resim: Texture2D
var satir: Array[Yazi] = []
var acik := 1
var toplam := 1
var sira := 0

func _ready() -> void:
	for i in 3:
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		add_child(y)
		satir.append(y)

func _y(i: int, s: String, x: int, y: int, c: Color, genis: int) -> void:
	var r: Yazi = satir[i]
	r.text = s
	r.position = Vector2(x,y)
	r.color = c
	var olcek := minf(1.0,float(genis)/maxi(1,Yazi.width_of(r.text)))
	r.scale = Vector2(olcek,olcek)

func sec(id: String, ad: String, s: int, kac: int) -> void:
	if kayit==id:
		return
	kayit = id
	sira = s
	toplam = kac
	saat = 0
	if ana:
		_y(0,"MAP" if Dil.ingilizce() else "HARİTA",35,7,AC,62)
		_y(1,"%02d / 21"%acik,35,68,SARI,62)
		_y(2,"ACT I" if acik<=11 else "ACT II",35,87,Color.WHITE,62)
		if not Dil.ingilizce():
			_y(2,"PERDE I" if acik<=11 else "PERDE II",35,87,Color.WHITE,62)
	else:
		resim = preload("res://game/sahne/portre13.gd").panel_doku("res://assets/hikaye/k_%s.png"%str(FOTO.get(id,"yorunge")))
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if resim is ImageTexture else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		_y(0,"%02d / %02d"%[sira+1,toplam],61,8,AC,110)
		_y(1,ad,61,147,SARI,111)
		_y(2,"THREE WORLDS" if Dil.ingilizce() else "ÜÇ EVREN",61,171,Color.WHITE,111)
	queue_redraw()

func _physics_process(_dt: float) -> void:
	if not Erisim.sakin():
		saat += 1
		if saat%3==0:
			queue_redraw()

func _draw() -> void:
	if ana:
		draw_rect(Rect2(0,0,70,105),KOYU)
		draw_rect(Rect2(0,0,70,105),Color("356179"),false,1)
		var p := Vector2(35,43)
		for i in [10,19]:
			draw_arc(p,i,0,TAU,28,Color("295065"),1)
		var u := Vector2.from_angle(saat*0.026)
		draw_line(p,p+u*19,AC,1.0)
		for i in 5:
			var q := p+Vector2.from_angle(0.21+i*3.97)*(5+i*3)
			draw_rect(Rect2(q.round()-Vector2.ONE,Vector2(2,2)),SARI)
		for i in 21:
			draw_rect(Rect2(4+i*3,81,2,2),AC if i<acik else Color("334558"))
	elif resim!=null:
		draw_rect(Rect2(0,0,122,195),KOYU)
		var size := resim.get_size()
		var lado := minf(size.x,size.y)
		var devir := 0.5-0.23*cos(saat*0.024)
		var kes := Rect2((size.x-lado)*devir,(size.y-lado)*0.5,lado,lado)
		draw_texture_rect_region(resim,Rect2(3,23,116,116),kes)
		draw_rect(Rect2(3,23,116,116),Color("456579"),false,1)
		for i in toplam:
			draw_rect(Rect2(5+floorf(i*112.0/toplam),163,maxf(1,floorf(112.0/toplam)-1),2),AC if i==sira else Color("334558"))
