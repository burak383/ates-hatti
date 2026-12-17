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
uniform bool atil_izi = false;
uniform bool ikinci = false;
// v5.41: görünüm paleti (Kamuflaj, Mor Muhafız): kaynak renk -> hedef renk (tam eşleşme).
// Gri silah pikselleri paletten etkilenmez; silah boyası paletten ÖNCE, özgün renge bakar.
uniform int palet_n = 0;
uniform vec3 palet_a[24];
uniform vec3 palet_b[24];
// v5.41: iki oyuncu aynı görünümü seçtiyse ikincisinin tonu bu kadar (0..1) döner
// v5.56: metal kenar parıltısı (Öncü-07): saydam komşusu olan koyu pikseller hafif açılır
uniform float kenar = 0.0;
uniform float ton_kaydir = 0.0;
// v5.41: KARAKTER SEÇ'te kilitli görünümün gri silüeti
uniform bool siluet = false;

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
	if (palet_n > 0 && !boyandi && c.a > 0.5) {
		for (int i = 0; i < 24; i++) {
			if (i >= palet_n) break;
			vec3 d = abs(c.rgb - palet_a[i]);
			if (d.r < 0.012 && d.g < 0.012 && d.b < 0.012) {
				col = palet_b[i];
				break;
			}
		}
	}
	if (kenar > 0.0 && !boyandi && c.a > 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float en = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
				min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		float ll = (col.r + col.g + col.b) / 3.0;
		if (en < 0.5 && ll < 0.4) {
			col = mix(col, vec3(0.50, 0.55, 0.64), kenar);
		}
	}
	if (ton_kaydir > 0.0 && !boyandi) {
		vec3 h2 = hsv(col);
		if (h2.y > 0.22) {
			h2.x = fract(h2.x + ton_kaydir);
		}
		col = rgb(h2);
	}
	if (ikinci && !boyandi) {
		vec3 h = hsv(col);
		if (h.y > 0.22) {
			if (h.x > 0.5 && h.x < 0.8) h.x -= 0.27;          // mavi -> yeşil
			else if (h.x < 0.06 || h.x > 0.93) h.x = 0.12;     // kırmızı -> sarı
		}
		col = rgb(h);
	}
	// Omuz ve baş üstünde soğuk kenar ışığı. Alt konturu koru.
	if (!siluet && !boyandi && c.a > 0.5) {
		float ust = 1.0 - texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		float k = smoothstep(0.08, 0.35, max(col.r, max(col.g, col.b)));
		col += (vec3(1.0) - col) * vec3(0.20, 0.29, 0.38) * ust * k;
	}
	if (siluet) {
		float ll = (col.r + col.g + col.b) / 3.0;
		col = vec3(0.10 + 0.32 * ll) * vec3(0.92, 0.92, 1.08);
	}
	// Atlama izinin düz kesilen mavi-beyaz kenarını piksel şeritlere ayır.
	if (atil_izi && UV.x < 0.32 && c.b > 0.68 && c.g > 0.51 && c.r > 0.33) {
		float satir = floor(UV.y / TEXTURE_PIXEL_SIZE.y);
		float pay = mod(satir * 5.0, 7.0) / 36.0;
		c.a *= smoothstep(pay, 0.31, UV.x);
	}
	COLOR = vec4(col, c.a) * tonu;
}
