shader_type canvas_item;
render_mode unshaded;
#include "res://oyun/dunya/ortam10.gdshaderinc"

// Koordinatlar tüm haritada süreklidir. UV.x gerçek çarpışma
// yüzeyinin altındaki derinlik, UV.y malzeme ailesidir.
uniform vec4 golge : source_color;
uniform vec4 tas : source_color;
uniform vec4 isik : source_color;
uniform vec4 dolgu : source_color;
uniform bool buz;
uniform bool ot;
varying vec2 konum;
void vertex(){
	vec4 ornek = ortam_isigi(VERTEX);
	aydinlik = ornek.a;
	dolayli = ornek.rgb;
	konum = VERTEX;
}
float dag(vec2 p){
	vec3 p3 = fract(p.xyx*vec3(.1031,.11369,.13787));
	p3 += dot(p3,p3.yzx+19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float yonga(vec2 p){
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dag(i),dag(i+vec2(1,0)),f.x),mix(dag(i+vec2(0,1)),dag(i+1.),f.x),f.y);
}

void fragment(){
	vec2 p = konum;
	float d = UV.x;
	float granit = dag(floor(p*2.));
	float damar = yonga(p*.38);
	vec3 c = golge.rgb;
	float s = 1.-smoothstep(0.,27.,d);
	if(UV.y<.5){
		// Tabakalı kaya. Damarlar katmanların içinden kesintisiz geçer.
		float n = yonga(p*.08);
		vec2 q = p + vec2(3.7*n, 4.6*n + p.x*.062) + .56*damar;
		q.x += 15.*dag(vec2(floor(q.y/10.),33.));
		vec2 i = floor(q/vec2(21.,10.));
		float r = dag(i);
		vec2 j = q-i*vec2(21.,10.);
		vec2 e = min(j,vec2(21.,10.)-j);
		float b = min(min(e.x,e.y),.64*(e.x+e.y)-r*2.9);
		float face = .21 + .31*r + .18*n + .18*damar + .12*s;
		c = mix(golge.rgb,tas.rgb,face);
		c = mix(golge.rgb,c,.27+.73*smoothstep(-.3,1.8,b));
		c += isik.rgb*(.09+.18*r)*smoothstep(-.2,.5,b)*(1.-smoothstep(.1,1.6,b))*step(j.y,5.);
		float strie = abs(fract((p.y+p.x*.39+n*3.)*.4)-.5);
		c += vec3(.06)*(1.-smoothstep(.0,.09,strie))*damar;
		c *= .74+.26*s;
		// Saçağın altına gölge, üst yüzeye ışık.
		float racine = 3.3 + 3.*damar + n*1.7;
		c *= .64+.36*smoothstep(4.,10.,d);
		vec3 bord = mix(dolgu.rgb*.26,dolgu.rgb,.31+.36*n+.26*damar);
		bord *= .62+.38*smoothstep(0.,1.7,racine-d);
		c = mix(c,bord,1.-smoothstep(racine-.4,racine+.2,d));
		if(ot){
			c=mix(c,golge.rgb,.42*smoothstep(1.6,4.4,d)*(1.-smoothstep(4.,6.,d)));
		}
		if(buz){
			c=mix(c,vec3(.78,.97,1.),.62*(1.-smoothstep(1.,5.+3.*damar,d)));
		}
	} else {
		// Metal kaplamalar, köşe pahı, gömme cıvata ve havalandırma.
		vec2 q = vec2(p.x+mod(floor(d/16.),2.)*16.,d);
		vec2 id = floor(q/vec2(32.,16.));
		vec2 j = mod(q,vec2(32.,16.));
		vec2 a = min(j,vec2(32.,16.)-j);
		float b = min(min(a.x,a.y),.68*(a.x+a.y)-1.45);
		float r = dag(id);
		float f = .31+.19*r+.24*s+.11*damar+.18*exp(-abs(j.y-4.)*.43);
		c = mix(golge.rgb,tas.rgb,f);
		c *= .58+.42*smoothstep(.3,1.5,b);
		c = mix(golge.rgb,c,smoothstep(.14,.62,b));
		c += isik.rgb*.28*step(j.y,8.)*(1.-smoothstep(.12,.56,abs(b-.88)));
		float vis = length(a-2.8);
		c *= .42+.58*smoothstep(.78,1.2,vis);
		c += isik.rgb*.56*(1.-smoothstep(.22,.66,length(a-vec2(2.7,2.51))));
		if(a.x>7. && a.y>4.4 && r>.32){
			float l = mod(j.x+j.y*.52,2.6);
			c *= .41+.59*smoothstep(.23,.83,l);
			c += isik.rgb*.18*(1.-smoothstep(.0,.32,abs(l-1.)));
		}
		if(d < 4.8){
			c=mix(golge.rgb,tas.rgb,.35+.47*(1.-d/4.8));
			c+=isik.rgb*(.10+.31*step(7.,mod(p.x,32.)))*(1.-smoothstep(.0,.55,abs(d-3.4)));
			c*=.73+.27*smoothstep(.2,.6,a.x);
		}
	}
	c += (granit-.51)*.065;
	c = mix(c, isik.rgb, .84*(1.-smoothstep(.05,1.34,d)));
	// Yüzey, çim ve parlak metal ışığı kaya tabanından daha çok yansıtır.
	c *= 0.88+0.20*aydinlik;
	c += dolayli*(0.22+0.78*s)*(UV.y>0.5 ? 1.18 : 0.92);
	COLOR = vec4(c,1.);
}
