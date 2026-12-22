## v5.5: silahın seviyesi oyuncunun üstünde gözle görülür (Oyuncu'nun çocuğu).
##   seviye 1  hiçbir şey (çıplak silah)
##   seviye 2  namlunun ucunda silahın renginde dönen enerji halkası, namlu
##             boyunca parlayan bir şerit
##   seviye 3  ALTIN: çift halka, namlunun çevresinde dönen kıvılcımlar,
##             oyuncunun çevresinde nabız gibi atan bir ışık
## Aynı silahı yeniden alınca (silah_al) halka patlaması: SeviyePatlamasi.
## v5.19: HER SİLAHIN NAMLUDA KENDİ KİTİ var (_kit): seviyeden bağımsız,
## silahın kimliğine göre namluya takılı küçük parçalar (soğutma delikleri,
## üç ağızlı namlu, lazer bobinleri, yakıt tüpü, hedef lazeri, roket tüpü,
## şimşek çatalları, bomba tamburu); silah rengiyle parlar. Kit çizimi
## `_draw`da piksel piksel (_p, _cizgi) yapılır, resim dosyası yoktur.
class_name SilahAurasi
extends Node2D

const ALTIN := Color(1.0, 0.82, 0.3)          # 3. seviye rengi
const METAL := Color("26262f")                # kit gövde rengi
const METAL_ACIK := Color("8c8ca4")           # kit vurgu rengi

var oyuncu
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var o = oyuncu
	if o == null or not o.canli() or not o.visible:
		return
	var hd_aktif: bool = o.gorunum.hd != null and o.gorunum.hd.visible
	if o.dalgin() or not (hd_aktif or o.gorunum.sprite.visible):
		return
	var v: SilahVerisi = o.tabanca.veri()
	var renk: Color = v.renk
	var s: int = o.silah_seviye
	var egimde: bool = v.yayilim == 0.0 and o.egimde()
	var namlu: Vector2 = o.tabanca.namlu_konum(o.nisan, egimde, o.tabanca.durum(), o.no)
	var aci := deg_to_rad(Tabanca.aci_derece(o.nisan, egimde))
	var yon := Vector2.from_angle(aci)
	# Merdivende silah çekilmiş durmaz; kit çizilmez.
	if o.dm.ad != "merdiven":
		if not hd_aktif:
			_kit(v.kimlik, namlu - yon * 2.0, yon, renk)
		if o.tabanca.guc > 0.0 and not Erisim.sakin():
			# Aşırı güçte plazma odasındaki yük namluya toplanır.
			for j in 3:
				var faz := fposmod(_t * 2.0 + float(j) / 3.0, 1.0)
				var nokta := namlu - yon * (11.0 - faz * 10.0) + yon.orthogonal() * sin(faz * TAU) * (3.0 - faz * 2.0)
				draw_circle(nokta, 1.0 + faz, Color(0.31,0.97,0.91,0.64 * Erisim.isabet_carpan()))
	if s < 2:
		return
	var nabiz := 0.5 + 0.5 * sin(_t * 9.0)
	# 3: oyuncunun çevresinde altın ışık
	if s >= 3:
		var ga := 0.1 + 0.08 * nabiz
		draw_circle(Vector2(0, -16), 15.0, Color(ALTIN, ga * 0.6))
		draw_circle(Vector2(0, -16), 10.0, Color(ALTIN, ga))
	# namlu boyunca parlayan şerit (geriye doğru)
	var serit := renk.lightened(0.4) if s == 2 else ALTIN
	draw_line(namlu - yon * 12.0, namlu - yon * 2.0, Color(serit, 0.55 + 0.3 * nabiz), 2.0)
	draw_line(namlu - yon * 11.0, namlu - yon * 3.0, Color(1, 1, 1, 0.5 + 0.4 * nabiz), 1.0)
	# namlu ucunda dönen enerji halkası (3'te iki tane)
	var r := 3.5 + nabiz
	_halka(namlu, r, renk.lightened(0.3), _t * 6.0)
	if s >= 3:
		_halka(namlu, r + 2.5, ALTIN, -_t * 8.0)
		for k in 3:
			var a := _t * 7.0 + k * TAU / 3.0
			var p := namlu + Vector2(cos(a), sin(a) * 0.6) * (r + 4.0)
			_p(p, Color(1.0, 0.95, 0.6))


