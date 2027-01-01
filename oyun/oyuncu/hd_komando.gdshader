shader_type canvas_item;
// Oyundaki kahraman ve portreleri: kıyafet Gorunum.giydir ile seçilir.
#include "res://game/kahraman.gdshaderinc"
#include "res://game/silah.gdshaderinc"
uniform float birim = 0.11;        // bir doku pikselinin oyundaki boyu; desen karakterle aynı ölçüde durur
uniform sampler2D kilicsiz : filter_linear_mipmap;  // Kızıl'ın sırtındaki kılıcın altı (kizil_kilic.py); siyah: ardı boş
uniform bool kilic_yok = false;                     // kılıç elinde
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 p = texture(TEXTURE, UV);
	if (kilic_yok) {
		vec4 y = texture(kilicsiz, UV);
		p.a = mix(p.a, smoothstep(0.02, 0.08, max(y.r, max(y.g, y.b))), y.a);
		p.rgb = mix(p.rgb, y.rgb, y.a);
	}
	p.rgb = kahraman(p.rgb, UV / TEXTURE_PIXEL_SIZE * birim, 1.0);
	p.rgb = silah_boya(p.rgb, UV, UV / TEXTURE_PIXEL_SIZE * birim);
	p.rgb = clamp(p.rgb * 1.14 - 0.022, 0.0, 1.0);
	COLOR = p * tint;
}
