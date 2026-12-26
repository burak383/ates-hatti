// v3.0 final picture: the game (rendered at a whole multiple of 426x240) is
// scaled to the window with "sharp bilinear" sampling (crisp, evenly sized
// pixels), and in HD-2D mode gets its finishing touches here:
//   * bloom: bright things (bullets, fire, lamps, lasers, explosions) glow
//     with a soft halo at screen resolution,
//   * a gentle colour grade (a little contrast and saturation),
//   * a vignette that darkens the corners like an old TV.
// efekt = 0 gives exactly the classic picture.
shader_type canvas_item;

uniform vec2 kaynak = vec2(426.0, 240.0);   // render target size in texels
uniform vec2 oyun = vec2(426.0, 240.0);     // the game's size in game pixels
uniform float olcek = 1.0;                  // screen pixels per texel
uniform float efekt = 0.0;                  // 0 classic .. 1 HD-2D
uniform float kenar = 0.0;                  // HD: çim, yaprak, direk gibi eğik kenarlardaki basamakları yumuşatır (FXAA)
uniform float bloom_ac = 1.0;               // v5.61: 0 = no bloom taps (ORTA quality), 1 = bloom
uniform float bloom_guc = 0.38;
uniform float bloom_esik = 0.86;
uniform float vinyet = 0.21;
uniform float doygunluk = 1.08;
uniform float kontrast = 1.025;

uniform int goz = 0;                        // 12.68 RENK GÖRÜŞÜ: 1 kırmızı, 2 yeşil, 3 mavi zayıf

// Machado (2009) ile gözün göremediği renk farkı bulunur, görebildiği kanallara taşınır.
vec3 renk_gorusu(vec3 c) {
	mat3 m = goz == 1 ? mat3(vec3(0.152, 0.115, -0.004), vec3(1.053, 0.786, -0.048), vec3(-0.205, 0.099, 1.052))
		: goz == 2 ? mat3(vec3(0.367, 0.280, -0.012), vec3(0.861, 0.673, 0.043), vec3(-0.228, 0.047, 0.969))
		: mat3(vec3(1.256, -0.078, 0.005), vec3(-0.077, 0.931, 0.691), vec3(-0.179, 0.148, 0.304));
	vec3 f = c - m * c;
	return clamp(c + (goz == 3 ? vec3(f.r + 0.7 * f.b, f.g + 0.7 * f.b, 0.0) : vec3(0.0, f.g + 0.7 * f.r, f.b + 0.7 * f.r)), 0.0, 1.0);
}

const vec2 YON0[8] = vec2[8](vec2(1.0000, 0.0000), vec2(0.7071, 0.7071), vec2(0.0000, 1.0000), vec2(-0.7071, 0.7071), vec2(-1.0000, 0.0000), vec2(-0.7071, -0.7071), vec2(-0.0000, -1.0000), vec2(0.7071, -0.7071));
const vec2 YON1[8] = vec2[8](vec2(0.9249, 0.3802), vec2(0.3852, 0.9228), vec2(-0.3802, 0.9249), vec2(-0.9228, 0.3852), vec2(-0.9249, -0.3802), vec2(-0.3852, -0.9228), vec2(0.3802, -0.9249), vec2(0.9228, -0.3852));

vec3 parlak_kisim(vec3 c) {
	float l = max(c.r, max(c.g, c.b));
	return c * clamp((l - bloom_esik) / (1.0 - bloom_esik), 0.0, 1.0);
}

float isik(sampler2D doku, vec2 uv) {
	return dot(textureLod(doku, uv, 0.0).rgb, vec3(0.299, 0.587, 0.114));
}

