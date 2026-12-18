shader_type canvas_item;
uniform bool arsiv;
varying vec4 carpan;
void vertex(){ carpan=COLOR; }
void fragment(){
	vec2 px=TEXTURE_PIXEL_SIZE;
	vec4 c=texture(TEXTURE,UV);
	vec2 k=floor(UV/px);
	vec3 l=vec3(.299,.587,.114);
	float v=dot(c.rgb,l);
	vec4 n=texture(TEXTURE,UV-vec2(0.,px.y));
	vec4 w=texture(TEXTURE,UV-vec2(px.x,0.));
	vec4 s=texture(TEXTURE,UV+vec2(0.,px.y));
	if(arsiv){
		// Dört gölge, dış mürekkep ve küçük vizör ışıkları.
		vec3 ana=c.rgb/max(.01,max(c.r,max(c.g,c.b)));
		float basamak=step(.14,v)*.31+step(.33,v)*.35+step(.57,v)*.34;
		c.rgb=mix(vec3(.065,.045,.135),ana*basamak,step(.12,v));
		if(min(w.a,s.a)<.2 && v<.52)c.rgb=vec3(.065,.045,.135);
		if(v>.76)c.rgb=vec3(1.,.94,.76);
	}else{
		// Yukarı bakan plaka kenarı, soğuk perçin ve alt gölge.
		float kesit=clamp(v-dot(n.rgb*n.a,l),0.,1.);
		float kenar=1.-min(w.a,n.a);
		float percin=step(.26,kesit)*step(.94,fract((k.x+3.*k.y)*.219));
		c.rgb*=1.-.25*max(0.,v-dot(s.rgb*s.a,l));
		c.rgb+=(1.-c.rgb)*vec3(.42,.79,1.)*(.5*kesit+.44*kenar+.45*percin);
	}
	COLOR=c*carpan;
}
