extends Node2D

const TIPLER := {
	"res://assets/v57/patron/arcura":17,
	"res://assets/v57/patron/kaf_kapisi":18,
	"res://assets/v57/patron/karakoncolos":19,
	"res://assets/v57/patron/tepegoz":20,
	"res://assets/v57/patron/buzul_tanki":21,
	"res://assets/v57/patron/hucumbotu":22,
	"res://assets/v57/patron/lokomotif":23,
	"res://assets/v57/patron/savas_gemisi":24,
	"res://assets/v57/patron/demir_zihin":25,
	"res://assets/v57/patron/ele_gecmis_avci":26,
	"res://assets/v57/patron/kovan_zihni":27,
	"res://assets/v57/patron/yorunge_lazeri":28,
	"res://assets/v57/patron/demir_zihin_hasar":25,
	"res://assets/v57/patron/kovan_zihni_hasar":27,

	"res://assets/v57/patron/komiser":0,
	"res://assets/v57/patron/komiser/hasar_t":1,
	"res://assets/v57/patron/kar_mekanigi":2,
	"res://assets/v57/patron/son_muhafiz":3,
	"res://assets/v57/patron/iki_ayakli":4,
	"res://assets/v57/patron/muhafiz":5,
	"res://assets/v57/patron/muhafiz/hasar_t":5,
	"res://assets/v57/patron/muhafiz/hasar_c":5,
	"res://assets/v57/patron/muhafiz/hasar_tc":5,
	"res://assets/v57/patron/kovan_muhafizi":6,
	"res://assets/v57/patron/avci_gemisi":7,
	"res://assets/v57/patron/dev_salyangoz":8,
	"res://assets/v57/patron/kurbaga_kral":9,
	"res://assets/v57/patron/bataklik_yaratigi":10,
	"res://assets/v57/patron/ana_yengec":11,
	"res://assets/v57/patron/derin_kraken":12,
	"res://assets/v57/patron/biyo_cekirdek":13,
	"res://assets/v57/patron/yuruyen_kovan":14,
	"res://assets/v57/patron/tohum_kovani":15,
	"res://assets/v57/patron/albasti":16
}

# Dinlenme karesindeki parça koordinatları. Parça sırası ilgili patronun
# parcalar dizisiyle aynıdır. Mermi kutuları ve çapa oyun kodunda kalır.
const HEDEFLER := {
	17: [Vector2(43,95), Vector2(135,95), Vector2(88,74)],
	18: [Vector2(189,86), Vector2(189,160), Vector2(106,96)],
	19: [Vector2(66,33), Vector2(65,70)],
	20: [Vector2(93,51), Vector2(94,137)],
	21: [Vector2(197,145), Vector2(35,170), Vector2(119,148)],
	22: [Vector2(74,54), Vector2(42,81), Vector2(111,84)],
	23: [Vector2(154,171), Vector2(86,109), Vector2(188,170), Vector2(49,139)],
	24: [Vector2(133,89), Vector2(188,101), Vector2(17,92)],
	25: [Vector2(93,86), Vector2(115,86), Vector2(104,129)],
	26: [Vector2(136,84), Vector2(120,146), Vector2(33,95)],
	27: [Vector2(71,86), Vector2(137,86), Vector2(105,151)],
	28: [Vector2(82,144), Vector2(29,192), Vector2(127,169)],

	4: [Vector2(76,56),Vector2(42,54)],
	5: [Vector2(164,133),Vector2(59,122)],
	6: [Vector2(71,38),Vector2(71,66)],
	7: [Vector2(152,97),Vector2(70,84),Vector2(33,99)],
	8: [Vector2(120,64), Vector2(115,92)],
	9: [Vector2(50,22), Vector2(83,27)],
	10: [Vector2(59,104), Vector2(64,62)],
	11: [Vector2(52,69), Vector2(140,69), Vector2(97,117)],
	12: [Vector2(36,90), Vector2(172,90), Vector2(105,57)],
	13: [Vector2(47,127), Vector2(146,127), Vector2(95,90)],
	14: [Vector2(126,105), Vector2(78,44), Vector2(77,78)],
	15: [Vector2(43,53), Vector2(137,53), Vector2(89,75)],
	16: [Vector2(59,104), Vector2(64,62)]
}
var hedef: Array = []
var dort_once := 0.0
var motor_once := 0.0
var kaplama := ShaderMaterial.new()
var once := Vector2.ZERO
var kirinti := []
var olum := 0
var no := -1
var hamle_aktif := false

# Robot, avcı, organik, ağır top, zihin. İndis TIPLER ile aynıdır.
const SALDIRI_AILESI := [
	0,0,0,0,0,0,0,1,2,2,2,2,2,4,4,4,2,2,4,2,4,3,3,3,1,0,1,4,4
]

