## HD menü simgeleri. Çizgiler HudHD ile çizilir: kenar yumuşatması ekran pikselindedir, 4K'da bulanmaz.
extends RefCounted

static func ciz(c:CanvasItem, ad:String, p:Vector2, renk:Color) -> void:
	var o := p+Vector2(4.5,4.5)
	var x := Vector2.RIGHT
	var y := Vector2.DOWN
	match ad:
		"oynat":
			c.draw_colored_polygon(PackedVector2Array([o+Vector2(-3,-5),o+Vector2(5,0),o+Vector2(-3,5)]),renk)
		"kisiler","kisi":
			for dx in ([-3.1,3.1] if ad=="kisiler" else [0.0]):
				var b := o+x*float(dx)
				HudHD.daire(c,b-y*2.3,2.15,renk)
				var g := PackedVector2Array()
				for i in 17:
					g.append(b+y*4.6+Vector2.from_angle(PI+i*PI/16)*Vector2(2.9,3.7))
				c.draw_colored_polygon(g,renk)
		"disli":
			HudHD.yay(c,o,3.15,0,TAU,renk,1.5)
			for i in 8:
				var u := Vector2.from_angle(i*PI/4)
				HudHD.cizgi(c,PackedVector2Array([o+u*3,o+u*5]),renk,1.7)
		"ag":
			for r in [5.6,3.4]:
				HudHD.yay(c,o+y*3.2,r,-PI*.77,-PI*.23,renk,1.4)
			HudHD.daire(c,o+y*2.6,1.35,renk)
		"kisiler":
			for k in [[Vector2(2.6,-.6),.82],[Vector2(-1.6,0),1.0]]:
				HudHD.daire(c,o+k[0]+Vector2(0,-2.9)*k[1],2.0*k[1],renk)
				var v := PackedVector2Array()
				for i in 13:
					v.append(o+k[0]+Vector2(0,4.6*k[1])+Vector2.from_angle(PI+i*PI/12)*Vector2(3.9,4.4)*k[1])
				c.draw_colored_polygon(v,renk if k[1]==1.0 else renk.darkened(.35))
		"liste":
			for i in [-3.2,0.0,3.2]:
				c.draw_rect(Rect2(o+Vector2(-5.2,i-1.05),Vector2(2.4,2.1)),renk)
				c.draw_rect(Rect2(o+Vector2(-1.9,i-1.05),Vector2(7.0,2.1)),renk)
		"guc":
			HudHD.yay(c,o+y*.5,3.9,-1,PI+1,renk,1.5)
			HudHD.cizgi(c,PackedVector2Array([o-y*5,o]),renk,1.5)
		"para","nisan":
			HudHD.yay(c,o,4,0,TAU,renk,1.2)
			HudHD.daire(c,o,1.6 if ad=="para" else .85,renk)
			if ad=="nisan":
				for u in [x,y,-x,-y]:
					HudHD.cizgi(c,PackedVector2Array([o+u*2.5,o+u*5.5]),renk,1.1)
		"yildiz":
			var v := PackedVector2Array()
			for i in 10:
				v.append(o+Vector2.from_angle(i*PI/5-PI/2)*(5.5 if i%2==0 else 2.55))
			c.draw_colored_polygon(v,renk)
		"hediye":
			for r in [Rect2(o + Vector2(-4, -1), Vector2(8, 5.4)), Rect2(o + Vector2(-5, -3.4), Vector2(10, 2.4))]:
				HudHD.cizgi(c,PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position]),renk,1.2)
			HudHD.cizgi(c,PackedVector2Array([o-y*3.4,o+y*4.4]),renk,1.4)
			for i in [-1,1]:
				HudHD.yay(c,o+Vector2(i*1.8,-4.8),1.5,0,TAU,renk,1.1)
		"kupa":
			HudHD.yay(c,o-y*3,3.4,0,PI,renk,1.6)
			HudHD.cizgi(c,PackedVector2Array([o-y*3,o+y*4]),renk,1.7)
			HudHD.cizgi(c,PackedVector2Array([o+Vector2(-3,4),o+Vector2(3,4)]),renk,1.4)
			HudHD.cizgi(c,PackedVector2Array([o+Vector2(-5,-3),o+Vector2(5,-3)]),renk,1.4)
		"kumanda":
			HudHD.yay(c,o,4,0,TAU,renk,1.1)
			HudHD.cizgi(c,PackedVector2Array([o-x*3,o]),renk,1.0)
			HudHD.cizgi(c,PackedVector2Array([o-x*1.5-y*1.5,o-x*1.5+y*1.5]),renk,1.0)
			HudHD.daire(c,o+x*2,1,renk)
		"kafatasi":
			HudHD.daire(c,o-y,4,renk)
			for i in [-1,1]:
				HudHD.daire(c,o+x*i*1.65,1.1,Color("141827"))
				HudHD.cizgi(c,PackedVector2Array([o+x*i+y,o+x*i+y*4]),renk,1.35)