# Namluya takılı silaha özgü parçalar. b: namlu ucu, yon: nişan yönü,
# u: yönün dik "üst" vektörü (sola bakınca ters çevrilir ki parçalar hep
# silahın üstünde dursun).
func _kit(kimlik: String, b: Vector2, yon: Vector2, renk: Color) -> void:
	var u := Vector2(yon.y, -yon.x)
	if yon.x < -0.1 or (absf(yon.x) <= 0.1 and u.x > 0.0):
		u = -u
	var nabiz := 0.5 + 0.5 * sin(_t * 6.0)
	var parlak := renk.lightened(0.45)
	var kare := int(_t * 60.0)
	match kimlik:
		"normal":
			# silahın gerisinde tek parlak nokta
			_p(b - yon * 9.0 + u * 2.0, Color(parlak, 0.5 + 0.5 * nabiz))
		"hizli":
			# hızlı ateş: üç sıra parlak nokta (soğutma delikleri) ve ağız çubuğu
			for t in [5.0, 8.0, 11.0]:
				_p(b - yon * t + u * 1.0, Color(parlak, 0.6 + 0.4 * nabiz))
			_cizgi(b + u * 2.0, b - u * 2.0, METAL)
			_p(b + u * 2.0, METAL_ACIK)
		"yayilim":
			# yayılım: üç yöne dağılan çatal ağızlı namlu
			for a in [-0.55, 0.0, 0.55]:
				var d := yon.rotated(a)
				_cizgi(b, b + d * 4.0, METAL)
				_p(b + d * 4.0, parlak)
		"lazer":
			# lazer: namlu boyunca titreşen bobin çizgileri ve ağızda lens
			for t in [3.0, 6.0, 9.0]:
				var c := Color(parlak, 0.55 + 0.45 * sin(_t * 8.0 - t))
				_cizgi(b - yon * t + u * 2.0, b - yon * t - u * 2.0, c)
			draw_circle(b, 2.2, Color(renk, 0.35 + 0.25 * nabiz))
			_p(b, Color.WHITE)
		"alev":
			# alev: yan yakıt tüpü ve ağızda titreyen alev
			_cizgi(b - yon * 6.0 - u * 3.0, b - yon * 13.0 - u * 3.0, Color("ff8a30"))
			_cizgi(b - yon * 6.0 - u * 4.0, b - yon * 13.0 - u * 4.0, Color("8a3a14"))
			var titre := float((kare / 3) % 3)
			_p(b + yon * (1.0 + titre * 0.5), Color("ffd040"))
			_p(b + yon * 1.0 + u * (1.0 if titre == 1.0 else 0.0), Color("ff7020"))
		"gudumlu":
			# güdümlü: ileriye doğru sönen hedef lazeri noktaları ve küçük gözlük
			for t in range(4, 44, 4):
				_p(b + yon * float(t), Color(parlak, 0.55 * (1.0 - t / 44.0)))
			_cizgi(b - yon * 7.0 + u * 2.0, b - yon * 7.0 + u * 3.0, METAL_ACIK)
			_p(b - yon * 6.0 + u * 3.0, Color(parlak, 0.7 + 0.3 * nabiz))
		"roket":
			# roket: çift metal boru, turuncu bantlar ve uçta roket
			_cizgi(b + u * 2.0, b - yon * 14.0 + u * 2.0, METAL)
			_cizgi(b - u * 2.0, b - yon * 14.0 - u * 2.0, METAL)
			_cizgi(b - yon * 9.0 + u * 2.0, b - yon * 9.0 - u * 2.0, Color("ff9a30"))
			_cizgi(b - yon * 10.0 + u * 2.0, b - yon * 10.0 - u * 2.0, Color("ff9a30"))
			_p(b + yon * 1.0, Color("ffb050"))
		"simsek":
			# şimşek: iki metal çatal arasında çakan kıvılcım
			_cizgi(b + u * 2.0, b + u * 2.0 + yon * 3.0, METAL_ACIK)
			_cizgi(b - u * 2.0, b - u * 2.0 + yon * 3.0, METAL_ACIK)
			var adim := 8 if Erisim.yumusak() else 2      # v5.32: YUMUŞAK: yavaş çakma
			if (kare / adim) % 3 != 0:
				var k := float((kare / adim) % 2) * 2.0 - 1.0
				_p(b + yon * 3.0 + u * 1.0, Color.WHITE)
				_p(b + yon * (3.0 + k), parlak)
				_p(b + yon * 3.0 - u * 1.0, Color.WHITE)
		"sekme":
			# sekme: namlunun gerisinde yuvarlak bomba tamburu
			var m := b - yon * 9.0 - u * 3.0
			draw_circle(m.floor() + Vector2(0.5, 0.5), 3.0, METAL)
			_cizgi(m - yon * 2.0, m + yon * 2.0, Color("ffd060"))
			_p(m + u * 1.0, METAL_ACIK)


func _p(p: Vector2, c: Color) -> void:
	if Ayar.evren == 64:
		draw_circle(p, 0.75, c, true, -1.0, true)
	else:
		draw_rect(Rect2(p.floor(), Vector2.ONE), c)


func _cizgi(a: Vector2, b: Vector2, c: Color) -> void:
	if Ayar.evren == 64:
		draw_line(a, b, c, 1.1, true)
		return
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		_p(a.lerp(b, float(i) / maxf(n, 1)), c)


func _halka(m: Vector2, r: float, c: Color, bas: float) -> void:
	# kesik kesik dönen halka: 3 yay
	for k in 3:
		var a := bas + k * TAU / 3.0
		draw_arc(m, r, a, a + 1.4, 14 if Ayar.evren == 64 else 6, c, 1.0, Ayar.evren == 64)


## Seviye atlayınca oyuncunun çevresinde genişleyen halkalar.
class SeviyePatlamasi extends Node2D:
	var renk := Color.WHITE
	var seviye := 2
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / 0.6
		var c := renk if seviye < 3 else SilahAurasi.ALTIN
		for i in seviye:
			var r := 8.0 + (k * 46.0) - i * 9.0
			if r > 0.0:
				draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(c, (1.0 - k) * 0.9), 2.0 if i == 0 else 1.0)
		if seviye >= 3:
			for i in 8:
				var a := i * TAU / 8.0 + k
				draw_line(Vector2.from_angle(a) * (6.0 + k * 20.0), Vector2.from_angle(a) * (10.0 + k * 34.0),
					Color(1.0, 0.95, 0.6, 1.0 - k), 1.0)
