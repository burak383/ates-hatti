extends RefCounted

static func ciz(c:CanvasItem, ad:String, p:Vector2, renk:Color) -> void:
	var o := p+Vector2(4.5,4.5)
	var x := Vector2.RIGHT
	var y := Vector2.DOWN
	match ad:
		"oynat":
			c.draw_colored_polygon(PackedVector2Array([o+Vector2(-3,-5),o+Vector2(5,0),o+Vector2(-3,5)]),renk)
		"kisiler","kisi":
			for dx in ([-2.5,2.5] if ad=="kisiler" else [0.0]):
				var b := o+x*float(dx)
				c.draw_circle(b-y*2.4,1.85,renk,true,-1,true)
				c.draw_arc(b+y*3.7,1.85,PI,TAU,12,renk,1.45,true)
		"disli":
			c.draw_arc(o,3.15,0,TAU,24,renk,1.5,true)
			for i in 8:
				var u := Vector2.from_angle(i*PI/4)
				c.draw_line(o+u*3,o+u*5,renk,1.7,true)
		"liste":
			for i in [-3,0,3]:
				c.draw_circle(o+Vector2(-4,i),.85,renk,true,-1,true)
				c.draw_line(o+Vector2(-2,i),o+Vector2(4,i),renk,1.3,true)
		"guc":
			c.draw_arc(o+y*.5,3.9,-1,PI+1,28,renk,1.5,true)
			c.draw_line(o-y*5,o,renk,1.5,true)
		"para","nisan":
			c.draw_arc(o,4,0,TAU,24,renk,1.2,true)
			c.draw_circle(o,1.6 if ad=="para" else .85,renk,true,-1,true)
			if ad=="nisan":
				for u in [x,y,-x,-y]:
					c.draw_line(o+u*2.5,o+u*5.5,renk,1.1,true)
		"yildiz":
			var v := PackedVector2Array()
			for i in 10:
				v.append(o+Vector2.from_angle(i*PI/5-PI/2)*(5.5 if i%2==0 else 2.55))
			c.draw_colored_polygon(v,renk)
		"kupa":
			c.draw_arc(o-y*3,3.4,0,PI,16,renk,1.6,true)
			c.draw_line(o-y*3,o+y*4,renk,1.7,true)
			c.draw_line(o+Vector2(-3,4),o+Vector2(3,4),renk,1.4,true)
			c.draw_line(o+Vector2(-5,-3),o+Vector2(5,-3),renk,1.4,true)
		"kumanda":
			c.draw_arc(o,4,0,TAU,24,renk,1.1,true)
			c.draw_line(o-x*3,o,renk,1.0,true)
			c.draw_line(o-x*1.5-y*1.5,o-x*1.5+y*1.5,renk,1.0,true)
			c.draw_circle(o+x*2,1,renk,true,-1,true)
		"kafatasi":
			c.draw_circle(o-y,4,renk,true,-1,true)
			for i in [-1,1]:
				c.draw_circle(o+x*i*1.65,1.1,Color("141827"),true,-1,true)
				c.draw_line(o+x*i+y,o+x*i+y*4,renk,1.35,true)
