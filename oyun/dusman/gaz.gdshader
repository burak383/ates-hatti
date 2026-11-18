// v5.20: zehirli gaz bulutu. Hazır paketteki bulut tek renk düz bir
// lekeydi; piksel piksel kaynayan açık-koyu kıvrımlar ve saydamlık ekler.
shader_type canvas_item;

varying vec2 yerel;

void vertex() {
	yerel = VERTEX;
}

float rast(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float gurultu(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rast(i), rast(i + vec2(1.0, 0.0)), f.x),
		mix(rast(i + vec2(0.0, 1.0)), rast(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(yerel);                    // oyun pikseli
	float t = floor(TIME * 10.0) / 10.0;
	float n = gurultu(p / 9.0 + vec2(t * 0.6, -t * 0.9)) * 0.65
		+ gurultu(p / 4.0 + vec2(-t * 1.1, t * 0.4)) * 0.35;
	n = floor(n * 4.0) / 3.0;                 // dört ton: piksel çizim gibi
	vec3 koyu = vec3(0.13, 0.34, 0.18);
	vec3 acik = vec3(0.42, 0.70, 0.30);
	vec3 renk = mix(koyu, acik, clamp(n, 0.0, 1.0));
	COLOR = vec4(renk, c.a * COLOR.a * (0.7 + 0.5 * n));
}
