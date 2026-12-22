shader_type canvas_item;
uniform vec4 mavi_alan;
uniform vec4 kizil_alan;
uniform vec4 mavi_ton: source_color;
uniform vec4 kizil_ton: source_color;

float alan(vec2 p, vec4 r){
	vec2 kenar = min(p-r.xy,r.zw-p);
	return smoothstep(0.0,2.0,min(kenar.x,kenar.y));
}

void fragment(){
	vec3 c = COLOR.rgb;
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float red = smoothstep(.04,.25,c.r-max(c.g,c.b));
	float blue = smoothstep(.03,.22,c.b-max(c.r,c.g));
	red *= 1.0-smoothstep(.11,.25,c.g-c.b);
	red *= 1.0-smoothstep(.15,.33,c.b-c.g);
	blue *= smoothstep(.01,.08,c.b-c.r);
	blue *= 1.0-smoothstep(.35,.62,c.g);
	red *= 1.0-smoothstep(.28,.5,c.g/max(.01,c.r));
	if (kizil_alan.x == 147.0) {
		float bas = length((p-vec2(163.,24.))/vec2(13.,14.));
		float govde = length((p-vec2(164.,52.))/vec2(17.,24.));
		float bacak = length((p-vec2(174.,91.))/vec2(20.,30.));
		red *= 1.0-smoothstep(.9,1.0,min(bas,min(govde,bacak)));
	}
	if (kizil_alan.x == 94.0) {
		float bas = length((p-vec2(111.,52.))/vec2(8.,9.));
		float govde = length((p-vec2(110.,74.))/vec2(15.,18.));
		float bacak = length((p-vec2(111.,104.))/vec2(16.,22.));
		red *= 1.0-smoothstep(.9,1.0,min(bas,min(govde,bacak)));
	}
	float v = max(c.r,c.b);
	float gri = min(c.g,min(c.r,c.b));
	vec3 parlak = vec3(gri*.72);
	COLOR.rgb = mix(c, mavi_ton.rgb*v+parlak, alan(p,mavi_alan)*blue);
	COLOR.rgb = mix(COLOR.rgb, kizil_ton.rgb*v+parlak, alan(p,kizil_alan)*red);
}
