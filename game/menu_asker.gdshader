shader_type canvas_item;
// Ana menünün ve HAZIRLIK'ın askeri: pelerin rüzgârda dalgalanır, kıyafet seçilen kahramana uyar.
#include "res://game/kahraman.gdshaderinc"
#include "res://game/silah.gdshaderinc"
uniform sampler2D pelerin : filter_linear;   // 0 gövde .. 1 pelerinin ucu
uniform float an;
uniform float acik = 1.0;                    // 0: kilitli kahraman, koyu gölge
uniform vec4 hale : source_color = vec4(0.0);// kenar ışığı (Hayalet)
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float g = texture(pelerin, UV).r;
	vec2 uv = UV + g * vec2(0.010 * sin(an * 1.9 - UV.x * 9.0), 0.028 * sin(an * 2.3 - UV.x * 11.0 + UV.y * 3.0));
	vec4 p = texture(TEXTURE, uv);
	p.rgb = kahraman(p.rgb, UV * vec2(96.0, 99.0), step(UV.y, 0.17));
	p.rgb = silah_boya(p.rgb, uv, UV * vec2(48.0, 49.5));
	if (hale.a > 0.0) {
		float ic = 0.0;
		for (int i = 0; i < 12; i++) {
			float ac = float(i) * 2.0944;
			ic += texture(TEXTURE, uv + vec2(cos(ac), sin(ac)) * 0.004 * float(1 + i / 3)).a / 12.0;
		}
		p.rgb += hale.rgb * smoothstep(0.0, 0.75, 1.0 - ic) * p.a * hale.a * 1.4;
		p.a *= 1.0 - g * 0.55 * (0.7 + 0.3 * sin(an * 2.0 + UV.y * 26.0));      // pelerinin ucu görünmezliğe karışır
	}
	p.rgb = mix(vec3(0.05, 0.075, 0.13) + p.rgb * 0.08, clamp(p.rgb * 1.14 - 0.022, 0.0, 1.0), acik);
	COLOR = vec4(p.rgb, p.a) * tint;
}
