shader_type canvas_item;
#include "res://game/piksel_hd.gdshaderinc"

// Işık, ekran koordinatı yerine deforme olan yüzeye bağlıdır.
varying vec4 tint;
void vertex(){ tint = COLOR; }
float height_at(vec4 c){
	return dot(c.rgb, vec3(0.24,0.65,0.11))*c.a;
}
void fragment(){
	vec2 d = TEXTURE_PIXEL_SIZE * 0.85;
	vec4 c = piksel_hd(TEXTURE,UV,0);
	vec4 l = texture(TEXTURE, UV-vec2(d.x,0.0));
	vec4 r = texture(TEXTURE, UV+vec2(d.x,0.0));
	vec4 t = texture(TEXTURE, UV-vec2(0.0,d.y));
	vec4 b = texture(TEXTURE, UV+vec2(0.0,d.y));
	vec2 slope = vec2(height_at(r)-height_at(l),height_at(b)-height_at(t));
	float light = dot(slope,vec2(0.42,0.82));
	float edge = clamp(c.a-min(t.a,l.a),0.0,1.0);
	vec3 fine = c.rgb - (l.rgb+r.rgb+t.rgb+b.rgb)*0.25;
	vec3 base = c.rgb + fine*0.24;
	base *= 1.12 - 0.19*UV.y + clamp(light,-0.32,0.35);
	base += vec3(0.39,0.76,1.0)*(edge*0.32 + max(light-0.18,0.0)*0.24);
	COLOR = vec4(clamp(base,0.0,1.0),c.a)*tint;
}
