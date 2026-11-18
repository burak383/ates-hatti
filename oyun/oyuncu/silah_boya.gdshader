// v5.19: oyuncunun karesi için tek malzeme.
// 1) Elindeki silahı silahın rengine boyar. Karede silahın gri pikselleri
//    kemerle aynı renkte; o yüzden yalnız namlu çizgisinin (a -> b,
//    sprite'ın yerel pikselinde) çevresindeki gri pikseller boyanır.
//    Parlaklık korunur: koyu gri koyu renge, açık gri açık renge gider.
// 2) ikinci = true: 2. oyuncunun renkleri (mavi -> yeşil, kırmızı -> sarı;
//    eski OyuncuGorunum.ikinci_renk gölgelendiricisi).
shader_type canvas_item;

uniform vec2 a = vec2(0.0);          // namlunun ucu
uniform vec2 b = vec2(0.0);          // silahın arkası
uniform float kalinlik = 3.5;
uniform vec4 renk : source_color = vec4(1.0);
uniform float guc = 0.0;             // 0 = boyama yok
uniform bool ikinci = false;

varying vec2 yerel;
varying vec4 tonu;

void vertex() {
	yerel = VERTEX;
	tonu = COLOR;
}

vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

float seg_uzaklik(vec2 p, vec2 s0, vec2 s1) {
	vec2 d = s1 - s0;
	float t = clamp(dot(p - s0, d) / max(dot(d, d), 0.0001), 0.0, 1.0);
	return length(p - (s0 + d * t));
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 col = c.rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float l = (c.r + c.g + c.b) / 3.0;
	bool boyandi = false;
	if (guc > 0.0 && c.a > 0.5 && mx - mn < 0.16 && l > 0.12) {
		vec2 p = floor(yerel) + vec2(0.5);
		if (seg_uzaklik(p, a, b) < kalinlik) {
			vec3 koyu = renk.rgb * 0.38;
			vec3 orta = renk.rgb * 0.72;
			vec3 acik = mix(renk.rgb, vec3(1.0), 0.45);
			vec3 yeni = l < 0.3 ? koyu : (l < 0.5 ? orta : acik);
			col = mix(col, yeni, guc);
			boyandi = true;
		}
	}
	if (ikinci && !boyandi) {
		vec3 h = hsv(col);
		if (h.y > 0.22) {
			if (h.x > 0.5 && h.x < 0.8) h.x -= 0.27;          // mavi -> yeşil
			else if (h.x < 0.06 || h.x > 0.93) h.x = 0.12;     // kırmızı -> sarı
		}
		col = rgb(h);
	}
	COLOR = vec4(col, c.a) * tonu;
}
