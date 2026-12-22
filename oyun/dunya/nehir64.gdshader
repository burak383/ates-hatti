shader_type canvas_item;
render_mode unshaded;
#include "res://oyun/dunya/sivi64.gdshaderinc"
uniform float an = 0.;
uniform float yuzey = 208.;
uniform bool on = false;
varying vec2 dunya;
void vertex(){ dunya=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy; }
void fragment(){
	float h=dunya.y-yuzey-1.-sv_dalga(dunya.x-an*14.,an);
	vec3 c=sivi_su(vec2(dunya.x-an*22.,dunya.y),h,an,vec3(.17,.37,.41));
	float kopuk=smoothstep(.56,.8,sv_n(vec2((dunya.x-an*26.)*.16,an*.7)))*exp(-abs(h-.6)*1.1);
	c=mix(c,vec3(.90,.98,.97),kopuk*.85);
	float w=max(fwidth(h),.05);
	float a=smoothstep(-w,w,h);
	if(on){ a*=mix(.50,.62,smoothstep(0.,20.,h)); a=max(a,kopuk*.8*smoothstep(-w,w,h+.6)); }
	COLOR=vec4(c,a);
}
