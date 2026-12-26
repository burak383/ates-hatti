## Üç yan bölüm ve üst yoldaki üç çağ kilidi. Kalıcı sahne veya ana harita
## değiştirilmez. Harita, oyunun bölüm editörüyle aynı karo motorunda kurulur.
extends Node2D

const HATLAR := [
	{"id":"hat1","ad":"SİS KÖPRÜSÜ","en":"FOG BRIDGE","tema":"gunbatimi","muzik":"bolum1",
	 "silah":"Y","sure":[18,28,65],
	 "iskele":[[12,10,6],[19,8,13],[34,7,6],[43,8,5],[49,10,6],[56,8,10],[69,9,8],[79,10,5],[85,8,12],[103,10,5]],
	 "alan":[[9,11,"b"],[13,11,"R"],[20,11,"i"],[25,11,"N"],[34,11,"c"],[37,11,"J"],[40,5,"2"],[47,11,"G"],[55,11,"b"],[61,11,"R"],[72,8,"N"],[79,11,"R"],[87,11,"f"],[91,11,"J"],[97,11,"i"],[101,11,"N"],[105,9,"U"],[110,11,"J"],[115,11,"b"]]},
	{"id":"hat2","ad":"BUZ DAMARI","en":"ICE VEIN","tema":"buzul","muzik":"bolum5",
	 "silah":"L","sure":[19,31,75],
	 "iskele":[[9,10,5],[16,9,5],[23,8,9],[36,10,4],[40,8,6],[50,9,5],[57,8,12],[71,7,4],[76,9,5],[82,10,4],[87,8,9],[104,9,7]],
	 "alan":[[14,11,"J"],[20,8,"N"],[29,11,"R"],[37,11,"B"],[42,6,"3"],[47,11,"R"],[56,11,"N"],[68,11,"G"],[73,6,"J"],[82,11,"N"],[92,11,"J"],[100,11,"N"],[106,8,"U"],[112,11,"B"]]},
	{"id":"hat3","ad":"TERS AKIM","en":"COUNTERFLOW","tema":"neon","muzik":"bolum4",
	 "silah":"R","sure":[21,33,85],
	 "iskele":[[11,10,6],[18,8,4],[24,8,9],[34,10,6],[43,8,4],[50,10,4],[56,8,9],[69,9,7],[78,10,5],[85,8,11],[99,9,5],[110,9,6]],
	 "alan":[[15,11,"R"],[20,7,"N"],[26,11,"R"],[36,11,"G"],[44,7,"J"],[49,11,"N"],[52,6,"9"],[60,11,"J"],[69,11,"B"],[72,6,"U"],[78,11,"G"],[87,11,"N"],[96,11,"J"],[101,8,"N"],[107,11,"G"],[113,8,"U"],[116,11,"J"]]}
]
const KILIT := [Vector2(440,112),Vector2(968,112),Vector2(1464,112)]
const RENK := [Color("65dfff"),Color("ffbc58"),Color("b68bff")]
const KENAR := Color("16142e")
var d
var say := 0
var etiket: Array = []


static func gorev(i:int) -> Dictionary:
	var h: Dictionary = HATLAR[i]
	return {"id":h.id,"hat":i,"ad":Dil.iki(h.ad, h.en),"silah":h.silah,"seviye":2,
			"bolum":1,"bas":0,"hedef":120,"sure":h.sure}


static func acik(i:int) -> bool:
	return i==0 or Ayar.madalyalar.has(HATLAR[i-1].id)


static func bilgi(i:int) -> String:
	var g := gorev(i)
	if not acik(i):
		return g.ad+"\n"+(Dil.cevir("Önce %s hattını bitir.") % gorev(i-1).ad)
	var zaman := ""
	if Ayar.madalyalar.has(g.id):
		zaman = "   "+Meydan.sure_yazi(Ayar.madalyalar[g.id].sure)
	return g.ad+zaman+"\n"+Dil.cevir("Alt yoldan koş veya kestirme için üstteki üç işareti sırayla geç.")


# Arka plan, dekor ve çarpışma aynı tanımdan üretilir. Eni 27 olan
# boş düzen aynı zamanda Son Mevzi'nin sabit kameralı arenasıdır.
static func zemin(tema:String, muzik:String, ad:String, en:int, iskele:Array, alan:Array, iklim:int) -> Node2D:
	var b := BolumYapici.new()
	b.tema = BolumYapici.TEMALAR[tema]
	b.info = {"ad":ad,"tema":tema,"muzik":muzik,"dusman":BolumYapici.DUSMAN}
	b.tiles = JSON.parse_string(FileAccess.get_file_as_string(b.tema.json))
	b.w = en
	b.h = 15
	for y in b.h:
		b.zemin.append(("." if y<12 else ("%" if tema=="neon" else "#")).repeat(en))
	b.zemin[11][4] = "*"
	for p in iskele:
		for x in range(p[0],p[0]+p[2]):
			b.zemin[p[1]][x] = "="
	for p in alan:
		b.zemin[p[1]][p[0]] = p[2]
	match iklim:
		0:
			for bas in [31,65,100]:
				for x in range(bas,bas+3):
					b.zemin[12][x] = "~"
					b.zemin[13][x] = "w"
		1:
			b.info.hava = "kar"
			for bas in [21,43,75,98]:
				for x in range(bas,bas+8):
					b.zemin[12][x] = "_"
		2:
			for bas in [30,52,76,98]:
				for x in range(bas,bas+6):
					b.zemin[12][x] = "<"
	var sonuc := b._make_scene("YanHat")
	for hata in b.errors:
		push_error(hata)
	return sonuc


