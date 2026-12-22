shader_type canvas_item;
#include "res://game/piksel_hd.gdshaderinc"
#include "res://oyun/dunya/sivi64.gdshaderinc"
uniform vec4 sivi_tonu = vec4(0.);
uniform float an = 0.;
uniform sampler2D karo : filter_linear, repeat_disable;
uniform sampler2D yenilenen : filter_nearest, repeat_disable;
uniform vec2 kayma = vec2(0.);
varying vec2 kare;
varying vec4 carpan;
void vertex(){
	carpan = COLOR;
	kare = ((MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy-kayma)/16.;
}
void fragment(){
	vec2 k = (floor(kare)+.5)/vec2(textureSize(yenilenen,0));
	float tur = texture(yenilenen,k).r;
	if(tur>.5){
		discard;
	}
	COLOR = karo_hd(TEXTURE,karo,UV)*carpan;
	if (tur>.18) {
		ivec2 hk=(ivec2(floor(UV*vec2(textureSize(TEXTURE,0))))/18)*18+1;
		vec4 sa=texelFetch(TEXTURE,hk+ivec2(3,11),0),sb=texelFetch(TEXTURE,hk+ivec2(9,14),0),sc=texelFetch(TEXTURE,hk+ivec2(13,12),0);
		vec3 ton=sivi_tonu.a>0. ? sivi_tonu.rgb : (sa.rgb+sb.rgb+sc.rgb)/3.;
		vec2 p=kare*16.;
		float ust=0.;
		if(tur<.32){ for(int n=0;n<10;n++){ if(texelFetch(TEXTURE,hk+ivec2(8,n),0).a<.5){ ust=float(n+1); } } }
		float y=(UV*vec2(textureSize(TEXTURE,0))).y-float(hk.y);
		float h=y-ust-1.-sv_dalga(p.x,an);
		if(tur>=.32){   // derinlik yüzeyden kesintisiz sürer
			int n=1;
			while(n<4 && texture(yenilenen,k-vec2(0.,float(n)/float(textureSize(yenilenen,0).y))).r>=.32){ n++; }
			h=y+16.*float(n)-5.-sv_dalga(p.x,an);
		}
		float w=max(fwidth(h),.05);
		COLOR=vec4(sivi_su(p,h,an,ton),max(sa.a,.9)*(tur<.32?smoothstep(-w,w,h):1.))*carpan;
	} else if (tur>.04) {
		COLOR.rgb *= vec3(.62,.74,.85);
	}
}
