## 12.26: düşman mermilerinin özü. Buz yavaşlatır, zehir atışı seyrekleştirir, ateş silahı ısıtır, elektrik silahı
## bir an kilitler. Patronun kendi mermisi PATRON tablosundan, ötekiler bölümün temasından gelir.
## Satır: [HD resmi (hamle.gd), boy, öz]. 8, 16 ve 32 bit görünümde klasik mermi özün rengini alır.
class_name Oz

enum { YOK, BUZ, ZEHIR, ATES, ELEKTRIK }
const RENK := [Color("ffd890"), Color("9fe4ff"), Color("a8ff5a"), Color("ff9a3c"), Color("c08cff")]
const YAZI := ["", "DONDUN!", "ZEHİRLENDİN!", "SİLAHIN ISINDI!", "ÇARPILDIN!"]
const SURE := [0.0, 1.4, 2.2, 0.4, 0.6]        # sn (kolayda 0,6 katı)
const TEMA := {
	"": [Hamle.IZ, 15.0, YOK], "demir": [Hamle.PLAZMA, 15.0, ELEKTRIK], "magma": [Hamle.KOR, 16.0, ATES],
	"neon": [Hamle.MACENTA, 15.0, ELEKTRIK], "buzul": [Hamle.BUZ_PARCA, 15.0, BUZ], "col": [Hamle.ALTIN, 15.0, ATES],
	"orman": [Hamle.SALYA, 14.0, ZEHIR], "tren": [Hamle.KOR, 16.0, ATES], "uzay": [Hamle.IGNE, 15.0, ELEKTRIK],
	"cekirdek": [Hamle.KIRMIZI, 15.0, ELEKTRIK], "dusus": [Hamle.BAL, 14.0, ZEHIR], "karantina": [Hamle.HUCRE, 12.0, ZEHIR],
	"kanal": [Hamle.CAMUR, 14.0, ZEHIR], "batik": [Hamle.DAMLA, 14.0, BUZ], "magara": [Hamle.KRISTAL, 14.0, YOK],
	"yaban": [Hamle.YAPRAK, 15.0, ZEHIR], "kalinti": [Hamle.ALTIN, 15.0, ATES], "asansor": [Hamle.PLAZMA, 15.0, ELEKTRIK],
	"anagemi": [Hamle.MOR, 12.0, ELEKTRIK], "kalp": [Hamle.BEYIN, 12.0, ZEHIR],
}
const PATRON := {
	"boss_biyo_cekirdek": [Hamle.HUCRE, 13.0, ZEHIR], "boss_yorunge_lazeri": [Hamle.PLAZMA, 17.0, ELEKTRIK],
	"boss_asansor_kapisi": [Hamle.YAPRAK, 15.0, ZEHIR], "boss_lokomotif": [Hamle.KOR, 17.0, ATES],
	"ara_kurbaga_kral": [Hamle.DAMLA, 15.0, ZEHIR], "ara_kristal_dev": [Hamle.KRISTAL, 15.0, YOK],
	"ara_iki_ayakli": [Hamle.IZ, 16.0, ATES], "ara_ele_gecmis_avci": [Hamle.IGNE, 17.0, ELEKTRIK],
	"ara_savas_gemisi": [Hamle.BUZ, 20.0, ELEKTRIK], "boss_kovan_cekirdegi": [Hamle.MOR, 13.0, ELEKTRIK],
	"boss_kovan_zihni": [Hamle.BEYIN, 13.0, ZEHIR], "boss_demir_zihin": [Hamle.KIRMIZI, 17.0, ELEKTRIK],
	"boss_derin_kraken": [Hamle.MUREKKEP, 15.0, ZEHIR], "boss_tohum_kovani": [Hamle.BAL, 15.0, ZEHIR],
	"boss_orman_ruhu": [Hamle.KIZIL_YAPRAK, 15.0, ZEHIR], "ara_kovan_muhafizi": [Hamle.MACENTA, 16.0, ELEKTRIK],
	"boss_kadim_bekci": [Hamle.ALTIN, 17.0, ATES], "boss_buzul_tanki": [Hamle.BUZ_PARCA, 17.0, BUZ],
	"ara_kar_mekanigi": [Hamle.BUZ_PARCA, 15.0, BUZ], "boss_hucumbotu": [Hamle.SARI, 16.0, ATES],
	"boss_yuruyen_kovan": [Hamle.GOZ, 13.0, ZEHIR], "boss_ana_yengec": [Hamle.KABUK, 15.0, YOK],
	"ara_bataklik_yaratigi": [Hamle.CAMUR, 15.0, ZEHIR], "ara_dev_salyangoz": [Hamle.SALYA, 15.0, ZEHIR],
	"ara_avci_gemisi": [Hamle.SARI, 16.0, ATES], "ara_son_muhafiz": [Hamle.KIRMIZI, 16.0, ATES],
	"ara_uy_avci": [Hamle.BUZ_PARCA, 15.0, BUZ], "boss_uy_tepegoz": [Hamle.BUZ_PARCA, 18.0, BUZ],
	"ara_uy_kapici": [Hamle.ALTIN, 16.0, ELEKTRIK], "boss_uy_yurutec": [Hamle.KIRMIZI, 15.0, ATES],
	"ara_uy_firtina": [Hamle.PLAZMA, 17.0, ELEKTRIK], "boss_uy_yildirim": [Hamle.MOR, 16.0, ELEKTRIK],
	"ara_uy_gok": [Hamle.KRISTAL, 15.0, YOK], "boss_uy_arcura": [Hamle.KIZIL_YAPRAK, 15.0, YOK],
	"ara_uy_salyangoz": [Hamle.SALYA, 15.0, ZEHIR], "boss_uy_karanlik": [Hamle.DAMLA, 16.0, BUZ],
	"ara_uy_taht": [Hamle.ALTIN, 16.0, ATES], "boss_uy_zihin": [Hamle.ALTIN, 17.0, ELEKTRIK], "boss_uy_birlesen": [Hamle.SARI, 14.0, ZEHIR],
	"ahtapot": [Hamle.MUREKKEP, 14.0, ZEHIR], "salyangoz": [Hamle.SALYA, 14.0, ZEHIR], "spor": [Hamle.HUCRE, 11.0, ZEHIR],
}


