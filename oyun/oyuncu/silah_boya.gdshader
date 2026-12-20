// v5.19: oyuncunun karesi iÃ§in tek malzeme.
// 1) Elindeki silahÄ± silahÄ±n rengine boyar. Karede silahÄ±n gri pikselleri
//    kemerle aynÄ± renkte; o yÃ¼zden yalnÄ±z namlu Ã§izgisinin (a -> b,
//    sprite'Ä±n yerel pikselinde) Ã§evresindeki gri pikseller boyanÄ±r.
//    ParlaklÄ±k korunur: koyu gri koyu renge, aÃ§Ä±k gri aÃ§Ä±k renge gider.
// 2) ikinci = true: 2. oyuncunun renkleri (mavi -> yeÅŸil, kÄ±rmÄ±zÄ± -> sarÄ±;
//    eski OyuncuGorunum.ikinci_renk gÃ¶lgelendiricisi).
shader_type canvas_item;

uniform vec2 a = vec2(0.0);          // namlunun ucu
uniform vec2 b = vec2(0.0);          // silahÄ±n arkasÄ±
uniform float kalinlik = 3.5;
uniform vec4 renk : source_color = vec4(1.0);
uniform float guc = 0.0;             // 0 = boyama yok
uniform bool atil_izi = false;
uniform bool ikinci = false;
// v5.41: gÃ¶rÃ¼nÃ¼m paleti (Kamuflaj, Mor MuhafÄ±z): kaynak renk -> hedef renk (tam eÅŸleÅŸme).
// Gri silah pikselleri paletten etkilenmez; silah boyasÄ± paletten Ã–NCE, Ã¶zgÃ¼n renge bakar.
uniform int palet_n = 0;
uniform vec3 palet_a[24];
uniform vec3 palet_b[24];
// v5.41: iki oyuncu aynÄ± gÃ¶rÃ¼nÃ¼mÃ¼ seÃ§tiyse ikincisinin tonu bu kadar (0..1) dÃ¶ner
// v5.56: metal kenar parÄ±ltÄ±sÄ± (Ã–ncÃ¼-07): saydam komÅŸusu olan koyu pikseller hafif aÃ§Ä±lÄ±r
uniform float kenar = 0.0;
uniform float ton_kaydir = 0.0;
// v5.41: KARAKTER SEÃ‡'te kilitli gÃ¶rÃ¼nÃ¼mÃ¼n gri silÃ¼eti
uniform bool siluet = false;
uniform int evren = 16;

varying vec2 yerel;
varying vec4 tonu;

void vertex() {
	yerel = VERTEX;
	tonu = COLOR;
}

vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

