shader_type canvas_item;
render_mode unshaded;
// 12.31: HD görüntüyü 426x240 piksele indirir (her piksel altındaki alanın ortalaması), keskinleştirir ve renklerini azaltır.
// 32 bit: kanal başına 32 ton. 16 ve 8 bit: araclar/grafik/hd_oto/palet.py çıktısı renk tablosu (32x32x32, yan yana dilimler).
uniform int bit = 32;
uniform sampler2D palet : filter_nearest;
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

vec4 alan(sampler2D doku, vec2 uv, vec2 p) {
	vec2 k = p * 0.25;
	vec4 a = texture(doku, uv - k), b = texture(doku, uv + k), c = texture(doku, uv + vec2(k.x, -k.y)), d = texture(doku, uv + vec2(-k.x, k.y));
	float s = a.a + b.a + c.a + d.a;
	return vec4((a.rgb * a.a + b.rgb * b.a + c.rgb * c.a + d.rgb * d.a) / max(s, 0.001), s * 0.25);
}

void fragment() {
	vec2 p = vec2(1.0 / 426.0, 1.0 / 240.0);
	vec2 hucre = floor(UV / p);
	vec2 uv = (hucre + 0.5) * p;
	vec4 c = alan(TEXTURE, uv, p);
	vec3 yan = (texture(TEXTURE, uv + vec2(p.x, 0.0)).rgb + texture(TEXTURE, uv - vec2(p.x, 0.0)).rgb
			+ texture(TEXTURE, uv + vec2(0.0, p.y)).rgb + texture(TEXTURE, uv - vec2(0.0, p.y)).rgb) * 0.25;
	c.rgb += (c.rgb - yan) * (c.a > 0.9 ? 0.5 : 0.0);
	float serp = BAYER[int(mod(hucre.y, 4.0)) * 4 + int(mod(hucre.x, 4.0))] / 16.0 - 0.47;
	if (bit >= 32) {
		c.rgb = floor(c.rgb * 31.0 + 0.5 + serp * 0.5) / 31.0;
	} else {
		vec3 r = clamp(c.rgb + serp * (bit == 16 ? 0.035 : 0.075), 0.0, 1.0) * 31.0;
		r = floor(r + 0.5);
		c.rgb = textureLod(palet, vec2((r.b * 32.0 + r.r + 0.5) / 1024.0, (r.g + 0.5) / 32.0), 0.0).rgb;
	}
	COLOR = vec4(c.rgb, c.a);
}
