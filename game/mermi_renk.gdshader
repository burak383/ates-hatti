shader_type canvas_item;
// 12.84: mağazadan alınan mermi, iz ve dron rengi: parlak öz beyaz kalır, çevresi `ton` olur.
#include "res://game/piksel_hd.gdshaderinc"
uniform vec3 ton : source_color = vec3(1.0);
uniform float oz = 1.0;      // parlak yerlerin beyaz kalan payı; atılma gölgesinde 0
varying vec4 carpan;
void vertex(){ carpan=COLOR; }
void fragment(){
	vec4 c=piksel_hd(TEXTURE,UV,0);
	float g=max(c.r,max(c.g,c.b)),o=min(c.r,min(c.g,c.b));
	g=mix(.4+.8*g,g,oz);      // gölge koyu zırhta da parlar
	COLOR=vec4(mix(ton*g*1.15,vec3(g),oz*smoothstep(.55,.95,o)),c.a)*vec4(vec3(max(carpan.r,max(carpan.g,carpan.b))),carpan.a);
}
