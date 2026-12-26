shader_type canvas_item;
// 12.28: çizilmiş patron pozu. Her köşe pozun kendi eklem doğrularına uzaklığıyla kemiklere bağlanır ve kemiklerin
// şimdiki dönüşümüyle taşınır. Doku yalnız kendi hücresinden okunur.
#include "res://game/patron_hasar.gdshaderinc"
const int EN_COK = 16;
uniform int kemik_sayisi = 0;
uniform vec4 dogru[EN_COK];      // pozdaki eklem ve uç (birim)
uniform vec2 etki[EN_COK];
uniform int ebeveyn[EN_COK];
uniform bool soluk = false;
uniform bool mekanik = false;    // makine: çatlak ve kor turuncu
uniform vec2 kopuk = vec2(0.0);  // ilk parça kopunca x'ten ötesi kırılıp gider (y'nin üstünde)
uniform vec4 eksen[EN_COK];      // poz -> şimdi: x ve y ekseni
uniform vec2 kayma[EN_COK];
uniform vec4 hucre;              // atlas içindeki yer (0..1)
uniform float gor = 1.0;
uniform float guc = 0.0;         // saldırı gücü: göğüs çekirdeği ısınır
uniform vec3 parla = vec3(0.0);  // parçaların vuruş parlaması
uniform float yirt = 0.24;        // bundan çok gerilen örgü çizilmez (1 / gerilme)
varying vec4 ton;
varying vec2 yer;
varying vec2 yeni;

vec2 carp(vec2 a, vec2 b) {
	return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

// Köşe yalnız kendi kemiğine (uv.x'te gelir) ve onun komşularına (ebeveyn, çocuk, kardeş) bağlanır: havadaki el başa
// yapışmaz. Dönüşler yarım açıyla karıştırılır; düz matris ortalaması omuzu ve dirseği büyük dönüşte inceltir.
void vertex() {
	int en = int(UV.x * 0.5);
	UV.x -= float(2 * en);
	bool kati = en >= 32;            // kesilmiş parça: yalnız kendi kemiğiyle döner
	en -= kati ? 32 : 0;
	vec2 q = vec2(0.0), d = vec2(0.0), boy = vec2(0.0), ilk = vec2(0.0);
	float w = 0.0;
	for (int k = 0; k <= kemik_sayisi; k++) {
		int i = k == 0 ? en : k - 1;            // önce kendi kemiği: yarım açıların işareti ona göre
		if (kati && k > 0 || i != en && ebeveyn[i] != en && ebeveyn[en] != i && ebeveyn[i] != ebeveyn[en] || k > 0 && i == en) {
			continue;
		}
		mat2 m = mat2(eksen[i].xy, eksen[i].zw);
		vec2 bas = dogru[i].xy, u = normalize(dogru[i].zw - bas);
		vec2 r = carp(normalize(m * u), vec2(u.x, -u.y));
		vec2 h = vec2(sqrt(max(0.0, 0.5 + 0.5 * r.x)), sqrt(max(0.0, 0.5 - 0.5 * r.x)) * (r.y < 0.0 ? -1.0 : 1.0));
		ilk = k == 0 ? h : ilk;
		h *= dot(h, ilk) < 0.0 ? -1.0 : 1.0;
		float t = clamp(dot(VERTEX - bas, u) / distance(bas, dogru[i].zw), 0.0, 1.0);
		float a = distance(VERTEX, mix(bas, dogru[i].zw, t)) / etki[i].x;
		a = 1.0 / (1.0 + a * a);
		a = a * a * a * etki[i].y;
		q += h * a;
		d += carp(m * bas + kayma[i] - carp(r, bas), vec2(h.x, -h.y)) * a;
		boy += (m * (VERTEX - bas) - carp(r, VERTEX - bas)) * a;
		w += a;
	}
	yer = VERTEX;
	VERTEX = (carp(carp(q, q), VERTEX) + carp(d, q)) / dot(q, q) + boy / w;
	yeni = VERTEX;
	ton = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, hucre.xy + UV * hucre.zw);
	if (soluk) {                    // Albastı: zirh05 ile aynı renk
		c.rgb = mix(c.rgb, dot(c.rgb, vec3(0.299, 0.587, 0.114)) * vec3(1.45, 0.92, 1.22), 0.76);
	}
	c = patron_hasar(c, yer, mekanik ? vec3(0.9, 0.2, 0.025) : vec3(0.25, 0.88, 0.41), mekanik ? vec3(1.0, 0.55, 0.16) : vec3(0.5, 1.0, 0.35), true);
	if (kopuk.x > 0.0 && kayip.x >= 1.0 && yer.y < kopuk.y) {
		float k = yer.x - kopuk.x + sin(yer.y * 1.38) * 1.29;
		c.a *= 1.0 - smoothstep(-0.5, 0.8, k);
		c.rgb += vec3(0.85, 0.23, 0.04) * smoothstep(-2.0, -0.3, k);
	}
	c.rgb *= 1.0 + 0.55 * guc * (1.0 - smoothstep(4.0, 18.0, distance(yer, iki)));
	float y1 = parla.x * (1.0 - smoothstep(9.0, 17.0, distance(yer, bir)));
	float y2 = parla.y * (1.0 - smoothstep(9.0, 17.0, distance(yer, iki)));
	float y3 = parla.z * (1.0 - smoothstep(9.0, 17.0, distance(yer, uc)));
	c.rgb = mix(c.rgb, vec3(1.0, 0.93, 0.8), max(max(y1, y2), y3) * 0.7);
	// Koldan gövdeye uzanan, çok gerilmiş örgü parçaları çizilmez.
	mat2 a = mat2(dFdx(yer), dFdy(yer)) * inverse(mat2(dFdx(yeni), dFdy(yeni)));
	float iz = dot(a[0], a[0]) + dot(a[1], a[1]);
	float alan = determinant(a);
	float dar = sqrt(max(0.0, 0.5 * (iz - sqrt(max(0.0, iz * iz - 4.0 * alan * alan)))));
	c.a *= gor * smoothstep(yirt, yirt * 1.5, dar);
	COLOR = c * ton;
}
