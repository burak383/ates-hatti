shader_type canvas_item;
#include "res://game/zirh05.gdshaderinc"
uniform vec2 kayip = vec2(0.0);
uniform float goz = 0.0;
uniform vec2 dort = vec2(0.0);
uniform float motor = 0.0;
uniform vec2 bir = vec2(0.0);
uniform vec2 iki = vec2(0.0);
uniform vec2 uc = vec2(0.0);
uniform float cokme = 0.0;
uniform vec3 hamle11 = vec3(0.0); // güç, ileri itiş, animasyon zamanı
uniform int aile11 = 0;
varying vec4 ton;
void vertex() {
	ton = COLOR;
}
float yanik(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 h=fract(sin(vec4(dot(i,vec2(12.9,78.2)),dot(i+vec2(1.,0.),vec2(12.9,78.2)),dot(i+vec2(0.,1.),vec2(12.9,78.2)),dot(i+1.,vec2(12.9,78.2))))*43758.5);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void fragment() {
	vec2 p = UV * vec2(textureSize(TEXTURE,0));
	// Yerel hareket yalnız doku örneğine uygulanır. Özgün p, hasar
	// izleri ve etkin parça merkezleri aynı koordinatları kullanır.
	vec2 q = p;
	vec3 enerji = vec3(0.);
	if (hamle11.x > 0.) {
		float faz = hamle11.z;
		float itis = hamle11.y;
		vec2 odak = bir;
		if (aile11==1) { odak = zirh_no==7 ? bir : iki; }
		if (aile11==4 && uc.x>0.) { odak = uc; }
		if (aile11==0 && zirh_no==25) { odak = uc; }
		if (aile11==2 && (zirh_no==8 || zirh_no==9 || zirh_no==19)) { odak = iki; }
		vec2 v = p-odak;
		float r = length(v);
		float maske = 1.-smoothstep(7.,32.,r);
		if (aile11==0) {
			// Zırh plakaları iki yana açılır, güç çizgisi gözle göğüs arasında ilerler.
			q.x -= clamp(v.x*.18,-1.,1.) * itis * maske * 1.9;
			float bant = abs(v.y+12.*cos(faz));
			enerji = vec3(1.,.24,.055)*(1.-smoothstep(.5,4.,bant))*maske;
		} else if (aile11==1) {
			// Avcıların gövdesinde motordan topa yürüyen iyon akımı.
			q.x += maske*itis*2.1;
			float jet = 1.-smoothstep(0.,8.,abs(v.y));
			enerji = vec3(.12,.7,1.)*jet*(.52+.46*cos(.25*v.x-2.*faz));
		} else if (aile11==2) {
			// Isırma sırasında açılan çene ve dallara yayılan kas dalgası.
			q.y -= clamp(v.y*.2,-1.,1.)*maske*itis*2.4;
			float dalga = .5+.5*cos(.46*r-1.5*faz);
			enerji = vec3(.43,1.,.17)*maske*dalga*dalga;
		} else if (aile11==3) {
			// Ağır topta geriye kayan namlu ve ısınan yuvalar.
			float namlu = (1.-smoothstep(4.,11.,abs(v.y)))*smoothstep(-36.,-9.,v.x);
			q.x += itis*namlu*2.8;
			enerji = vec3(1.,.42,.045)*namlu*(.6+.4*cos(.5*v.x+faz));
		} else {
			// Zihin ve lazer çekirdeğinde kapanan, sonra açılan iris.
			q -= v*(maske*.11*itis);
			float halka = abs(r-(14.+6.*itis));
			enerji = vec3(.66,.22,1.)*(1.-smoothstep(.5,3.5,halka))*(.68+.32*sin(faz+.28*v.x));
		}
	}
	vec2 uv = zirh_uv(q);
	// Atlas hücresinin dışında uv sabittir; türev p'den alınır ki sınırda küçük mip seçilip çizgi çıkmasın.
	vec4 c = textureGrad(TEXTURE,uv,dFdx(p)*.0035,dFdy(p)*.0035);
	if (zirh_no>=17 && c.a<0.08) {c.a=0.;}
	if (zirh_no == 16) {
		float luma = dot(c.rgb,vec3(0.299,0.587,0.114));
		c.rgb = mix(c.rgb,vec3(luma)*vec3(1.45,0.92,1.22),0.76);
	}
	c.rgb += enerji*(.65*hamle11.x);
	float d1 = distance(p,bir);
	float d2 = distance(p,iki);
	float d3 = distance(p,uc);
	if (zirh_no==7) {
		// Üst nişangâh, gövde açıklığındaki kokpit vurulabilirliğini belirtir.
		float cam = length((p-iki)*vec2(0.81,1.));
		float ic = 1.-smoothstep(4.1,4.9,cam);
		c.rgb = mix(c.rgb,vec3(.07,.12,.19),1.-smoothstep(5.8,6.7,cam));
		c.rgb += vec3(.32,.8,1.)*ic*(.98-.11*cam);
		c.rgb += vec3(.28,.4,.51)*(1.-smoothstep(.1,.56,abs(cam-5.7)));
	}
	float hasar = max(kayip.x*(1.0-smoothstep(5.0,29.0,d1)),kayip.y*(1.0-smoothstep(6.0,27.0,d2)));
	hasar = max(hasar,motor*(1.0-smoothstep(7.,26.,d3)));
	if (zirh_no==23) { hasar=max(hasar,goz*(1.-smoothstep(5.,21.,distance(p,dort)))); }
	float cizgi = abs(sin(p.x*0.42+p.y*0.26+sin(p.y*0.68)*0.46));
	float kirik = (1.0-smoothstep(0.02,0.16,cizgi))*smoothstep(0.25,0.85,hasar);
	c.rgb *= 1.0-0.60*hasar;
	c.rgb += (((zirh_no >= 8 && zirh_no <= 20) || zirh_no==27) ? vec3(.25,.88,.41) : vec3(0.9,0.20,0.025))*kirik;
	if (zirh_no >= 2 && (kayip.x >= 1.0 || kayip.y >= 1.0 || motor>=1.)) {
		// Kopan parçanın yerinde kenarı düzensiz is lekesi
		float leke = (yanik(p*.31)-.5)*7.;
		float is = max(max(step(1.,kayip.x)*(1.-smoothstep(3.,10.,d1+leke)),step(1.,kayip.y)*(1.-smoothstep(3.,10.,d2+leke))),step(1.,motor)*(1.-smoothstep(5.,16.,d3+leke)));
		c.rgb *= mix(vec3(1.),vec3(0.21,0.12,0.10),is);
	}
	if (kayip.x>=1. && (zirh_no==4 || zirh_no==5 || zirh_no==7)) {
		// Yalnızca dışarı taşan namlu parçalanır. Bacaklar yerinde kalır.
		float kenar = zirh_no==4 ? 70. : (zirh_no==5 ? 146. : 145.);
		float kopuk = p.x-kenar+sin(p.y*1.38)*1.29;
		if (zirh_no==7 || p.y<(zirh_no==4 ? 66. : 166.)) {
			c.a *= 1.-smoothstep(-.5,.8,kopuk);
			c.rgb += vec3(.85,.23,.04)*smoothstep(-2.,-.3,kopuk);
		}
	}
	if (cokme>0.) {
		// Gövde düzensiz bir kor çizgisiyle yanarak erir.
		float k = yanik(p*.075)*.62+yanik(p*.21)*.38-(cokme*1.2-.1);
		c.rgb = mix(c.rgb,(((zirh_no>=8 && zirh_no<=20) || zirh_no==27) ? vec3(.5,1.,.35) : vec3(1.,.55,.16)),(1.-smoothstep(.02,.1,k))*.9);
		c.rgb *= mix(1.,.3+.7*smoothstep(.05,.3,k),step(.1,k));
		c.a *= smoothstep(0.,.03,k);
	}
	COLOR = c * ton;
}
