// Yönlü ışık ve girintiler kaynak görüntünün renk ve örtücülüğünden hesaplanır.
// Zaman, kamera ve kare hızı etkisizdir. Saydam kontur örnekleri silueti genişletmez.
uniform float organik = 0.0;
uniform float buyuk = 0.0;
uniform float ayrinti = 1.0;

vec3 kapla(vec4 n,vec4 s,vec4 e,vec4 w,vec2 uv,vec2 px,vec3 renk) {
	vec3 l = vec3(0.24,0.64,0.12);
	vec4 deger = vec4(dot(n.rgb,l), dot(s.rgb,l), dot(e.rgb,l), dot(w.rgb,l));
	vec4 alfa = vec4(n.a,s.a,e.a,w.a);
	deger = mix(vec4(-0.18),deger,alfa);
	float orta = dot(renk,l);
	vec2 fark = vec2(deger.z-deger.w,deger.y-deger.x);
	vec3 normal = normalize(vec3(fark*1.75,1.0));
	vec3 gunes = normalize(vec3(0.39,0.78,0.64));
	float dusen = dot(normal,gunes);
	float kenar = clamp(1.0-dot(alfa,vec4(0.25)),0.0,1.0);
	float oyuk = max(0.0,dot(deger,vec4(0.25))-orta);
	vec2 alt = fract(uv/px);
	float pah = 1.0-smoothstep(0.0,0.65,alt.y);
	float tepe = smoothstep(0.06,0.44,orta-deger.x)*pah;
	float yansi = pow(max(0.0,dot(normal,normalize(vec3(0.28,0.55,1.0)))),16.0);
	vec3 sicak = mix(vec3(1.0,0.59,0.26),vec3(1.0,0.33,0.17),organik);
	vec3 soguk = mix(vec3(0.45,0.79,1.0),vec3(0.63,0.89,0.93),organik);
	vec3 a = renk * (0.89 + 0.21*dusen);
	a *= 1.0-0.53*oyuk;
	a += (1.0-a)*soguk*(tepe*0.28 + yansi*0.13*(1.0-organik*0.66));
	a += (1.0-a)*soguk*max(0.0,dusen)*(1.0-min(alfa.x,alfa.w))*0.39;
	a += (1.0-a)*sicak*max(0.0,-normal.y)*kenar*(0.46+0.28*buyuk);
	if (ayrinti > 0.5) {
		// Obje içindeki ışık kaynaklarının bir piksel genişliğindeki yansıması.
		vec3 yan = max(max(n.rgb*n.a,s.rgb*s.a),max(w.rgb*w.a,e.rgb*e.a));
		float parilti = smoothstep(0.74,1.0,max(yan.r,max(yan.g,yan.b)));
		a += (1.0-a)*yan*parilti*(0.10+buyuk*0.07);
		vec4 dist = alfa;
		float kontur = 1.0-dot(dist,vec4(0.25));
		a += (1.0-a)*soguk*kontur*(0.07+0.08*buyuk);
		a *= 1.0-0.14*(1.0-dist.y)*alfa.y;
	}
	return clamp(a,vec3(0.0),vec3(1.0));
}
