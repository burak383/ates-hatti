shader_type canvas_item;
#include "res://oyun/dusman/kabuk.gdshaderinc"

varying vec4 tint_hd;
void vertex() {
	tint_hd = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE,UV);
	if (c.a > 0.05 && TEXTURE_PIXEL_SIZE.x < 1.0) {
		c.rgb = kapla(texture(TEXTURE,UV-vec2(0.,TEXTURE_PIXEL_SIZE.y)),texture(TEXTURE,UV+vec2(0.,TEXTURE_PIXEL_SIZE.y)),texture(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)),texture(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,0.)),UV,TEXTURE_PIXEL_SIZE,c.rgb);
	}
	COLOR = c*tint_hd;
}