func hamle11(durum: String, itis: float, hazirlik: float, zaman: float) -> void:
	var guc := maxf(hazirlik * 0.58, minf(1.0,absf(itis)))
	if durum == "Attack":
		guc = maxf(guc,0.34)
	if durum == "Death" or guc < 0.015 or Erisim.sakin() or Erisim.isik_kisik() or Erisim.yumusak():
		if hamle_aktif:
			kaplama.set_shader_parameter("hamle11",Vector3.ZERO)
			hamle_aktif = false
		return
	hamle_aktif = true
	kaplama.set_shader_parameter("hamle11",Vector3(guc,clampf(itis-hazirlik*0.42,-1.0,1.0),zaman*7.0))


static func tip(yol: String) -> int:
	return TIPLER.get(yol,-1) if Ayar.evren == 64 else -1

func kur(govde: Polygon2D, tip_no: int) -> void:
	no = tip_no
	kaplama.shader = preload("res://game/zirh05.gdshader")
	kaplama.set_shader_parameter("zirh_no",no)
	kaplama.set_shader_parameter("aile11",SALDIRI_AILESI[no])
	hedef = HEDEFLER.get(no,[Vector2(82,46),Vector2(48,39)] if no<2 else [Vector2(71,38),Vector2(71,66)])
	kaplama.set_shader_parameter("bir",hedef[0])
	kaplama.set_shader_parameter("iki",hedef[1])
	kaplama.set_shader_parameter("uc",hedef[2] if hedef.size()>2 else Vector2.ZERO)
	kaplama.set_shader_parameter("dort",hedef[3] if hedef.size()>3 else Vector2.ZERO)
	govde.material = kaplama
	show()

func kapat() -> void:
	hamle_aktif = false
	kaplama.set_shader_parameter("hamle11",Vector3.ZERO)
	hide()
	kirinti.clear()
	queue_redraw()

func guncelle(parcalar: Array, son: bool) -> void:
	var kayip := Vector2(1.0-float(parcalar[0].hp)/maxi(1,parcalar[0].max_hp),
			1.0-float(parcalar[1].hp)/maxi(1,parcalar[1].max_hp))
	kaplama.set_shader_parameter("kayip",kayip)
	var motor := 0.0
	if hedef.size() >= 3 and parcalar.size()>=3:
		motor = 1.0-float(parcalar[2].hp)/maxi(1,parcalar[2].max_hp)
	kaplama.set_shader_parameter("motor",motor)
	if hedef.size() == 4 and parcalar.size()>=4:
		var goz := 1.0-float(parcalar[3].hp)/maxi(1,parcalar[3].max_hp)
		kaplama.set_shader_parameter("goz",goz)
		if not Erisim.sakin() and goz>=1.0 and dort_once<1.0:
			_kopar(hedef[3],15)
		dort_once = goz
	if not Erisim.sakin():
		for i in 2:
			for esik in [0.5,1.0]:
				if once[i] < esik and kayip[i] >= esik and not (no < 2 and i == 1):
					_kopar(hedef[i],i*5+int(esik*2))
		if hedef.size() >= 3:
			for esik in [0.5,1.0]:
				if motor_once<esik and motor>=esik:
					_kopar(hedef[2],10+int(esik*2))
		if son and olum == 0:
			_kopar(hedef[0].lerp(hedef[1],0.5) if no>=4 else (Vector2(56,66) if no < 2 else Vector2(71,76)),8)
	motor_once = motor
	once = kayip
	if not son and olum > 0:
		olum = 0
		kaplama.set_shader_parameter("cokme",0.0)
	if son:
		olum = mini(olum+1,150)
		kaplama.set_shader_parameter("cokme",0.0 if Erisim.sakin() else clampf((olum-24)/126.0,0,1))
	if not kirinti.is_empty():
		for j in range(kirinti.size()-1,-1,-1):
			var k: Array = kirinti[j]
			k[2] += 1
			if k[2] > 38:
				kirinti.remove_at(j)
		queue_redraw()

func _kopar(yer: Vector2, sira: int) -> void:
	# Görsel efekt, savaşın rastgele sayı dizisini değiştirmez.
	for i in 6:
		kirinti.append([yer,Vector2((i-2.5)*48,-85-((sira*29+i*47)%133)),0])

func _draw() -> void:
	for k in kirinti:
		var t := float(k[2])/60.0
		var pos: Vector2 = k[0]+k[1]*t+Vector2.DOWN*380*t*t
		var alfa := clampf((38-k[2])/12.0,0,1)
		draw_set_transform(pos,t*signf(k[1].x)*11.0)
		if (no >= 8 and no <= 20) or no == 27:
			var kabuk := Color("583955") if no < 12 else Color("403068")
			draw_colored_polygon(PackedVector2Array([Vector2(-3,-2),Vector2(1,-3),Vector2(4,1),Vector2(-1,2)]),Color(kabuk,alfa))
			draw_circle(Vector2(-1,0),1.2,Color(0.43,0.98,0.69,alfa))
			continue
		draw_colored_polygon(PackedVector2Array([Vector2(-4,-2),Vector2(3,-3),Vector2(4,1),Vector2(0,3),Vector2(-3,1)]),Color(0.21,0.27,0.34,alfa))
		draw_line(Vector2(-4,-2),Vector2(3,-3),Color(1,0.55,0.19,alfa),1.3)
