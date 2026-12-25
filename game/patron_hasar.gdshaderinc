// Patronun hasar izleri, kopan parçanın is lekesi ve ölümde yanarak eriyiş: zirh05 ve poz_orgu ortak kullanır.
uniform vec2 kayip = vec2(0.0);
uniform float goz = 0.0;
uniform vec2 dort = vec2(0.0);
uniform float motor = 0.0;
uniform vec2 bir = vec2(0.0);
uniform vec2 iki = vec2(0.0);
uniform vec2 uc = vec2(0.0);
uniform float cokme = 0.0;
uniform vec4 uyanis = vec4(0.0);        // 12.51 uyanmış patron: gövde rengi, karışım payı
uniform vec3 uyanis_isik = vec3(1.0);   // gözlerinin ve çekirdeğinin rengi

vec3 uyandir(vec3 c){
	float en = max(c.r,max(c.g,c.b)), az = min(c.r,min(c.g,c.b));
	float parlak = smoothstep(.5,.85,en)*smoothstep(.5,.8,(en-az)/max(en,.001));
	vec3 g = mix(c,min(vec3(1.),dot(c,vec3(.299,.587,.114))*uyanis.rgb),uyanis.a);
	return mix(g,uyanis_isik*(.2+en*.9),parlak);
}

float yanik(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 h=fract(sin(vec4(dot(i,vec2(12.9,78.2)),dot(i+vec2(1.,0.),vec2(12.9,78.2)),dot(i+vec2(0.,1.),vec2(12.9,78.2)),dot(i+1.,vec2(12.9,78.2))))*43758.5);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
// iz: çatlağın rengi, kor: erirken kenarın rengi, leke_var: kopan parçanın yeri islenir.
vec4 patron_hasar(vec4 c, vec2 p, vec3 iz, vec3 kor, bool leke_var) {
	if (uyanis.a > 0.) {
		c.rgb = uyandir(c.rgb);
	}
	float d1 = distance(p,bir);
	float d2 = distance(p,iki);
	float d3 = distance(p,uc);
	float hasar = max(kayip.x*(1.0-smoothstep(5.0,29.0,d1)),kayip.y*(1.0-smoothstep(6.0,27.0,d2)));
	hasar = max(hasar,motor*(1.0-smoothstep(7.,26.,d3)));
	hasar = max(hasar,goz*(1.-smoothstep(5.,21.,distance(p,dort))));
	float cizgi = abs(sin(p.x*0.42+p.y*0.26+sin(p.y*0.68)*0.46));
	float kirik = (1.0-smoothstep(0.02,0.16,cizgi))*smoothstep(0.25,0.85,hasar);
	c.rgb *= 1.0-0.60*hasar;
	c.rgb += iz*kirik;
	if (leke_var && (kayip.x >= 1.0 || kayip.y >= 1.0 || motor>=1.)) {
		// Kopan parçanın yerinde kenarı düzensiz is lekesi
		float leke = (yanik(p*.31)-.5)*7.;
		float is = max(max(step(1.,kayip.x)*(1.-smoothstep(3.,10.,d1+leke)),step(1.,kayip.y)*(1.-smoothstep(3.,10.,d2+leke))),step(1.,motor)*(1.-smoothstep(5.,16.,d3+leke)));
		c.rgb *= mix(vec3(1.),vec3(0.21,0.12,0.10),is);
	}
	if (cokme>0.) {
		// Gövde düzensiz bir kor çizgisiyle yanarak erir.
		float k = yanik(p*.075)*.62+yanik(p*.21)*.38-(cokme*1.2-.1);
		c.rgb = mix(c.rgb,kor,(1.-smoothstep(.02,.1,k))*.9);
		c.rgb *= mix(1.,.3+.7*smoothstep(.05,.3,k),step(.1,k));
		c.a *= smoothstep(0.,.03,k);
	}
	return c;
}
