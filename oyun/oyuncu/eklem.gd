## Silahı taşıyan üst gövde korunur. Diz ve botlar belin altında tekrar çizilir.
## Her kayıt arka diz, arka taban, ön diz, ön taban, kalça düşüşü içerir.
extends Node2D

const BACAK := [
	[-4,-8,-10,0, 9,-9,7,0, 2], # basış
	[-7,-7,-12,-3, 9,-11,3,-5, 0], # itiş
	[-6,-9,-12,-6, 10,-14,4,-8, 0], # yükseliş
	[-4,-11,-11,-7, 11,-14,7,-9, 0], # asılı
	[-6,-10,-11,-5, 9,-11,9,-4, 0], # açılma
	[-4,-9,-7,-2, 7,-10,10,-1, 0], # temas öncesi
	[-4,-7,-11,0, 10,-8,9,0, 3], # iniş
	[-3,-8,-10,0, 8,-9,7,0, 1], # toparlanma
	[-2,-7,-10,0, 11,-9,12,0, 3], # alçak yürüyüş
	[2,-8,-7,-3, 8,-8,6,0, 2],
	[7,-9,1,-4, 5,-8,0,0, 3],
	[9,-8,8,-1, 3,-8,-6,0, 3],
	[8,-8,11,0, 1,-7,-9,0, 3],
	[6,-8,6,0, 4,-8,-6,-3, 2],
	[4,-8,1,0, 8,-9,1,-4, 3],
	[2,-8,-5,0, 10,-8,9,-1, 3],
	[-4,-7,-12,0, 8,-9,6,0, 2], # ters yöne yük aktar
]
const CIZGI := Color("121427")
var poz := -1
var ton := Color.WHITE

func uygula(s: Sprite2D, n: int, renk: Color) -> void:
	visible = false
	if n < 0 or s.texture == null or not s.visible or s.region_enabled:
		return
	var kes := roundi(1.0-s.offset.y)
	if kes < 8 or kes >= s.texture.get_height():
		return
	s.region_enabled = true
	s.region_rect = Rect2(0,0,s.texture.get_width(),kes)
	s.scale = Vector2.ONE
	s.position.y = -18 + int(BACAK[n][8])
	s.position.x = clampf(s.position.x,-1,1)
	position.x = s.position.x
	scale.x = -1 if s.flip_h else 1
	modulate = s.modulate
	visible = true
	if poz != n or ton != renk:
		poz = n
		ton = renk
		queue_redraw()

func _draw() -> void:
	if poz < 0:
		return
	var p: Array = BACAK[poz]
	for i in [0,4]:
		var diz := Vector2(p[i],p[i+1])
		var taban := Vector2(p[i+2],p[i+3])
		var kalca := Vector2(-3 if i==0 else 3,-18+p[8])
		var boya := ton.darkened(0.66 if i==0 else 0.40)
		var adim := PackedVector2Array([kalca,diz,taban-Vector2(0,3)])
		draw_polyline(adim,CIZGI,7)
		draw_polyline(adim,boya,5)
		draw_rect(Rect2(diz+Vector2(-2,-3),Vector2(6,5)),CIZGI)
		draw_rect(Rect2(diz+Vector2(-1,-2),Vector2(4,3)),boya.lightened(0.2))
		draw_rect(Rect2(diz+Vector2(0,-2),Vector2(3,1)),ton)
		draw_rect(Rect2(taban-Vector2(3,5),Vector2(6,5)),CIZGI)
		draw_rect(Rect2(taban-Vector2(3,3),Vector2(9,3)),CIZGI)
		draw_rect(Rect2(taban-Vector2(2,4),Vector2(4,2)),Color("514454"))
		draw_rect(Rect2(taban-Vector2(1,2),Vector2(6,1)),Color("a28373"))
	draw_rect(Rect2(-5,-18+p[8],10,2),CIZGI)
	draw_rect(Rect2(-1,-18+p[8],3,2),Color("c09254"))
