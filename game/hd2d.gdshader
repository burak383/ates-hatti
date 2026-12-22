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

const vec2 YON0[8] = vec2[8](vec2(1.0000, 0.0000), vec2(0.7071, 0.7071), vec2(0.0000, 1.0000), vec2(-0.7071, 0.7071), vec2(-1.0000, 0.0000), vec2(-0.7071, -0.7071), vec2(-0.0000, -1.0000), vec2(0.7071, -0.7071));
const vec2 YON1[8] = vec2[8](vec2(0.9249, 0.3802), vec2(0.3852, 0.9228), vec2(-0.3802, 0.9249), vec2(-0.9228, 0.3852), vec2(-0.9249, -0.3802), vec2(-0.3852, -0.9228), vec2(0.3802, -0.9249), vec2(0.9228, -0.3852));

vec3 parlak_kisim(vec3 c) {
	float l = max(c.r, max(c.g, c.b));
	return c * clamp((l - bloom_esik) / (1.0 - bloom_esik), 0.0, 1.0);
}

vec4 yumusat(sampler2D doku, vec2 uv, vec4 orta) {
	const vec3 L = vec3(0.299, 0.587, 0.114);
	vec2 t = 1.0 / kaynak;
	float a = dot(texture(doku, uv + vec2(-t.x, -t.y)).rgb, L), b = dot(texture(doku, uv + vec2(t.x, -t.y)).rgb, L);
	float c = dot(texture(doku, uv + vec2(-t.x, t.y)).rgb, L), d = dot(texture(doku, uv + t).rgb, L), m = dot(orta.rgb, L);
	float en_az = min(m, min(min(a, b), min(c, d))), en_cok = max(m, max(max(a, b), max(c, d)));
	if (en_cok - en_az < max(0.04, en_cok * 0.12)) return orta;
	vec2 y = vec2((c + d) - (a + b), (a + c) - (b + d));
	y = clamp(y / (min(abs(y.x), abs(y.y)) + max((a + b + c + d) * 0.03125, 0.0078)), -8.0, 8.0) * t;
	vec4 dar = 0.5 * (texture(doku, uv - y / 6.0) + texture(doku, uv + y / 6.0));
	vec4 genis = 0.5 * dar + 0.25 * (texture(doku, uv - y * 0.5) + texture(doku, uv + y * 0.5));
	float g = dot(genis.rgb, L);
	return g < en_az || g > en_cok ? dar : genis;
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
	COLOR = renk;
}
