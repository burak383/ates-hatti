shader_type canvas_item;
// 12.51: karanlık bölge (perde3.gd). isik: x, y, yarıçap, güç; fener: x, y, yön, açık.
render_mode unshaded;
uniform vec4 isik[20];
uniform vec4 fener[2];
uniform float koyu = 0.0;
varying vec2 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	float a = 0.0;
	for (int i = 0; i < 20; i++) {
		if (isik[i].w > 0.0) {
			float u = distance(p, isik[i].xy) / isik[i].z;
			a = max(a, isik[i].w * (1.0 - smoothstep(0.25, 1.0, u)));
		}
	}
	for (int i = 0; i < 2; i++) {
		if (fener[i].w > 0.0) {
			vec2 d = (p - fener[i].xy) * vec2(fener[i].z, 1.0);
			float huni = 1.0 - smoothstep(0.26, 0.52, abs(d.y - 2.0) / max(d.x + 14.0, 1.0));
			a = max(a, 0.92 * huni * step(0.0, d.x + 14.0) * (1.0 - smoothstep(110.0, 236.0, d.x)));
		}
	}
	COLOR = vec4(0.004, 0.018, 0.032, koyu * (1.0 - a));
}
