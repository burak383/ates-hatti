shader_type canvas_item;
#include "res://game/zirh05.gdshaderinc"
#include "res://game/patron_hasar.gdshaderinc"
uniform vec3 hamle11 = vec3(0.0); // güç, ileri itiş, animasyon zamanı
uniform int aile11 = 0;
varying vec4 ton;
void vertex() {
	ton = COLOR;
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
	c.rgb += enerji*(.65*hamle11.x);
	if (zirh_no==7) {
		// Üst nişangâh, gövde açıklığındaki kokpit vurulabilirliğini belirtir.
		float cam = length((p-iki)*vec2(0.81,1.));
		float ic = 1.-smoothstep(4.1,4.9,cam);
		c.rgb = mix(c.rgb,vec3(.07,.12,.19),1.-smoothstep(5.8,6.7,cam));
		c.rgb += vec3(.32,.8,1.)*ic*(.98-.11*cam);
		c.rgb += vec3(.28,.4,.51)*(1.-smoothstep(.1,.56,abs(cam-5.7)));
	}
	bool organik = zirh_no==18;
	c = patron_hasar(c,p,organik ? vec3(.25,.88,.41) : vec3(0.9,0.20,0.025),organik ? vec3(.5,1.,.35) : vec3(1.,.55,.16),true);
	if (kayip.x>=1. && zirh_no==7) {
		// Yalnızca dışarı taşan namlu parçalanır.
		float kopuk = p.x-145.+sin(p.y*1.38)*1.29;
		c.a *= 1.-smoothstep(-.5,.8,kopuk);
		c.rgb += vec3(.85,.23,.04)*smoothstep(-2.,-.3,kopuk);
	}
	COLOR = c * ton;
}