// FXAA 3.11: basamağın iki ucunu arar, pikseli yalnız basamağa dik kaydırır. Harflerin köşesi ve noktası yerinde kalır.
vec4 yumusat(sampler2D doku, vec2 uv, vec4 orta) {
	vec2 t = 1.0 / kaynak;
	float m = dot(orta.rgb, vec3(0.299, 0.587, 0.114));
	float k = isik(doku, uv - vec2(0.0, t.y)), g = isik(doku, uv + vec2(0.0, t.y));
	float b = isik(doku, uv - vec2(t.x, 0.0)), d = isik(doku, uv + vec2(t.x, 0.0));
	float en_cok = max(m, max(max(k, g), max(b, d))), fark = en_cok - min(m, min(min(k, g), min(b, d)));
	if (fark < max(0.05, en_cok * 0.125)) return orta;
	float kb = isik(doku, uv - t), kd = isik(doku, uv + vec2(t.x, -t.y));
	float gb = isik(doku, uv + vec2(-t.x, t.y)), gd = isik(doku, uv + t);
	float yatay = abs(kb + gb - 2.0 * b) + 2.0 * abs(k + g - 2.0 * m) + abs(kd + gd - 2.0 * d);
	float dikey = abs(kb + kd - 2.0 * k) + 2.0 * abs(b + d - 2.0 * m) + abs(gb + gd - 2.0 * g);
	bool y = yatay >= dikey;
	float a1 = y ? k : b, a2 = y ? g : d;
	float e1 = abs(a1 - m), e2 = abs(a2 - m);
	vec2 dik = y ? vec2(0.0, t.y) : vec2(t.x, 0.0), boy = y ? vec2(t.x, 0.0) : vec2(0.0, t.y);
	if (e1 >= e2) dik = -dik;
	float ort = 0.5 * (m + (e1 >= e2 ? a1 : a2)), esik = 0.25 * max(e1, e2);
	vec2 p = uv + 0.5 * dik;
	float u1 = 8.0, u2 = 8.0, s1 = 0.0, s2 = 0.0;
	for (float i = 1.0; i <= 8.0; i += 1.0) {
		if (u1 == 8.0) { s1 = isik(doku, p - boy * i) - ort; if (abs(s1) >= esik) u1 = i - 0.001; }
		if (u2 == 8.0) { s2 = isik(doku, p + boy * i) - ort; if (abs(s2) >= esik) u2 = i - 0.001; }
	}
	float u = min(u1, u2);
	if (((u1 < u2 ? s1 : s2) < 0.0) == (m < ort)) return orta;
	return texture(doku, uv + dik * (0.5 - u / (u1 + u2)));
}

void fragment() {
	vec2 texel = UV * kaynak;
	vec2 taban = floor(texel);
	vec2 ic = fract(texel) - 0.5;
	float sinir = 0.5 - 0.5 / olcek;
	vec2 f = (ic - clamp(ic, -sinir, sinir)) * olcek + 0.5;
	vec4 renk = texture(TEXTURE, (taban + f) / kaynak);
	if (kenar > 0.5) renk = yumusat(TEXTURE, (taban + f) / kaynak, renk);
	if (efekt > 0.0) {
		// bloom: three rings of 8 taps, 1.5 / 3.5 / 7 game pixels out
		// (v5.19: yönler sabit tabloda; eskiden her pikselde 24 sin/cos)
		vec3 c = renk.rgb;
		if (bloom_ac > 0.5) {
			vec3 b = parlak_kisim(renk.rgb) * 1.2;
			float top = 1.2 + 8.0 * (1.0 + 0.7 + 0.4);
			vec2 gp = 1.0 / oyun;
			for (int i = 0; i < 8; i++) {
				b += parlak_kisim(texture(TEXTURE, UV + YON0[i] * 1.5 * gp).rgb);
				b += parlak_kisim(texture(TEXTURE, UV + YON1[i] * 3.5 * gp).rgb) * 0.7;
				b += parlak_kisim(texture(TEXTURE, UV + YON0[i] * 7.0 * gp).rgb) * 0.4;
			}
			b /= top;
			c += b * bloom_guc * 1.30 * efekt * (vec3(1.0) - 0.55 * c);
		}
		// grade
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(vec3(l), c, mix(1.0, doygunluk, efekt));
		c = mix(c, (c - 0.5) * kontrast + 0.5, efekt);
		// vignette
		vec2 m = UV - 0.5;
		float d = length(m * vec2(1.0, 0.8)) * 1.6;
		c *= 1.0 - vinyet * efekt * smoothstep(0.45, 1.05, d);
		renk.rgb = c;
	}
	if (goz > 0) renk.rgb = renk_gorusu(renk.rgb);
	COLOR = renk;
}
