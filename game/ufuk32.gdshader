shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D pano:hint_screen_texture,filter_nearest,repeat_disable;
uniform int bolum;
uniform float an;
uniform float kay;

float kum(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=SCREEN_UV*vec2(426.,240.);
	vec3 c=textureLod(pano,SCREEN_UV,0.).rgb;
	float y=dot(c,vec3(.299,.587,.114));
	float tema=float(bolum);
	bool kent=bolum==4 || bolum==2 || bolum==9 || bolum==11 || bolum==6;
	bool acik=bolum==1 || bolum==5 || bolum==7 || bolum==8 || bolum==10 || bolum==12 || bolum==16 || bolum>=19;
	vec3 gece=vec3(.028,.045,.155);
	vec3 pus=kent?vec3(.09,.35,.60):vec3(.35,.17,.54);
	vec3 ufuk=kent?vec3(.95,.16,.51):vec3(1.,.47,.17);
	vec3 taban=mix(gece,pus,smoothstep(.0,.48,y));
	taban=mix(taban,ufuk,smoothstep(.39,.81,y));
	taban=mix(taban,vec3(1.,.92,.65),smoothstep(.7,1.,y));
	c=mix(c,taban,acik?.55:.36);
	c*=mix(vec3(.41,.53,.85),vec3(1.),smoothstep(0.,.58,SCREEN_UV.y));
	vec2 u=p+vec2(kay*.055,0.);
	float x=u.x+u.y*.43;
	float ray=pow(.5+.5*sin(x*.06+an*.18+tema),3.)*(.65+.35*sin(x*.23));
	if(acik){
		float star=kum(floor(u*1.7));
		c+=vec3(.58,.82,1.)*step(.998,star)*(1.-smoothstep(30.,132.,p.y));
		vec2 v=p-vec2(329.-sin(kay*.00065)*39.,64.+mod(tema,4.)*4.);
		float boy=bolum==1?1.:(.64+mod(tema,5.)*.083);
		v/=boy;
		float r=length(v);
		float a=dot(v,vec2(.95,-.31));
		float b=dot(v,vec2(.31,.95));
		float ring=length(vec2(a,b*4.7));
		c+=vec3(.47,.23,.1)*exp(-abs(r-34.)*.064);
		if(r<35.){
			float z=sqrt(max(0.,1225.-r*r));
			float w=b*.39+z*.18+sin(a*.2+an*.07)*.52;
			w+=.21*sin(b*1.42+a*.13)+.10*cos(a*.42+b*1.91);
			float bars=.5+.25*sin(w)+.15*sin(w*2.6)+.1*cos(w*4.);
			float sun=clamp((v.x-v.y+z*.32)*.026+.36,0.,1.);
			vec3 globe=mix(vec3(.17,.09,.32),vec3(.94,.34,.27),sun);
			globe+=sun*bars*vec3(.48,.6,.32);
			globe+=smoothstep(30.,35.,r)*vec3(.38,.42,.54);
			if(bolum==5 || bolum==8 || bolum==19)globe=globe.bgr*vec3(.72,1.33,1.);
			if(bolum==7 || bolum==16 || bolum==20)globe=globe.gbr;
			c=mix(c,globe,.92);
		}
		if(mod(tema,3.)==1. && (r>=35. || b>0.)&&ring>42.&&ring<76.){
			float dust=.46+.16*sin(ring*1.5)+.18*cos(ring*.7);
			c=mix(c,(bolum==19?vec3(.33,.83,1.):vec3(1.,.85,.53)),dust*(1.-step(59.,ring)*step(ring,63.)));
		}
		c+=vec3(.95,.65,.29)*ray*.22*(1.-SCREEN_UV.y);
	}else{
		float light=pow(.5+.5*cos(x*.039+tema),6.);
		c+=mix(vec3(.06,.62,1.),vec3(1.,.08,.46),step(.5,fract(x*.003)))*light*.34*(1.-SCREEN_UV.y);
		if(kent){
			vec2 uv=vec2(u.x,p.y);
			float slot=floor(uv.x/21.);
			float top=50.+floor(kum(vec2(slot,tema))*94.);
			float side=mod(uv.x,21.);
			if(uv.y>top && side<18.){
				c=mix(c,vec3(.032,.035,.145),.66);
				vec2 win=mod(uv,vec2(4.,6.));
				float k=kum(floor(uv/vec2(4.,6.)));
				if(win.x<2. && win.y<2. && k>.62)c+=mix(vec3(1.,.22,.5),vec3(.12,.84,1.),step(.83,k))*.45;
				if(side==0.)c+=vec3(.06,.19,.37);
			}
		}
	}
	c=mix(c,vec3(.11,.13,.33),smoothstep(133.,220.,p.y)*.34);
	COLOR=vec4(c,1.);
}
