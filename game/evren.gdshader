shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D sahne : hint_screen_texture, filter_nearest, repeat_disable;
uniform bool arsiv;
void fragment(){
	vec3 c = textureLod(sahne, SCREEN_UV, 0.0).rgb;
	if(arsiv) {
		// Sabit palet. Mermi ve platform kenarları özgün çözünürlükte kalır.
		vec3 basamak = vec3(5.,5.,4.);
		c = floor(clamp(c*vec3(1.04,1.01,1.07),0.,1.)*basamak+0.5)/basamak;
	} else {
		float l = dot(c,vec3(.299,.587,.114));
		vec3 ton = mix(vec3(.018,.034,.075),vec3(.085,.040,.010),smoothstep(.24,.84,l));
		// Alt gölgelerde soğuk derinlik, üst aydınlıkta sıcak ışık.
		vec3 atmosfer = mix(vec3(.075,.020,-.018),vec3(-.045,.005,.085),SCREEN_UV.y);
		c = mix(vec3(l),c,1.09)+(ton+atmosfer)*4.*l*(1.-l);
	}
	COLOR = vec4(clamp(c,0.,1.),1.);
}
