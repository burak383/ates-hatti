// v12.20: piksel çizimleri HD görünümde yumuşak kenarlı gösterir.
// Kenarlar xBR kuralıyla (Hyllian, seviye 2) eğilir, iç tonlar iki yanlı süzgeçle yumuşar.
// Doku zaten ekrandan ayrıntılıysa (HD çizim, yazı) ya da düz renkse dokunmaz.
// Düşük kalitede yalnız yumuşatma: komşu okuması 21 yerine 9.
uniform bool ph_hafif = false;
const vec3 PH_L = vec3(.45,.75,.35);
float ph_v(vec4 c){ return dot(c.rgb,PH_L)+c.a*1.4; }
vec4 ph_v4(vec4 a,vec4 b,vec4 c,vec4 d){ return vec4(ph_v(a),ph_v(b),ph_v(c),ph_v(d)); }
vec4 ph_ayri(vec4 a,vec4 b){ return step(vec4(.045),abs(a-b)); }
vec4 ph_uzak(vec4 a,vec4 b,vec4 c,vec4 d,vec4 e,vec4 f,vec4 g,vec4 h){
	return abs(a-b)+abs(a-c)+abs(d-e)+abs(d-f)+4.*abs(g-h);
}
vec4 ph_al(sampler2D t,ivec2 k,ivec2 lo,ivec2 hi){
	vec4 c=texelFetch(t,clamp(k,lo,hi),0);
	return vec4(c.rgb*c.a,c.a);
}
// karo > 0: karo atlası (kenar dolgulu, hücre = karo+2); komşu karoya taşmaz.
vec4 piksel_hd(sampler2D t,vec2 uv,int karo){
	ivec2 boy=textureSize(t,0);
	vec2 p=uv*vec2(boy);
	vec2 fw=max(abs(dFdx(p)),abs(dFdy(p)));
	float adim=max(fw.x,fw.y);
	if(boy.x<=4 || adim>.45) return texture(t,uv);
	ivec2 k=ivec2(floor(p));
	vec2 f=p-vec2(k);
	ivec2 lo=ivec2(0),hi=boy-1;
	if(karo>0){
		ivec2 h=k/(karo+2);
		lo=h*(karo+2)+1;
		hi=lo+karo-1;
	}
	vec4 M=ph_al(t,k,lo,hi);
	vec4 A=ph_al(t,k+ivec2(-1,-1),lo,hi),B=ph_al(t,k+ivec2(0,-1),lo,hi),C=ph_al(t,k+ivec2(1,-1),lo,hi);
	vec4 D=ph_al(t,k+ivec2(-1,0),lo,hi),F=ph_al(t,k+ivec2(1,0),lo,hi);
	vec4 G=ph_al(t,k+ivec2(-1,1),lo,hi),H=ph_al(t,k+ivec2(0,1),lo,hi),I=ph_al(t,k+ivec2(1,1),lo,hi);
	vec4 b=ph_v4(B,D,H,F),c=ph_v4(C,A,G,I),e=vec4(ph_v(M));
	vec4 fark=max(abs(b-e),abs(c-e));
	float enb=max(max(fark.x,fark.y),max(fark.z,fark.w));
	if(enb<.012) return texelFetch(t,clamp(k,lo,hi),0);
	vec4 s=M;
	if(enb>.045 && !ph_hafif){
		vec4 i4=ph_v4(ph_al(t,k+ivec2(2,1),lo,hi),ph_al(t,k+ivec2(1,-2),lo,hi),ph_al(t,k+ivec2(-2,-1),lo,hi),ph_al(t,k+ivec2(-1,2),lo,hi));
		vec4 i5=ph_v4(ph_al(t,k+ivec2(1,2),lo,hi),ph_al(t,k+ivec2(2,-1),lo,hi),ph_al(t,k+ivec2(-1,-2),lo,hi),ph_al(t,k+ivec2(-2,1),lo,hi));
		vec4 h5=ph_v4(ph_al(t,k+ivec2(0,2),lo,hi),ph_al(t,k+ivec2(2,0),lo,hi),ph_al(t,k+ivec2(0,-2),lo,hi),ph_al(t,k+ivec2(-2,0),lo,hi));
		vec4 d=b.yzwx,ff=b.wxyz,g=c.zwxy,h=b.zwxy,i=c.wxyz,f4=h5.yzwx;
		vec4 o=vec4(1.,-1.,-1.,1.);
		vec4 fx=o*f.y+vec4(1.,1.,-1.,-1.)*f.x;
		vec4 fl=o*f.y+vec4(.5,2.,-.5,-2.)*f.x;
		vec4 fu=o*f.y+vec4(2.,.5,-2.,-.5)*f.x;
		vec4 ir0=ph_ayri(e,ff)*ph_ayri(e,h);
		vec4 es_eg=1.-ph_ayri(e,g),es_ec=1.-ph_ayri(e,c),es_ei=1.-ph_ayri(e,i);
		vec4 ir1=ir0*clamp(ph_ayri(ff,b)*ph_ayri(ff,c)+ph_ayri(h,d)*ph_ayri(h,g)+es_ei*(ph_ayri(ff,f4)*ph_ayri(ff,i4)+ph_ayri(h,h5)*ph_ayri(h,i5))+es_eg+es_ec,0.,1.);
		vec4 w1=ph_uzak(e,c,g,i,h5,f4,h,ff),w2=ph_uzak(h,d,i5,ff,i4,b,e,i);
		vec4 kes=(1.-step(w2,w1))*ir1;
		vec4 kl=step(2.*abs(ff-g),abs(h-c))*ph_ayri(e,g)*ph_ayri(d,g)*kes;
		vec4 ku=step(2.*abs(h-c),abs(ff-g))*ph_ayri(e,c)*ph_ayri(b,c)*kes;
		vec4 q=vec4(max(adim,.08));
		vec4 r45=kes*clamp((fx+q-vec4(1.5,.5,-.5,.5))/(2.*q),0.,1.);
		vec4 r30=kl*clamp((fl+q-vec4(1.,1.,-.5,0.))/(2.*q),0.,1.);
		vec4 r60=ku*clamp((fu+q-vec4(2.,0.,-1.,.5))/(2.*q),0.,1.);
		vec4 mx=max(r45,max(r30,r60));
		vec4 px=step(abs(e-ff),abs(e-h));
		vec4 s1=mix(M,mix(H,F,px.x),mx.x);
		s1=mix(s1,mix(B,D,px.z),mx.z);
		vec4 s2=mix(M,mix(F,B,px.y),mx.y);
		s2=mix(s2,mix(D,H,px.w),mx.w);
		s=abs(ph_v(s1)-e.x)>=abs(ph_v(s2)-e.x)?s1:s2;
	}
	// iç tonlar: seçilen renge yakın komşularla ikinci derece B-spline
	vec2 u=f-.5;
	vec2 wa=.5*(.5-u)*(.5-u),wb=.75-u*u,wc=.5*(.5+u)*(.5+u);
	float sv=ph_v(s);
	float top=.02;
	vec4 son=s*.02;
	float w;
	#define PH_EK(r,a,bb) w=a*bb*exp(-pow((ph_v(r)-sv)*4.6,2.));son+=r*w;top+=w;
	PH_EK(A,wa.x,wa.y) PH_EK(B,wb.x,wa.y) PH_EK(C,wc.x,wa.y)
	PH_EK(D,wa.x,wb.y) PH_EK(M,wb.x,wb.y) PH_EK(F,wc.x,wb.y)
	PH_EK(G,wa.x,wc.y) PH_EK(H,wb.x,wc.y) PH_EK(I,wc.x,wc.y)
	son/=top;
	return vec4(son.rgb/max(son.a,.001),son.a);
}
// Işık hesabı için yumuşak komşu (önçarpımsız sonuç, dört okuma).
vec4 ph_yumusak(sampler2D t,vec2 uv){
	ivec2 boy=textureSize(t,0);
	vec2 p=uv*vec2(boy)-.5;
	ivec2 k=ivec2(floor(p));
	vec2 f=p-vec2(k);
	ivec2 hi=boy-1;
	vec4 c=mix(mix(ph_al(t,k,ivec2(0),hi),ph_al(t,k+ivec2(1,0),ivec2(0),hi),f.x),mix(ph_al(t,k+ivec2(0,1),ivec2(0),hi),ph_al(t,k+ivec2(1,1),ivec2(0),hi),f.x),f.y);
	return vec4(c.rgb/max(c.a,.001),c.a);
}
bool ph_buyuk(sampler2D t,vec2 uv){
	vec2 p=uv*vec2(textureSize(t,0));
	return max(max(abs(dFdx(p.x)),abs(dFdy(p.x))),max(abs(dFdx(p.y)),abs(dFdy(p.y))))<=.45;
}
// Karo katmanı: motorun kenar dolgulu atlası yerine aynı yerleşimli 8 kat HD sayfa (assets/hd/karo).
vec4 karo_hd(sampler2D t,sampler2D hd,vec2 uv){
	vec2 p=uv*vec2(textureSize(t,0));
	vec2 h=floor(p/18.);
	return texture(hd,(h*16.+clamp(p-h*18.-1.,.13,15.87))*1.125/vec2(textureSize(t,0)));
}
