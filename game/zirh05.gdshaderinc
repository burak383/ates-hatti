// Çizilmiş pozu olan patronlar (PozOrgu) burada yer almaz.
// UV, iskeletin dinlenme karesindeki pikseli taşır. Gövde ve isabet aynı eşlemeyi kullanır.
uniform int zirh_no = -1;
// 12.06 atlası serbest boşluklu. Kırpma dışında şeffaf bir piksel
// örneklenir, böylece uçlarda komşu gövdenin rengi tekrarlanmaz.
vec2 hucre06(vec2 q, vec4 alan) {
	if (q.x<alan.x || q.y<alan.y || q.x>alan.z || q.y>alan.w) {
		return vec2(0.002,0.002);
	}
	return q/1254.0;
}
// Eski iskeletin opak sınırlarını yeni atlasın gerçek piksel sınırlarına taşı.
vec2 hucre09(vec2 p,vec4 hedef,vec4 kaynak) {
	vec2 f=(p-hedef.xy)/(hedef.zw-hedef.xy);
	if(any(lessThan(f,vec2(0.))) || any(greaterThan(f,vec2(1.)))) { return vec2(0.001); }
	vec2 boy = (zirh_no>=21 && zirh_no<=24) ? vec2(1262.,1246.) : vec2(1254.);
	return mix(kaynak.xy,kaynak.zw,f)/boy;
}
vec2 zirh_uv(vec2 p) {
	if (zirh_no==18) { return hucre09(p,vec4(6.,19.,207.,215.),vec4(1206.,27.,674.,572.)); } // kaf_kapisi
	if (zirh_no==21) { return hucre09(p,vec4(12.,83.,228.,220.),vec4(42.,137.,605.,504.)); } // buzul_tanki
	if (zirh_no==22) { return hucre09(p,vec4(1.,39.,199.,160.),vec4(653.,166.,1229.,503.)); } // hucumbotu
	if (zirh_no==23) { return hucre09(p,vec4(6.,89.,214.,210.),vec4(42.,784.,605.,1105.)); } // lokomotif
	if (zirh_no==24) { return hucre09(p,vec4(4.,69.,196.,131.),vec4(651.,846.,1229.,1032.)); } // savas_gemisi
	if (zirh_no==26) { return hucre09(p,vec4(5.,50.,207.,161.),vec4(637.,100.,1236.,473.)); } // ele_gecmis_avci
	if (zirh_no==28) { return hucre09(p,vec4(3.,121.,245.,246.),vec4(627.,734.,1248.,1105.)); } // yorunge_lazeri

	if (zirh_no==7) {
		// Avcı Gemisi. Motor solda, ön top sağda.
		vec2 q = vec2(637.+(p.x-27.)*4.55,895.+(p.y-97.)*(p.y<97. ? 4.09 : 6.30));
		return hucre06(q,vec4(600.,714.,1253.5,1040.));
	}
	return vec2(0.002);
}
