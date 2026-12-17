## Kızıl Muhafız. 64 x 52 piksel, ayak sabiti (32, 48).
## Her pozda baş, omuz, kalça, diz, topuk ve pelerinin uç noktaları ayrı.
extends RefCounted

const TON := ["151322","342439","583344","823d36","ae372e","df4830","ff9160","ffc884",
	"373548","635661","988079","bfa391","eee3c9","ffbc36","ffffda","8a2025"]
const BAS := [
	"..0000000..",
	".0bccccc90.",
	"0acbb765430",
	"09b97433110",
	"08a9400dee0",
	".089313110.",
	"..0820aaa0.",
	"..01108910.",
	"...001000.."]
const OMUZ := [
	"..00000..",
	".0bcb650.",
	"096555530",
	"0a5444320",
	"08322210.",
	".001110.."]
const KEMER := ["000000000","0a817cc90","019119810","000000000"]
const BOT := ["0118100..","09a998100","088aaabb0","000000000"]
const POZ := [
	# baş, kalça, arka diz / ayak, ön diz / ayak, pelerin ucu
	[6,-18, -2,0, -7,6,-12,14, 6,5,4,14, -19,-2],
	[10,-14, -2,2, -11,7,-19,14, 9,4,5,13, -23,-9],
	[13,-10, 0,4, -11,8,-22,12, 10,5,15,14, -27,-6],
	[12,-12, 0,3, -9,10,-15,14, 10,6,14,14, -26,-15],
	[7,-17, -1,0, -6,8,-8,14, 8,5,11,14, -22,-11]]
var ton: Array[Color] = []
var img: Image


func kaydet(d: Dictionary) -> void:
	for t in TON:
		ton.append(Color(t))
	for i in 9:
		img = Image.create(64,52,false,Image.FORMAT_RGBA8)
		if i < 5:
			_atil(i)
		else:
			_tirman(i-5)
		var ad := "km_atil_%d" % i if i < 5 else "km_tirman_%d" % (i-5)
		d[ad] = [ImageTexture.create_from_image(img),32.0,30.0]


func _iz(x: int, y: int, satirlar: Array) -> void:
	for j in satirlar.size():
		for i in satirlar[j].length():
			var harf: String = satirlar[j][i]
			if harf != ".":
				img.set_pixel(x+32+i,y+30+j,ton[harf.hex_to_int()])


func _hat(a: Vector2, b: Vector2, k: int, r := 0) -> void:
	var n := maxi(1,ceili(a.distance_to(b)*1.5))
	for j in n+1:
		var p := Vector2i(a.lerp(b,float(j)/n).round()) + Vector2i(32,30)
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if x*x+y*y <= r*r+1:
					img.set_pixel(p.x+x,p.y+y,ton[k])


func _zirh(a: Vector2, b: Vector2, r: int, yakin: bool) -> void:
	_hat(a,b,0,r)
	_hat(a,b,8 if yakin else 1,r-1)
	_hat(a+Vector2.UP,b+Vector2.UP,9 if yakin else 8)
	_hat(a+Vector2.UP,a.lerp(b,0.55)+Vector2.UP,11 if yakin else 9)


func _bacak(k: Vector2, diz: Vector2, ayak: Vector2, yakin: bool) -> void:
	_zirh(k,diz,3,yakin)
	_zirh(diz,ayak,2,yakin)
	_iz(diz.x-2,diz.y-2,[".0b0.","0ba90","09810",".000."] if yakin else [".000.","09810","08110",".000."])
	_iz(ayak.x-3,ayak.y,BOT)


func _pelerin(omuz: Vector2, uc: Vector2) -> void:
	var kir := uc.lerp(omuz,0.55) + Vector2(0,-2)
	_hat(omuz,kir,1,5)
	_hat(kir,uc,3,2)
	_hat(omuz,kir,4,4)
	_hat(kir,uc+Vector2(-3,-1),5)
	_hat(kir+Vector2(1,3),uc+Vector2(2,6),15,1)
	_hat(omuz+Vector2(-2,-3),kir+Vector2(0,-3),6)
	_hat(kir,uc+Vector2(2,2),15)
	_hat(omuz,kir+Vector2(0,2),3,1)


func _atil(i: int) -> void:
	var a: Array = POZ[i]
	var b := Vector2(a[0],a[1])
	var k := Vector2(a[2],a[3])
	var h := b+Vector2(-5,6)
	_bacak(k,Vector2(a[4],a[5]),Vector2(a[6],a[7]),false)
	_pelerin(h,Vector2(a[12],a[13]))
	_bacak(k,Vector2(a[8],a[9]),Vector2(a[10],a[11]),true)
	_zirh(k,h,5,true)
	_iz(k.x-4,k.y-1,KEMER)
	_iz(b.x-5,b.y-5,BAS)
	_hat(h+Vector2(-3,-3),b+Vector2(2,3),4,1)
	var c := h+Vector2(-1,5)
	_iz(c.x-2,c.y-2,[".....00000..........","00000aba91000000000.","0a999a8ab9aabbbba900","01110089981000001110",".....0943010........",".....010.00........."])
	_zirh(h,c+Vector2(-4,1),3,true)
	_zirh(c+Vector2(-4,1),c+Vector2(3,1),2,true)
	_iz(h.x-5,h.y-4,OMUZ)
	if i in [1,2,3]:
		_hat(Vector2(-29,0),Vector2(-15,0),3)
		_hat(Vector2(-26,3),Vector2(-20,3),6)


func _tirman(i: int) -> void:
	var adim: int = [-1,0,1,0][i]
	var k := Vector2(0, -1 if i%2 else 1)
	for s in [-1,1]:
		var el := Vector2(s*8,-16+s*adim*7)
		var dirsek := Vector2(s*(9 if i==1 else 7),-6+s*adim*4)
		_zirh(Vector2(4*s,-11),dirsek,3,true)
		_zirh(dirsek,el,2,true)
		_iz(el.x-2,el.y-2,[".000.","0aba0","08810",".000."])
		_bacak(k,Vector2(s*6,6-s*adim*3),Vector2(s*5,10-s*adim*4),true)
	_zirh(k,Vector2(0,-11),5,true)
	_iz(-5,-24,["..000000..",".0bccb9a0.","0acba95540","0a99444330","0898333210",".08988110.","..011110..","...0000..."])
	_iz(-4,k.y,KEMER)
	_pelerin(Vector2(2,-12),Vector2(-6+adim*3,6))
	_iz(-9,-15,OMUZ)
	_iz(1,-15,OMUZ)