static func bolum(i:int) -> Node2D:
	var h:Dictionary = HATLAR[i]
	return zemin(h.tema,h.muzik,gorev(i).ad,128,h.iskele,h.alan,i)


func kur(dunya) -> void:
	d = dunya
	z_index = 1
	for p in KILIT+[Vector2(1920,176)]:
		var y := Yazi.new()
		y.hiza = Yazi.Hiza.ORTA
		y.position = p-Vector2(0,40)
		add_child(y)
		etiket.append(y)
	_yaz()


func _yaz() -> void:
	for i in 3:
		var y = etiket[i]
		y.color = Color("b8ff8a") if say>i else RENK[i]
		y.text = "OK" if say>i else "SİNYAL %d"%(i+1)
		if i>say:
			y.text = "%d/3"%int(say) if i==2 else "SİNYAL %d"%(i+1)
			y.color = Color("d9d4de")
	etiket[3].text = Dil.cevir("ÇIKIŞ")
	etiket[3].color = Color("b8ff8a")
	queue_redraw()


# Bu denetim dunya._meydan_adim'den çalışır. Duraklama ve donma sırasında
# sayaç akmaz. Ortak ekranda herhangi bir oyuncu sıradaki kilidi açabilir.
func adim() -> bool:
	for o in d.oyuncular:
		if not o.canli() or say==3:
			continue
		var p:Vector2 = o.global_position
		var q:Vector2 = KILIT[say]
		if absf(p.x-q.x)>26 or p.y>q.y+28 or p.y<q.y-52:
			continue
		say += 1
		d.ses("vent")
		_yaz()
		if say==3:
			d.meydan_bitir(true)
			return true
	if d.frame%3==0 and not Erisim.sakin():
		queue_redraw()
	return false


func _draw() -> void:
	for i in 4:
		var p:Vector2 = KILIT[i] if i<3 else Vector2(1920,176)
		if p.x<d.cam.x-40 or p.x>d.cam.x+466:
			continue
		var c:Color = Color("b8ff8a") if i==3 or i<say else RENK[i]
		if i<3 and i>say:
			c = Color("9a92ae")
		var an:float = 0.0 if Erisim.sakin() else d.frame/22.0
		if HDIsik.hd():
			_kilit_hd(p,c,an,i<3 and i>=say)
			continue
		for k in [-1,1]:
			var x:float = p.x+15*k
			draw_rect(Rect2(x-3,p.y+10,6,12),KENAR)
			draw_rect(Rect2(x-2,p.y+11,4,7),c)
			draw_line(Vector2(x,p.y+9),Vector2(x,p.y-15),KENAR,3)
			draw_line(Vector2(x,p.y+9),Vector2(x,p.y-15),c)
			draw_rect(Rect2(x-3,p.y-17,6,4),KENAR)
			draw_rect(Rect2(x-2,p.y-16,4,2),c)
		if i<3 and i>=say:
			var cp := p+Vector2(0,-2+2*sin(an))
			draw_circle(cp,9,KENAR)
			for k in 4:
				var aci := k*PI/2.0+an*0.5
				draw_arc(cp,7,aci,aci+1.1,5,c,2)
			draw_rect(Rect2(cp-Vector2(2,2),Vector2(4,4)),c)
		else:
			for k in 2:
				var v := p+Vector2(k*6-6+sin(an)*2,0)
				draw_polyline(PackedVector2Array([v-Vector2(4,5),v,v-Vector2(4,-5)]),c,2)


## Kapı direkleri ışıklı; kapalıyken dönen kilit göbeği, açıkken ilerleme okları.
func _kilit_hd(p: Vector2, c: Color, an: float, kapali: bool) -> void:
	var ust := Color(0.44, 0.47, 0.62)
	var alt := Color(0.14, 0.15, 0.25)
	if kapali:
		CizHD.bulut(self, p, 26.0, Color(c, 0.22))
	for k in [-1, 1]:
		var x: float = p.x + 15.0 * k
		CizHD.isik(self, Vector2(x, p.y + 9), Vector2(x, p.y - 14), c, 1.4)
		CizHD.levha(self, Rect2(x - 3.4, p.y + 9, 6.8, 13), ust, alt, 1.6)
		CizHD.levha(self, Rect2(x - 1.7, p.y + 11, 3.4, 7.6), c.lightened(0.45), c.darkened(0.3), 1.2, KENAR, 0.4)
		CizHD.levha(self, Rect2(x - 3.4, p.y - 18, 6.8, 5), ust, alt, 1.6)
		CizHD.levha(self, Rect2(x - 1.9, p.y - 16.6, 3.8, 2), c.lightened(0.5), c, 0.9, KENAR, 0.3)
	if kapali:
		var o := p + Vector2(0, -2 + 2 * sin(an))
		draw_circle(o, 9.6, KENAR, true, -1.0, true)
		draw_circle(o, 8.8, alt, true, -1.0, true)
		for k in 4:
			var aci := k * PI / 2.0 + an * 0.5
			draw_arc(o, 6.9, aci, aci + 1.1, 16, Color(c, 0.3), 3.4, true)
			draw_arc(o, 6.9, aci, aci + 1.1, 16, c.lightened(0.2), 1.7, true)
		draw_arc(o, 3.8, 0.0, TAU, 32, Color(c, 0.55), 0.6, true)
		CizHD.levha(self, Rect2(o - Vector2(2, 2), Vector2(4, 4)), c.lightened(0.6), c, 1.0, KENAR, 0.4)
		return
	for k in 2:
		var v := p + Vector2(k * 6 - 6 + sin(an) * 2, 0)
		CizHD.isik(self, v - Vector2(4, 5), v, c, 1.6)
		CizHD.isik(self, v, v - Vector2(4, -5), c, 1.6)
