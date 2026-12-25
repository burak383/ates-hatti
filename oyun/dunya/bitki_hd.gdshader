shader_type canvas_item;
render_mode unshaded;
// v12.27: elle çizilmiş bitki. Kök sabit kalır, tepe rüzgârda eğilir; kar yalnız yaprakların ışık alan yüzüne düşer.
#include "res://oyun/dunya/ortam10.gdshaderinc"
uniform float an = 0.;
uniform float esinti = 1.;
instance uniform float boy = 1.;
instance uniform float kar = 0.;
instance uniform float mor = 0.;
void vertex(){
	vec2 p = (MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
	vec4 ornek = ortam_isigi(p);
	aydinlik = ornek.a;
	dolayli = ornek.rgb;
	float x = MODEL_MATRIX[3].x;
	VERTEX.x += esinti*boy*(1.-UV.y)*(sin(an*1.63+x*.038)+.32*sin(an*2.77+x*.081));
}
void fragment(){
	vec4 c = texture(TEXTURE,UV);
	c.rgb = mix(c.rgb,vec3(c.r*.72,c.g*.7,c.r*1.02),mor);
	float isik = dot(c.rgb,vec3(.3,.59,.11));
	c.rgb = mix(c.rgb,mix(vec3(.22,.38,.5),vec3(.93,.98,1.),smoothstep(.16,.44,isik)),kar*step(c.r,c.g)*smoothstep(.1,.3,isik));
	float doku = max(c.r,max(c.g,c.b));
	COLOR = vec4(c.rgb*(.89+.22*aydinlik)+dolayli*(.25+.84*doku),c.a);
}
