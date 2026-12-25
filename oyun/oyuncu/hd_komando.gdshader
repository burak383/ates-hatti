shader_type canvas_item;
// Oyundaki kahraman ve portreleri: kıyafet Gorunum.giydir ile seçilir.
#include "res://game/kahraman.gdshaderinc"
uniform float birim = 0.11;        // bir doku pikselinin oyundaki boyu; desen karakterle aynı ölçüde durur
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 p = texture(TEXTURE, UV);
	p.rgb = kahraman(p.rgb, UV / TEXTURE_PIXEL_SIZE * birim, 1.0);
	p.rgb = clamp(p.rgb * 1.14 - 0.022, 0.0, 1.0);
	COLOR = p * tint;
}
