shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 13.9: resmin sığmadığı kenarlar resmin aynasıyla sürer; bulanık, uzaklaştıkça koyu.
uniform sampler2D resim : filter_linear, repeat_disable;
uniform vec4 yer = vec4(0.0, 0.0, 1.0, 1.0);      // resmin penceredeki yeri ve boyu
varying vec2 p;
void vertex() {
	p = (VERTEX - yer.xy) / yer.zw;
}
void fragment() {
	vec2 tasan = max(-p, p - 1.0);
	float uzak = max(tasan.x, tasan.y);
	vec2 uv = 1.0 - abs(1.0 - abs(p));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 40; i++) {
		float u = float(i) * 2.39996;
		c += textureLod(resim, uv + vec2(cos(u), sin(u) * 1.775) * (0.02 + 0.04 * smoothstep(0.0, 0.05, uzak)) * sqrt((float(i) + 0.5) / 40.0), 0.0).rgb;
	}
	COLOR = vec4(c / 40.0 * mix(0.95, 0.5, smoothstep(0.0, 0.16, uzak)), 1.0);
}
