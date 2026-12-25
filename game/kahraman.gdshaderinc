// 12.35: kahramanın kıyafeti. Çizim tektir (kızıl pelerinli asker); renk kütlelerine göre boyanır:
// kızıl yerler `ton`, açık gri zırh `zirh`, koyu kumaş `kumas`, mavi vizör `vizor`. Alfa: boyanın gücü.
uniform vec4 ton : source_color = vec4(0.09, 0.49, 1.0, 1.0);
uniform vec4 zirh : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 kumas : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 vizor : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float leke = 0.0;       // kamuflaj deseni

float kh_ses(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// c: çizimin rengi, yer: desenin yapıştığı yer (birim), bas: 1 baş bölgesi (vizör yalnız orada aranır)
vec3 kahraman(vec3 c, vec2 yer, float bas) {
	float enb = max(c.r, max(c.g, c.b)), enk = min(c.r, min(c.g, c.b));
	float k = smoothstep(0.025, 0.23, c.r - max(c.g, c.b));
	float isik = dot(c, vec3(0.3, 0.55, 0.15));
	float gri = (1.0 - k) * (1.0 - smoothstep(0.10, 0.22, enb - enk));
	float acik = gri * smoothstep(0.30, 0.46, isik), koyu = gri * (1.0 - smoothstep(0.26, 0.42, isik));
	float v = bas * smoothstep(0.05, 0.16, c.b - c.r) * smoothstep(0.24, 0.42, c.b);
	float l = leke > 0.0 ? smoothstep(0.44, 0.52, kh_ses(yer * 0.21)) * 0.55 + smoothstep(0.52, 0.60, kh_ses(yer * 0.27 + 40.0)) * 0.45 : 0.0;
	vec3 t = ton.rgb * mix(1.0, 0.36 + 0.75 * l, leke);
	vec3 r = mix(c, t * c.r + vec3(enk * 0.66), k * ton.a);
	r = mix(r, zirh.rgb * isik * mix(1.35, 0.62 + 1.0 * l, leke), acik * zirh.a);
	r = mix(r, kumas.rgb * isik * 2.1, koyu * kumas.a);
	return mix(r, vizor.rgb * (0.25 + isik * 2.6), v * vizor.a);
}