static func bul(kaynak: String, tema: String) -> Array:
	return PATRON.get(kaynak, TEMA.get(tema, TEMA[""]))


## Merminin bu karedeki yolu (px): ateş hızlanır, zehir dalgalanır, elektrik zikzak çizer.
static func yol(oz: int, t: int, hiz: Vector2, delta: float) -> Vector2:
	var yan := hiz.normalized().orthogonal()
	match oz:
		ATES:
			return hiz * delta * minf(1.3, 0.75 + t * 0.012)
		ZEHIR:
			return hiz * delta + yan * cos(t * 0.15) * 0.55
		ELEKTRIK:
			return hiz * delta + yan * (0.8 if (t + 4) / 8 % 2 == 0 else -0.8)
	return hiz * delta


## Patronun ortak saldırılarındaki gülle ve roketin öze göre görünüşü: [resim, boy, hız yönüne bakar].
const GULLE := [[Hamle.KAYA, 17.0, false], [Hamle.KARTOPU, 16.0, false], [Hamle.HUCRE, 16.0, false], [Hamle.KOMUR, 18.0, false], [Hamle.MOR, 17.0, false]]
const ROKET := [[Hamle.BOMBA, 23.0, true], [Hamle.MERMI_BUZ, 23.0, true], [Hamle.SPOR, 18.0, false], [Hamle.TORPIDO, 25.0, true], [Hamle.BOMBA, 23.0, true]]


## Ortak mermiye patronun özünü ve HD görünümde resmini giydirir. `ek` verilmezse patronun kendi mermisi, büyütülmüş.
static func giydir(e: Node2D, tur: String, tema: String, ek := []) -> void:
	if not e:
		return
	var satir := bul(tur, tema)
	var k := Kilik.new()
	k.oz = satir[2]
	k.satir = ek[satir[2]] if not ek.is_empty() else [satir[0], satir[1] * 1.35, true]
	e.add_child(k)


class Kilik extends Node2D:
	var oz := YOK
	var satir: Array

	func _ready() -> void:
		Hamle.gorunum(self)

	func _physics_process(_delta: float) -> void:
		var e = get_parent()
		if e.govde_kutu and not e.govde_kutu.has_meta("oz"):
			e.govde_kutu.set_meta("oz", oz)
		visible = not e.olu and int(e.get("_patlama") if e.get("_patlama") != null else -1) < 0
		e.sprite.self_modulate.a = 0.0 if visible else 1.0
		if e.get("_parlak"):
			e._parlak.self_modulate.a = e.sprite.self_modulate.a
		rotation = e.velocity.angle() if satir[2] else rotation + 0.12

	func _draw() -> void:
		Hamle.goster(self, satir[0], Vector2.ZERO, satir[1])
