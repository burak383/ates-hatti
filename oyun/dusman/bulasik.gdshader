// v5.25: Kovan'ın ele geçirdiği makine. Karenin üstünde nabız gibi atan
// mor et lekeleri ve yeşilimsi kenarları (sprite'ın yerel pikselinde,
// kare kare; düşmanla birlikte hareket eder).
shader_type canvas_item;
#include "res://game/piksel_hd.gdshaderinc"
#include "res://oyun/dusman/kabuk.gdshaderinc"
uniform bool hd_kabuk = false;

uniform float tohum = 0.0;

varying vec2 yerel;
varying vec4 tonu;

void vertex() {
	yerel = VERTEX * length(MODEL_MATRIX[0].xy);   // büyük HD doku küçük ölçekle çizilir: leke boyu oyun pikselinde kalsın
	tonu = COLOR;
}

float karma(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + tohum) * 43758.5453);
}

float gurultu(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(karma(i), karma(i + vec2(1.0, 0.0)), f.x),
		mix(karma(i + vec2(0.0, 1.0)), karma(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	bool pik = hd_kabuk && ph_buyuk(TEXTURE,UV);
	vec4 c = hd_kabuk ? piksel_hd(TEXTURE,UV,0) : texture(TEXTURE, UV);
	vec3 col = c.rgb;
	if (c.a > 0.5) {
		vec2 p = hd_kabuk ? yerel : floor(yerel);
		float n = gurultu(p / 4.5 + vec2(0.0, TIME * 0.35));
		float nabiz = 0.75 + 0.25 * sin(TIME * 5.0 + tohum);
		float l = dot(c.rgb, vec3(0.33));
		if (l > 0.06) {
			if (n > 0.67) {
				vec3 et = mix(vec3(0.55, 0.10, 0.45), vec3(0.95, 0.35, 0.75), l) * nabiz;
				col = mix(col, et, 0.85);
			} else if (n > 0.62) {
				col = mix(col, vec3(0.55, 0.95, 0.35) * nabiz, 0.6);
			}
		}
	}
	if (hd_kabuk && c.a > 0.05) {
		if (pik) {
			col = kapla(ph_yumusak(TEXTURE,UV-vec2(0.,TEXTURE_PIXEL_SIZE.y)),ph_yumusak(TEXTURE,UV+vec2(0.,TEXTURE_PIXEL_SIZE.y)),ph_yumusak(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)),ph_yumusak(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,0.)),TEXTURE_PIXEL_SIZE*.55,TEXTURE_PIXEL_SIZE,col);
		} else {
			col = kapla(texture(TEXTURE,UV-vec2(0.,TEXTURE_PIXEL_SIZE.y)),texture(TEXTURE,UV+vec2(0.,TEXTURE_PIXEL_SIZE.y)),texture(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)),texture(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,0.)),UV,TEXTURE_PIXEL_SIZE,col);
		}
	}
	COLOR = vec4(col, c.a) * tonu;
}
