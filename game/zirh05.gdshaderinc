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
	if (zirh_no==17) { return hucre09(p,vec4(12.,12.,164.,164.),vec4(33.,12.,597.,604.)); } // arcura
	if (zirh_no==18) { return hucre09(p,vec4(6.,19.,207.,215.),vec4(1206.,27.,674.,572.)); } // kaf_kapisi
	if (zirh_no==19) { return hucre09(p,vec4(12.,16.,122.,133.),vec4(29.,627.,603.,1223.)); } // karakoncolos
	if (zirh_no==20) { return hucre09(p,vec4(21.,16.,167.,187.),vec4(658.,622.,1223.,1228.)); } // tepegoz
	if (zirh_no==21) { return hucre09(p,vec4(12.,83.,228.,220.),vec4(42.,137.,605.,504.)); } // buzul_tanki
	if (zirh_no==22) { return hucre09(p,vec4(1.,39.,199.,160.),vec4(653.,166.,1229.,503.)); } // hucumbotu
	if (zirh_no==23) { return hucre09(p,vec4(6.,89.,214.,210.),vec4(42.,784.,605.,1105.)); } // lokomotif
	if (zirh_no==24) { return hucre09(p,vec4(4.,69.,196.,131.),vec4(651.,846.,1229.,1032.)); } // savas_gemisi
	if (zirh_no==25) { return hucre09(p,vec4(21.,44.,187.,207.),vec4(29.,24.,623.,565.)); } // demir_zihin
	if (zirh_no==26) { return hucre09(p,vec4(5.,50.,207.,161.),vec4(637.,100.,1236.,473.)); } // ele_gecmis_avci
	if (zirh_no==27) { return hucre09(p,vec4(23.,43.,185.,207.),vec4(23.,646.,608.,1217.)); } // kovan_zihni
	if (zirh_no==28) { return hucre09(p,vec4(3.,121.,245.,246.),vec4(627.,734.,1248.,1105.)); } // yorunge_lazeri

	vec2 q;
	// HD organik gövdeler. Dinlenme karesinde silah, organ ve zemin çapaları.
	if (zirh_no==8) {
		q = vec2(550.,300.) + (p-vec2(122.,60.))*vec2(4.22,p.y<60. ? 4.5 : 3.23);   // karın çimene değer: taban 135
		return hucre06(q,vec4(2.,2.,624.,604.));
	}
	if (zirh_no==9) {
		q = vec2(926.,65.) + (p-vec2(49.,20.))*vec2(4.85,5.78);
		return hucre06(q,vec4(629.,2.,1251.,610.));
	}
	if (zirh_no==10 || zirh_no==16) {
		q = vec2(321.,816.) + (p-vec2(60.,60.))*vec2(5.72,p.y<60. ? 6.2 : 5.7);
		return hucre06(q,vec4(2.,630.,624.,1251.));
	}
	if (zirh_no==11) {
		q = vec2(937.,669.) + (p-vec2(96.,41.))*3.63;
		return hucre06(q,vec4(630.,630.,1251.,1251.));
	}
	if (zirh_no==12) {
		q = vec2(333.,111.) + (p-vec2(105.,57.))*vec2(3.08,3.14);
		return hucre06(q,vec4(2.,2.,623.,597.));
	}
	if (zirh_no==13) {
		q = vec2(944.,270.) + (p-vec2(96.,90.))*3.06;
		return hucre06(q,vec4(630.,2.,1251.,597.));
	}
	if (zirh_no==14) {
		q = vec2(338.,841.) + (p-vec2(77.,77.))*vec2(4.65,p.y<77. ? 4.5 : 4.9);
		q.y += 49.*smoothstep(103.,129.,p.x)*smoothstep(74.,102.,p.y);
		return hucre06(q,vec4(2.,603.,635.,1251.));
	}
	if (zirh_no==15) {
		q = vec2(943.,881.) + (p-vec2(89.,75.))*vec2(3.33,3.36);
		return hucre06(q,vec4(642.,607.,1251.,1251.));
	}
	if (zirh_no==4) {
		// İki Ayaklı. Pencere ve namlu yüksekliği, ayak tabanı 95.
		q.x = 287.+(p.x-42.)*6.55;
		float h = 54.+2.5*smoothstep(54.,69.,p.x);
		q.y = 196.+(p.y-h)*(p.y<h ? 5.91 : 346./(95.-h));
		return hucre06(q,vec4(10.,5.,600.,565.));
	}
	if (zirh_no==5) {
		// Muhafız. Sırt reaktörü, üç namlu ve taban 199.
		q.x = 765.+(p.x-59.)*(p.x<59. ? 5.65 : 3.42);
		float arka = 218.+(p.y-122.)*(p.y<122. ? 3.71 : 4.20);
		q.y = mix(arka,234.+(p.y-133.)*3.56,smoothstep(134.,150.,p.x));
		return hucre06(q,vec4(606.,8.,1250.,566.));
	}
	if (zirh_no==6) {
		// Kovan Muhafızı. Göz, göğüs çekirdeği ve taban 145.
		q.x = 303.+(p.x-71.)*5.57;
		q.y = 815.+(p.y-66.)*(p.y<66. ? 4.46 : 5.08);
		return hucre06(q,vec4(1.,576.,595.,1246.));
	}
	if (zirh_no==7) {
		// Avcı Gemisi. Motor solda, ön top sağda.
		q = vec2(637.+(p.x-27.)*4.55,895.+(p.y-97.)*(p.y<97. ? 4.09 : 6.30));
		return hucre06(q,vec4(600.,714.,1253.5,1040.));
	}
	if (zirh_no < 2) {
		q = vec2(80.0+(p.x-31.0)*2.5, 7.0+(p.y-16.0)*2.46);
	} else {
		// Göz (71,38), çekirdek (71,66), taban 145.
		q.x = 150.0+(p.x-71.0)*2.28;
		q.y = p.y < 38.0 ? 54.0+(p.y-38.0)*2.35 :
				(p.y < 66.0 ? 54.0+(p.y-38.0)*1.40 : 93.2+(p.y-66.0)*2.54);
	}
	vec2 hucre = vec2(float(zirh_no % 2),float(zirh_no / 2));
	return (clamp(q,vec2(0.5),vec2(299.5)) + hucre*300.0)/600.0;
}
