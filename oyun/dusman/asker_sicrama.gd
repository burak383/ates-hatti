## 48×44 piksel. Her poz kalçaya bağlıdır, fizik gövdesi sabit kalır.
## Kask, silah ve göğüs aynı birimin donanımı. Kemerden aşağısı özel çizim.
extends RefCounted

# Arka diz, arka bilek, ön diz, ön bilek ve gövde kayması.
const POZ := [
	[Vector2i(-4,6), Vector2i(-9,11), Vector2i(6,4), Vector2i(4,10), Vector2i(1,0)],
	[Vector2i(-2,7), Vector2i(-9,10), Vector2i(7,2), Vector2i(3,9), Vector2i(0,-1)],
	[Vector2i(0,7), Vector2i(-7,10), Vector2i(8,1), Vector2i(5,8), Vector2i(0,-1)],
	[Vector2i(0,6), Vector2i(-6,10), Vector2i(7,3), Vector2i(8,11), Vector2i(-1,0)],
	[Vector2i(-2,6), Vector2i(-5,11), Vector2i(5,5), Vector2i(5,11), Vector2i(0,1)]
]
# Gölgeli kumaş, orta ton, ışık, dizlik, kenar, kalça x.
const SET := {
	"e":["462d20","946734","ce9852","edc67c","fff1cc",-9],
	"f":["201d25","3d3847","686377","dd510e","ffc06e",-7],
	"m":["14121b","303138","52545f","b52825","ff8b4b",-8],
	"n":["201d29","413d58","747499","e2a341","fff196",-8],
	"k":["34373b","70869c","adcadb","c2e9ff","f5fcff",-8],
	"c":["33281b","80643c","b49154","e2ac58","ffe3a2",-8],
	"o":["182414","455625","718834","a2b751","dae887",-8],
	"t":["16181e","33405f","526487","8badd4","d6eeff",-8],
	"u":["35151c","911c04","cf440e","ff8228","ffe09d",-8],
	"z":["151517","35343f","585867","ae2944","f77b78",-8],
	"x":["21132b","482756","743888","c63998","ff9dd7",-8]
}
const ORIJIN := Vector2i(26,25)
var resim: Image
var pal: Array[Color] = []

func _damga(p: Vector2i, satirlar: Array, arka := false) -> void:
	for y in satirlar.size():
		var s: String = satirlar[y]
		for x in s.length():
			if s[x] != ".":
				var renk := pal[int(s[x])]
				resim.set_pixelv(p + Vector2i(x,y), renk.darkened(0.35) if arka else renk)

func _parca(a: Vector2i, b: Vector2i, r: int, arka: bool) -> void:
	# Dış kontur, gölgeli iç yüzey ve tek piksel yönlü ışık.
	for kat in 3:
		for i in 10:
			var p := Vector2i(Vector2(a).lerp(Vector2(b),i/9.0).round())
			var rr := r-kat
			for x in range(-rr,rr+1):
				for y in range(-rr,rr+1):
					if x*x+y*y > rr*rr+1:
						continue
					var ton := (1 if y >= 0 else 2) if kat == 1 else (3 if y <= 0 else 2)
					var c := pal[0 if kat == 0 else ton]
					resim.set_pixelv(p+Vector2i(x,y), c.darkened(0.22) if arka else c)

func _bacak(p: Vector2i, diz: Vector2i, bilek: Vector2i, arka: bool, uc: bool) -> void:
	_parca(p,diz,3,arka)
	_parca(diz,bilek,3,arka)
	_damga(diz-Vector2i(2,2),[".1221.","134551","124441","012331",".0111."],arka)
	_damga(bilek-Vector2i(2,1),[".111.","16311","16661",".16631.","..0000."] if uc else
		["1111...","16311..","1666311","1666663","0000000"],arka)

func kaydet(ust: Dictionary) -> void:
	for ds in SET:
		var kaynak = ust.get(ds+"_kosu_0")
		if kaynak == null:
			continue
		var govde: Image = kaynak[0].get_image()
		if govde.is_compressed() and govde.decompress() != OK:
			continue
		govde.convert(Image.FORMAT_RGBA8)
		var capa := Vector2i(int(kaynak[1]),int(kaynak[2]))
		var ton: Array = SET[ds]
		pal = [Color("130f1c"), Color(ton[0]), Color(ton[1]), Color(ton[2]), Color(ton[3]), Color(ton[4]), Color(ton[1]).lerp(Color("423c46"),0.55)]
		for i in POZ.size():
			var v: Array = POZ[i]
			resim = Image.create(48,44,false,Image.FORMAT_RGBA8)
			var k := ORIJIN + Vector2i(ton[5],0)
			_bacak(k+Vector2i(-2,0),k+v[0],k+v[1],true,i<4)
			_bacak(k+Vector2i(1,0),k+v[2],k+v[3],false,i<3)
			_damga(k-Vector2i(5,2),[".111111111.","01222113210","06166344660",".000011100."])
			resim.blend_rect(govde,Rect2i(0,0,govde.get_width(),capa.y),ORIJIN-capa+v[4])
			ust["%s_sicra_%d" % [ds,i]] = [ImageTexture.create_from_image(resim),float(ORIJIN.x),float(ORIJIN.y)]
