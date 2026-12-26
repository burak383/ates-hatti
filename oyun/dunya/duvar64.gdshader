shader_type canvas_item;
// İç mekân arka duvarı (Arka katmanı): HD karo ya da dünya hizalı büyük duvar dokusu, kırık tuğla kenarı.
#include "res://game/piksel_hd.gdshaderinc"
uniform sampler2D karo : filter_linear, repeat_disable;
uniform sampler2D doku : filter_linear_mipmap, repeat_enable;
uniform sampler2D izgara : filter_linear_mipmap, repeat_disable;
uniform vec4 ton = vec4(1.);
uniform float ortak = 0.;      // 1: gri taş ya da sac duvar, ton ile boyanır (ortalaması .36)
uniform sampler2D hucreler : filter_nearest, repeat_disable;   // 0 boş, .5 büyük doku, .65 ızgara, .85 kapı (kenarı kırılmaz), 1 karo
uniform vec2 kayma = vec2(0.);
varying vec2 dunya;
varying vec4 carpan;
void vertex(){ dunya=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy-kayma; carpan=COLOR; }
float dolu(vec2 h){ return any(lessThan(h,vec2(0.))) ? 0. : texelFetch(hucreler,ivec2(h),0).r; }
float kirik(float y,float s){ return fract(sin(floor(y)*12.9898+s*78.233)*43758.5453); }
void fragment(){
	vec2 h=floor(dunya/16.);
	float tur=dolu(h);
	vec4 boya=vec4(ton.rgb/.36,1.);
	COLOR=(tur<.6 ? texture(doku,dunya/256.)*mix(vec4(1.),boya,ortak) : tur<.75 ? texture(izgara,dunya/16.-h)*boya : karo_hd(TEXTURE,karo,UV))*carpan;
	vec2 i=dunya-h*16.;
	float kurs=dunya.y/mix(4.,8.,ortak);
	float w=max(fwidth(dunya.x),.02);
	bool tek=dolu(h-vec2(1.,0.))<.1 && dolu(h+vec2(1.,0.))<.1;   // tek sütunluk direkler kırık değildir
	if(tur>.8 && tur<.9) tek=true;
	for(int s=0;s<2 && !tek;s++){
		if(dolu(h+vec2(s==0?-1.:1.,0.))>.1) continue;
		float x=s==0 ? i.x : 16.-i.x;
		float r=kirik(kurs,h.x+float(s));
		float derin=r*5.+step(.86,r)*4.;
		// kurs arasındaki basamak hafif yuvarlanır
		derin+=.5*abs(fract(kurs)*2.-1.);
		COLOR.a*=smoothstep(-w,w,x-derin);
		COLOR.rgb*=mix(.35,1.,smoothstep(.5,1.3,x-derin))*mix(.72,1.,smoothstep(0.,9.,x-derin));
	}
}
