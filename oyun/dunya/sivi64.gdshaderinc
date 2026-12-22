// v12.20 HD sıvılar. p: dünya konumu, h: yüzeyden derinlik (px), an: oyun saati (sn).
float sv_g(vec2 p){ p=fract(p*vec2(.1031,.1137)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float sv_n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(sv_g(i),sv_g(i+vec2(1.,0.)),f.x),mix(sv_g(i+vec2(0.,1.)),sv_g(i+1.),f.x),f.y); }
float sv_dalga(float x,float an){ return sin(x*.19+an*1.9)*.75+sin(x*.43-an*1.35)*.4+sin(x*.071+an*.8)*.5; }
vec3 sivi_su(vec2 p,float h,float an,vec3 ton){
	float l=max(ton.r,max(ton.g,ton.b));
	vec3 parlak=ton/max(l,.05);
	vec3 koyu=ton*.42+vec3(.004,.012,.03);
	vec3 c=mix(ton*1.12,koyu,smoothstep(0.,46.,h));
	vec2 q=vec2(p.x*.055,p.y*.13)+vec2(sv_n(p*.05+an*.17),sv_n(p*.045-an*.13))*1.5;
	float ag=abs(sv_n(q*1.7+vec2(an*.22,0.))-.5)*2.;
	c+=parlak*pow(1.-ag,7.)*.26*exp(-h*.045);
	float serit=sv_n(vec2(p.x*.045+an*.5,p.y*.62));
	c+=parlak*smoothstep(.70,.86,serit)*.13*exp(-h*.02);
	c+=mix(parlak,vec3(1.),.45)*(exp(-h*h*1.3)*.62+exp(-abs(h-2.6)*1.6)*.14);
	return c;
}
vec3 sivi_lav(vec2 p,float h,float an,vec3 ton){
	float l=max(ton.r,max(ton.g,ton.b));
	vec3 r=ton/max(l,.05);
	vec2 q=p*vec2(.06,.085)+vec2(an*.07,-an*.045);
	q+=vec2(sv_n(q*1.3+an*.06),sv_n(q*1.1+7.3))*1.5;
	float n=sv_n(q)*.62+sv_n(q*2.7)*.27+sv_n(q*6.)*.11;
	float damar=1.-smoothstep(.0,.17,abs(n-.5));
	vec3 kabuk=r*vec3(.50,.26,.22)*(.6+.7*n);
	vec3 kor=mix(r,vec3(1.,.88,.42),.16+.34*damar);
	vec3 c=mix(kabuk,r*.95,smoothstep(.36,.66,n));
	c=mix(c,kor,damar*.7);
	c=mix(kor,c,smoothstep(0.,5.+2.*n,h));
	c+=vec3(1.,.9,.6)*exp(-h*h*1.1)*.5;
	return c;
}
