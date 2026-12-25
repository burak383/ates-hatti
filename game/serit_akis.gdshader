shader_type canvas_item;
// 12.28: kare kare çizilmiş HD patronun ara kareleri. `akis` iki kare arasındaki hareketi taşır (araclar/grafik/
// hd_oto/akis.py): bu kare ileri, sonraki kare geri kaydırılıp karıştırılır. Kenar ışığı kabuk.gdshader ile aynıdır.
#include "res://oyun/dusman/kabuk.gdshaderinc"
uniform sampler2D akis : filter_linear, repeat_disable;
uniform float adet = 1.0;
uniform float kare = 0.0;        // Sprite2D'nin çizdiği kare (UV onun hücresindedir)
uniform float faz = 0.0;         // kesirli kare numarası
uniform vec2 durus = vec2(0.0);  // yaslanma ve çömelme: ayak çizgisi (y = 0) yerinde kalır
uniform sampler2D ara : filter_linear_mipmap, repeat_disable;
uniform float ara_kare = -1.0;   // bu kareden sonrakine geçerken arada `ara` resmi görünür
varying vec4 ton;

void vertex() {
	VERTEX = vec2(VERTEX.x - durus.x * VERTEX.y, VERTEX.y * (1.0 - durus.y));
	ton = COLOR;
}

vec4 hucre(sampler2D t, float i, vec2 h) {
	h = clamp(h, vec2(0.001), vec2(0.999));
	return texture(t, vec2((i + h.x) / adet, h.y));
}

vec4 oku(sampler2D t, vec2 uv) {
	vec2 h = vec2(uv.x * adet - kare, uv.y);
	float i = floor(faz);
	float u = faz - i;
	vec4 a = hucre(t, i, h);
	if (u < 0.01) {
		return a;
	}
	if (i == ara_kare && u > 0.3 && u < 0.95) {
		return texture(ara, clamp(h, vec2(0.001), vec2(0.999)));
	}
	if (texture(akis, vec2((i + 0.5) / adet, 0.5)).r < 0.002) {     // kareler çok farklı: araya bir şey girmez
		return u < 0.5 ? a : hucre(t, mod(i + 1.0, adet), h);
	}
	vec2 g = clamp(h, 0.02, 0.98);
	vec4 f = (texture(akis, vec2((i + g.x) / adet, g.y)) * 255.0 - 128.0) / 127.0 * 0.125;
	a = hucre(t, i, h + f.xy * 2.0 * u);
	vec4 b = hucre(t, mod(i + 1.0, adet), h + f.zw * 2.0 * (1.0 - u));
	float al = mix(a.a, b.a, u);
	return vec4(mix(a.rgb * a.a, b.rgb * b.a, u) / max(al, 0.001), al);
}

void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE;
	vec4 c = oku(TEXTURE, UV);
	if (c.a > 0.05) {
		c.rgb = kapla(oku(TEXTURE, UV - vec2(0.0, p.y)), oku(TEXTURE, UV + vec2(0.0, p.y)), oku(TEXTURE, UV + vec2(p.x, 0.0)), oku(TEXTURE, UV - vec2(p.x, 0.0)), UV, p, c.rgb);
	}
	COLOR = c * ton;
}
