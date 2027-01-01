// 13.3: silah kaplaması. Maskeyi silah_maske.py üretir; tüfeğin ışığı korunur, rengi `silah` olur. kahraman.gdshaderinc'ten sonra eklenir.
uniform sampler2D silah_maske : hint_default_black, filter_linear_mipmap;
uniform vec4 silah : source_color = vec4(0.0);
uniform vec4 silah2 : source_color = vec4(0.0);   // desenin ikinci rengi
uniform int silah_desen = 0;                      // 1 leke, 2 çizgi

// yer: birim, silahla birlikte dönmez; desen bu yüzden karakterin ölçüsündedir
vec3 silah_boya(vec3 c, vec2 uv, vec2 yer) {
	if (silah.a == 0.0) return c;
	float g = texture(silah_maske, uv).r, isik = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 t = silah.rgb;
	if (silah_desen == 1) t = mix(t, silah2.rgb, smoothstep(0.46, 0.54, kh_ses(yer * 0.62)));
	if (silah_desen == 2) t = mix(t, silah2.rgb, smoothstep(0.1, 0.35, sin(yer.x * 1.9 + yer.y * 0.9 + kh_ses(yer * 0.5) * 4.0)));
	vec3 b = t * (0.16 + isik * 1.9) + vec3(smoothstep(0.45, 0.95, isik) * 0.45);
	return mix(c, b, g * silah.a);
}
