// Patron ışını (HD): beyaz çekirdek, yumuşak hale, boyunca akan dalga.
shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float d = abs(UV.y - 0.5) * 2.0;
	float dalga = 0.88 + 0.12 * sin(UV.x * 70.0 - TIME * 38.0);
	COLOR = vec4(mix(COLOR.rgb, vec3(1.0), 0.85 * smoothstep(0.42, 0.05, d)), pow(1.0 - d, 1.4) * 1.5 * dalga * COLOR.a);
}
