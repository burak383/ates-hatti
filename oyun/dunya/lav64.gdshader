shader_type canvas_item;
render_mode unshaded;
// Lav katmanındaki dolu karolar: sıcak ya da zehirli sıvı. Renk karonun kendi ortalamasından gelir.
#include "res://game/piksel_hd.gdshaderinc"
#include "res://oyun/dunya/sivi64.gdshaderinc"
uniform sampler2D karo : filter_linear, repeat_disable;
uniform vec4 sivi_tonu = vec4(0.);
uniform float an = 0.;
varying vec2 dunya;
varying vec4 carpan;
void vertex(){ dunya=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy; carpan=COLOR; }
void fragment(){
	ivec2 boy=textureSize(TEXTURE,0);
	ivec2 k=ivec2(floor(UV*vec2(boy)));
	ivec2 lo=(k/18)*18+1;
	vec4 a=texelFetch(TEXTURE,lo+ivec2(3,12),0),b=texelFetch(TEXTURE,lo+ivec2(8,14),0),c=texelFetch(TEXTURE,lo+ivec2(12,11),0),d=texelFetch(TEXTURE,lo+ivec2(6,15),0);
	if(min(min(a.a,b.a),min(c.a,d.a))<.9){
		COLOR=karo_hd(TEXTURE,karo,UV)*carpan;
	}else{
		vec3 ton=sivi_tonu.a>0. ? sivi_tonu.rgb : (a.rgb+b.rgb+c.rgb+d.rgb)*.25;
		float ust=0.;
		for(int i=0;i<10;i++){ if(texelFetch(TEXTURE,lo+ivec2(8,i),0).a<.5){ ust=float(i+1); } }
		float y=(UV*vec2(boy)).y-float(lo.y);
		float h=ust>.5 ? y-ust-1.-sv_dalga(dunya.x,an) : y+10.;
		bool sicak=ton.r>ton.g*1.25 && ton.r>ton.b;
		vec3 s=sicak ? sivi_lav(dunya,h,an,ton) : sivi_su(dunya,h,an,ton);
		float w=max(fwidth(h),.05);
		COLOR=vec4(s,ust>.5?smoothstep(-w,w,h):1.)*carpan;
	}
}
