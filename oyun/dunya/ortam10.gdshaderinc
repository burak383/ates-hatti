// HD arazi ve bitkiler aynı dünya koordinatını kullanır. Işık örnekleri
// piksel başına değil, mevcut ağın köşelerinde hesaplanır.
uniform vec4 ortam_tonu : source_color;
uniform vec4 yansima;
uniform vec3 parilti;
uniform float hareket;
uniform float siddet;
varying vec3 dolayli;
varying float aydinlik;

vec4 ortam_isigi(vec2 p) {
	float iz = p.x + 0.45*p.y;
	float aciklik = 0.5 + 0.32*sin(iz*0.032+hareket) + 0.18*sin(iz*0.079-hareket*0.7);
	float a = smoothstep(0.16,0.91,aciklik);
	vec2 v = (p-yansima.xy)*yansima.z;
	float dusus = max(0.,1.-dot(v,v));
	vec3 c = siddet*(ortam_tonu.rgb*(a*a*0.17)
		+ parilti*yansima.w*dusus*dusus);
	return vec4(c,a);
}
