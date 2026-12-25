shader_type canvas_item;
// Fotoğraf modunun renk tonu: ekranın altındaki resmi okur. 0 kendi rengi, 1 sıcak, 2 soğuk, 3 siyah beyaz, 4 sinema.
uniform sampler2D ekran : hint_screen_texture, filter_linear;
uniform int ton = 0;

void fragment() {
	vec3 c = texture(ekran, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	if (ton == 1) {
		c = mix(vec3(l), c, 1.12) * vec3(1.10, 1.0, 0.84) + vec3(0.02, 0.008, 0.0);
	} else if (ton == 2) {
		c = mix(vec3(l), c, 0.92) * vec3(0.86, 0.98, 1.14);
	} else if (ton == 3) {
		c = vec3(smoothstep(0.02, 0.92, l));
	} else if (ton == 4) {
		c = mix(vec3(l), c, 0.88);
		c = mix(c * vec3(0.82, 1.0, 1.08), c * vec3(1.12, 1.0, 0.86), smoothstep(0.15, 0.75, l));
		c = c * 1.08 - 0.03;
	}
	if (ton > 0) {
		vec2 u = UV - 0.5;
		c *= 1.0 - dot(u, u) * (ton == 4 ? 0.9 : 0.35);
	}
	if (ton == 4 && abs(UV.y - 0.5) > 0.418) {      // 2,39:1 bant
		c = vec3(0.0);
	}
	COLOR = vec4(c, 1.0);
}
