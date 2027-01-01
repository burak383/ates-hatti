// Kaya çizimini bölümün iki tonuna çevirir.
shader_type canvas_item;
uniform vec3 dip;
uniform vec3 tepe;
void fragment(){
	float l = dot(COLOR.rgb,vec3(.28,.57,.15));
	float maske = smoothstep(.03,.95,l);
	vec3 c = mix(dip,tepe,maske);
	c += tepe * smoothstep(.64,.96,l) * (1.-UV.y)*.36;
	COLOR.rgb = c*(1.-.36*smoothstep(.58,1.,UV.y));
}
