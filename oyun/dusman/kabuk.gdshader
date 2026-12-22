shader_type canvas_item;
#include "res://game/piksel_hd.gdshaderinc"
#include "res://oyun/dusman/kabuk.gdshaderinc"

varying vec4 tint_hd;
void vertex() {
	tint_hd = COLOR;
}

void fragment() {
	bool pik = ph_buyuk(TEXTURE,UV);
	vec4 c = piksel_hd(TEXTURE,UV,0);
	if (c.a > 0.05 && TEXTURE_PIXEL_SIZE.x < 1.0) {
		if (pik) {
			c.rgb = kapla(ph_yumusak(TEXTURE,UV-vec2(0.,TEXTURE_PIXEL_SIZE.y)),ph_yumusak(TEXTURE,UV+vec2(0.,TEXTURE_PIXEL_SIZE.y)),ph_yumusak(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)),ph_yumusak(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,0.)),TEXTURE_PIXEL_SIZE*.55,TEXTURE_PIXEL_SIZE,c.rgb);
		} else {
			c.rgb = kapla(texture(TEXTURE,UV-vec2(0.,TEXTURE_PIXEL_SIZE.y)),texture(TEXTURE,UV+vec2(0.,TEXTURE_PIXEL_SIZE.y)),texture(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)),texture(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,0.)),UV,TEXTURE_PIXEL_SIZE,c.rgb);
		}
	}
	COLOR = c*tint_hd;
}
