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
uniform float bloom_guc = 0.55;
uniform float bloom_esik = 0.62;
uniform float vinyet = 0.28;
uniform float doygunluk = 1.08;
uniform float kontrast = 1.05;

vec3 parlak_kisim(vec3 c) {
	float l = max(c.r, max(c.g, c.b));
	return c * clamp((l - bloom_esik) / (1.0 - bloom_esik), 0.0, 1.0);
}

void fragment() {
	vec2 texel = UV * kaynak;
	vec2 taban = floor(texel);
	vec2 ic = fract(texel) - 0.5;
	float sinir = 0.5 - 0.5 / olcek;
	vec2 f = (ic - clamp(ic, -sinir, sinir)) * olcek + 0.5;
	vec4 renk = texture(TEXTURE, (taban + f) / kaynak);
	if (efekt > 0.0) {
		// bloom: three rings of 8 taps, 1.5 / 3.5 / 7 game pixels out
		vec3 b = parlak_kisim(renk.rgb) * 1.2;
		float top = 1.2;
		vec2 gp = 1.0 / oyun;
		for (int halka = 0; halka < 3; halka++) {
			float r = halka == 0 ? 1.5 : (halka == 1 ? 3.5 : 7.0);
			float w = halka == 0 ? 1.0 : (halka == 1 ? 0.7 : 0.4);
			for (int i = 0; i < 8; i++) {
				float a = float(i) * 0.785398 + float(halka) * 0.39;
				vec2 o = vec2(cos(a), sin(a)) * r * gp;
				b += parlak_kisim(texture(TEXTURE, UV + o).rgb) * w;
				top += w;
			}
		}
		b /= top;
		vec3 c = renk.rgb + b * bloom_guc * 2.2 * efekt;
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
