// v3.0 depth layer (game/isik.gd): drawn between a level's background and
// its playfield. It softens the background a little (depth of field) and
// lays the theme's haze over it, thicker toward the ground, so the platforms
// and soldiers in front stand out.
shader_type canvas_item;

uniform sampler2D ekran : hint_screen_texture, filter_linear;
uniform vec4 sis_renk : source_color = vec4(0.2, 0.15, 0.25, 1.0);
uniform float sis = 0.2;
uniform float bulanik = 0.7;      // blur radius in game pixels
uniform vec2 oyun = vec2(426.0, 240.0);

void fragment() {
	// Beş örnekle merkez ve dört köşeyi yumuşat. Ön plan kendi netliğini korur.
	vec2 p = 0.78 * bulanik / oyun;
	vec3 c = texture(ekran, SCREEN_UV).rgb * 0.36;
	c += texture(ekran, SCREEN_UV + p).rgb * 0.16;
	c += texture(ekran, SCREEN_UV - p).rgb * 0.16;
	c += texture(ekran, SCREEN_UV + vec2(p.x, -p.y)).rgb * 0.16;
	c += texture(ekran, SCREEN_UV + vec2(-p.x, p.y)).rgb * 0.16;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float yakin = smoothstep(0.24, 0.80, SCREEN_UV.y);
	c = mix(c, vec3(l), 0.04 + 0.10 * yakin);
	c = c * (1.0 - 0.12 * yakin) + vec3(0.008, 0.016, 0.042) * (1.0 - l);
	float h = mix(0.55, 1.0, SCREEN_UV.y);
	c = mix(c * (1.0 - sis * 0.35), sis_renk.rgb, sis * h);
	COLOR = vec4(c, 1.0);
}
