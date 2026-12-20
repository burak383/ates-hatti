shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D sahne : hint_screen_texture, filter_nearest, repeat_disable;
uniform bool arsiv;
uniform bool ucuz;
uniform float su[28];
uniform float kay;
uniform float an;
uniform vec4 isik[8];
vec3 parlak(vec2 uv) {
	vec3 f=textureLod(sahne,uv,0.).rgb;
	return f*smoothstep(.63,1.,max(max(f.r,f.g),f.b));
}
void fragment(){
	vec3 c = textureLod(sahne, SCREEN_UV, 0.0).rgb;
	if(arsiv) {
		// Sabit palet. Mermi ve platform kenarlarÃ„Â± ÃƒÂ¶zgÃƒÂ¼n ÃƒÂ§ÃƒÂ¶zÃƒÂ¼nÃƒÂ¼rlÃƒÂ¼kte kalÃ„Â±r.
		vec3 basamak = vec3(5.,5.,4.);
		c = floor(clamp(c*vec3(1.04,1.01,1.07),0.,1.)*basamak+0.5)/basamak;
	} else {
		vec2 p=SCREEN_UV*vec2(426.,240.);
		vec2 x=vec2(SCREEN_PIXEL_SIZE.x,0.);
		vec2 y=vec2(0.,SCREEN_PIXEL_SIZE.y);
		vec3 ust=textureLod(sahne,SCREEN_UV-y,0.).rgb;
		vec3 alt=textureLod(sahne,SCREEN_UV+y,0.).rgb;
		vec3 sol=textureLod(sahne,SCREEN_UV-x,0.).rgb;
		vec3 sag=textureLod(sahne,SCREEN_UV+x,0.).rgb;
		vec3 w=vec3(.299,.587,.114);
		float l=dot(c,w);
		float rim=dot(alt-ust+(sag-sol)*.43,w);
		vec3 blur=(sol+sag+ust+alt)*.25;
		vec3 ton=mix(vec3(.014,.026,.09),vec3(.98,.85,.58),l);
		c=mix(c,ton,.12);
		c=mix(vec3(l),c,1.19);
		c+=clamp(c-blur,vec3(-.25),vec3(.25))*.22;
		c+=vec3(.13,.33,.43)*max(0.,rim)*smoothstep(.09,.27,l);
		c*=1.+min(0.,rim)*.28;
		c+=vec3(.018,.033,.105)*(1.-smoothstep(.1,.52,l));
		if(!ucuz){
			vec3 bloom=parlak(SCREEN_UV+3.*x)+parlak(SCREEN_UV-3.*x)+parlak(SCREEN_UV+3.*y)+parlak(SCREEN_UV-3.*y);
			bloom+=.6*(parlak(SCREEN_UV+7.*x)+parlak(SCREEN_UV-7.*x)+parlak(SCREEN_UV+6.*y)+parlak(SCREEN_UV-6.*y));
			c+=(1.-c)*bloom*.074;
		}
		for(int i=0;i<8;i++){
			vec4 a=isik[i];
			if(a.w>.5){
				vec2 d=p-a.xy;
				bool actor=a.z==1.;
				float r=dot(d,d);
				vec3 tint=a.z>1.5?vec3(1.,.21,.025):vec3(.045,.62,1.);
				float gain=actor?.26:.63;
				c+=(1.-c)*tint*gain*max(.0,1.-r/1369.)/(1.+r*(actor?.004:.028));
				if(actor && a.w>1.5){
					vec2 shadow=(d-vec2(.0,23.))/vec2(15.,2.4);
					c*=1.-.38*max(.0,1.-dot(shadow,shadow));
				}
			}
		}
		float h=su[clamp(int((p.x+kay)/16.),0,27)];
		float derin=p.y-h;
		if(derin>=0. && derin<65. && c.b>c.r+.1 && c.b>c.g){
			float dalga=sin(p.y*1.21+an*2.+p.x*.038)+.42*sin(p.x*.1+an*1.8);
			vec2 rnd=vec2(p.x+dalga*min(derin*.35,5.),h-derin*1.65+dalga*1.8);
			vec3 yansi=textureLod(sahne,rnd/vec2(426.,240.),0.).rgb;
			float kenar=1.-smoothstep(0.,62.,derin);
			c=mix(c,yansi*vec3(.76,.91,1.),kenar*.64);
			c+=vec3(.33,.7,.78)*kenar*smoothstep(1.12,1.42,dalga)*.7;
		}
		vec2 uv=SCREEN_UV-.5;
		c*=1.055-.61*dot(uv,uv);
	}
	COLOR=vec4(clamp(c,0.,1.),1.);
}