float seg_uzaklik(vec2 p, vec2 s0, vec2 s1) {
	vec2 d = s1 - s0;
	float t = clamp(dot(p - s0, d) / max(dot(d, d), 0.0001), 0.0, 1.0);
	return length(p - (s0 + d * t));
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 col = c.rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float l = (c.r + c.g + c.b) / 3.0;
	bool boyandi = false;
	if (guc > 0.0 && c.a > 0.5 && mx - mn < 0.16 && l > 0.12) {
		vec2 p = floor(yerel) + vec2(0.5);
		if (seg_uzaklik(p, a, b) < kalinlik) {
			vec3 koyu = renk.rgb * 0.38;
			vec3 orta = renk.rgb * 0.72;
			vec3 acik = mix(renk.rgb, vec3(1.0), 0.45);
			vec3 yeni = l < 0.3 ? koyu : (l < 0.5 ? orta : acik);
			col = mix(col, yeni, guc);
			boyandi = true;
		}
	}
	if (palet_n > 0 && !boyandi && c.a > 0.5) {
		for (int i = 0; i < 24; i++) {
			if (i >= palet_n) break;
			vec3 d = abs(c.rgb - palet_a[i]);
			if (d.r < 0.012 && d.g < 0.012 && d.b < 0.012) {
				col = palet_b[i];
				break;
			}
		}
	}
	if (kenar > 0.0 && !boyandi && c.a > 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float en = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
				min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		float ll = (col.r + col.g + col.b) / 3.0;
		if (en < 0.5 && ll < 0.4) {
			col = mix(col, vec3(0.50, 0.55, 0.64), kenar);
		}
	}
	if (ton_kaydir > 0.0 && !boyandi) {
		vec3 h2 = hsv(col);
		if (h2.y > 0.22) {
			h2.x = fract(h2.x + ton_kaydir);
		}
		col = rgb(h2);
	}
	if (ikinci && !boyandi) {
		vec3 h = hsv(col);
		if (h.y > 0.22) {
			if (h.x > 0.5 && h.x < 0.8) h.x -= 0.27;          // mavi -> yeÅŸil
			else if (h.x < 0.06 || h.x > 0.93) h.x = 0.12;     // kÄ±rmÄ±zÄ± -> sarÄ±
		}
		col = rgb(h);
	}
	// Omuz ve baÅŸ Ã¼stÃ¼nde soÄŸuk kenar Ä±ÅŸÄ±ÄŸÄ±. Alt konturu koru.
	if (evren == 16 && !siluet && !boyandi && c.a > 0.5) {
		float ust = 1.0 - texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		float k = smoothstep(0.08, 0.35, max(col.r, max(col.g, col.b)));
		col += (vec3(1.0) - col) * vec3(0.20, 0.29, 0.38) * ust * k;
	}
	// Palet ve takÄ±m tonu belirlendikten sonra uygula. Alfa, silah boyasÄ±,
	// yÃ¶n ve ayak Ã§apasÄ± deÄŸiÅŸmez. Kameraya veya ekran hÄ±zÄ±na baÄŸlÄ± Ã¶rnek yok.
	if (evren == 8 && !siluet && !boyandi && c.a > 0.5) {
		// MÃ¼rekkep, gÃ¶lge, ana renk, Ä±ÅŸÄ±k. Ana renkteki kÃ¼Ã§Ã¼k ton
		// geÃ§iÅŸlerini tek basamakta birleÅŸtir; vizÃ¶rÃ¼n rengini koru.
		// Ä°Ã§ yÃ¼zeyleri ikiÅŸer piksellik kÃ¼melerde topla. DÄ±ÅŸ Ã§izgi, silah
		// ve vizÃ¶rÃ¼ koru. Ã–rnek daima aynÄ± karenin iÃ§indeki komÅŸudur.
		vec2 offset8 = vec2(1.) - mod(floor(UV/TEXTURE_PIXEL_SIZE), 2.) * 2.;
		vec4 mate = texture(TEXTURE, UV + offset8*TEXTURE_PIXEL_SIZE);
		float komsu = max(mate.r,max(mate.g,mate.b));
		if (mate.a > .5 && mx > .24 && mx < .92 && komsu > .24 && komsu < .92
				&& palet_n == 0 && !ikinci && ton_kaydir == 0.) {
			col = mix(col, mate.rgb, .5);
		}
		vec3 h8 = hsv(col);
		h8.x = floor(h8.x * 12.0 + 0.5) / 12.0;
		float v8 = h8.z;
		h8.y = h8.y < 0.18 ? 0.0 : (h8.y < 0.54 ? 0.42 : 0.88);
		h8.z = v8 < 0.51 ? 0.38 : (v8 < 0.81 ? 0.72 : 1.0);
		col = v8 < 0.23 ? vec3(0.07, 0.055, 0.135) : rgb(h8);
		if(v8>.84 && h8.y<.5)col=vec3(1.,.95,.78);
		if(v8>.28 && v8<.68 && h8.y<.48)col=vec3(.24,.25,.44);
	}
	if (evren == 32 && !siluet && c.a > 0.5) {
		// ZÄ±rh plakalarÄ±nda Ã¼st kenar Ä±ÅŸÄ±ÄŸÄ±, alt kenarda ortam gÃ¶lgesi.
		// Her pikselin yÃ¼zey eÄŸimini Ã¶zgÃ¼n karenin komÅŸularÄ±ndan Ã§Ä±kar.
		vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
		vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
		vec4 north = texture(TEXTURE, UV - dy);
		vec4 south = texture(TEXTURE, UV + dy);
		vec4 west = texture(TEXTURE, UV - dx);
		vec4 east = texture(TEXTURE, UV + dx);
		vec3 lum = vec3(0.299, 0.587, 0.114);
		float y0 = dot(c.rgb, lum);
		float up_edge = y0 - dot(north.rgb, lum) * north.a;
		float down_edge = y0 - dot(south.rgb, lum) * south.a;
		float side = abs(dot(east.rgb * east.a - west.rgb * west.a, lum));
		float lit_edge = smoothstep(0.05, 0.56, up_edge);
		float shade = smoothstep(0.05, 0.60, down_edge);
		float rim = 1.0 - north.a;
		float glint = lit_edge * smoothstep(0.12, 0.48, side);
		// Işık yalnız metal yüzeylere düşer, zırhın ana rengi ve çevre çizgisi korunur.
		// Yakın renkli iki komşunun birleştiği diyagonali alt piksellerde tamamla.
		vec2 altpiksel=fract(UV/TEXTURE_PIXEL_SIZE)-.5;
		vec4 yatay=altpiksel.x<0.?west:east;
		vec4 dikey=altpiksel.y<0.?north:south;
		vec4 zit_x=altpiksel.x<0.?east:west;
		vec4 zit_y=altpiksel.y<0.?south:north;
		float kosede=smoothstep(.48,.82,abs(altpiksel.x)+abs(altpiksel.y));
		if(!boyandi && palet_n==0 && !ikinci && ton_kaydir==0. && yatay.a>.9 && dikey.a>.9 &&
			distance(yatay.rgb,dikey.rgb)<.11 && distance(yatay,zit_x)>.23 && distance(dikey,zit_y)>.23){
			col=mix(col,.5*(yatay.rgb+dikey.rgb),kosede*.88);
			y0=dot(col,lum);
		}
		float renkli = max(col.r,max(col.g,col.b))-min(col.r,min(col.g,col.b));
		float metal = 1.-smoothstep(.07,.33,renkli);
		vec3 h = hsv(col);
		h.y=clamp(h.y*1.26+.05*step(.1,h.y),0.,1.);
		h.z=clamp(h.z*1.27-.073,0.,1.);
		col=rgb(h);
		col*=1.-shade*.21;
		col+=(1.-col)*vec3(.62,.84,1.)*metal*(.13*lit_edge+.26*glint);
		col=mix(col,vec3(.016,.014,.063),.85*(1.-smoothstep(.045,.215,y0)));
		col+=vec3(.92,.57,.25)*rim*.23*smoothstep(.20,.63,y0);
		c.a=1.;
	}
	if(evren==32 && !siluet && c.a<.5){
		vec2 x=vec2(TEXTURE_PIXEL_SIZE.x,0.);
		vec2 y=vec2(0.,TEXTURE_PIXEL_SIZE.y);
		float yakin=max(max(texture(TEXTURE,UV+x).a,texture(TEXTURE,UV-x).a),max(texture(TEXTURE,UV+y).a,texture(TEXTURE,UV-y).a));
		if(yakin>.55){
			col=vec3(.018,.012,.052);
			vec2 v=fract(UV/TEXTURE_PIXEL_SIZE)-.5;
			vec2 e=vec2(texture(TEXTURE,UV+x).a-texture(TEXTURE,UV-x).a,texture(TEXTURE,UV+y).a-texture(TEXTURE,UV-y).a);
			c.a=smoothstep(-.49,-.11,dot(v,e));
		}
	}
	if (siluet) {
		float ll = (col.r + col.g + col.b) / 3.0;
		col = vec3(0.10 + 0.32 * ll) * vec3(0.92, 0.92, 1.08);
	}
	// Atlama izinin dÃ¼z kesilen mavi-beyaz kenarÄ±nÄ± piksel ÅŸeritlere ayÄ±r.
	if (atil_izi && UV.x < 0.32 && c.b > 0.68 && c.g > 0.51 && c.r > 0.33) {
		float satir = floor(UV.y / TEXTURE_PIXEL_SIZE.y);
		float pay = mod(satir * 5.0, 7.0) / 36.0;
		c.a *= smoothstep(pay, 0.31, UV.x);
	}
	COLOR = vec4(col, c.a) * tonu;
}
