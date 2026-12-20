shader_type canvas_item;
render_mode unshaded;
#include "res://oyun/dunya/ortam10.gdshaderinc"
uniform float an = 0.;
uniform float esinti = 1.;
void vertex(){
	vec4 ornek = ortam_isigi(VERTEX);
	aydinlik = ornek.a;
	dolayli = ornek.rgb;
	float dalga = sin(an*1.63+VERTEX.x*.038)+.32*sin(an*2.77+VERTEX.x*.081+VERTEX.y*.03);
	VERTEX.x += esinti * UV.x * dalga;
}
void fragment(){
	float doku = max(COLOR.r,max(COLOR.g,COLOR.b));
	COLOR.rgb = COLOR.rgb*(0.89+0.22*aydinlik) + dolayli*(0.25+0.84*doku);
}
