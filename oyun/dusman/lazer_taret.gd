## Lazer tareti: oyuncuya bakar; bekler, namlusu parlar (uyarı), sonra
## ekran boyunca uzun kırmızı bir ışın atar. Altından yatarak geçilir ya da
## doğru anda üstünden zıplanır. 8 isabet.
##
## v5.39 CANLANDIRMA (tasarım aynı, sprite iki katmana ayrıldı: sabit taban + dönen kafa):
##   - NİŞAN: kafa (yuvarlak gövde + namlu) sapın tepesi etrafında oyuncuyu +-35 derecelik
##     yayda yavaşça (0,8 derece/kare) izler. Şarjın son KILIT karesinde nişan KİLİTLENİR
##     (çekirdek sabit parlar, kısa ses): oyuncu kaçabilir. Işın kilitli yönde gider;
##     hedef noktası eskisi gibi baş hizasıdır (yatan oyuncu altından geçer).
##   - Şarjda çekirdekte içe büzülen halkalar, namlu ucunda büyüyen enerji küresi.
##   - Atışta namlu ucunda yıldız alevi (NamluAlevi.dusman), kafa sap üstünde yaylı geri tepme,
##     ışın başında / sonunda küre parlaması; taban sabit.
##   - Canı <= %40: çekirdek nabız gibi atar (Erisim: YUMUŞAK yavaş sinüs, KAPALI sabit ton).
##   - Ölünce: namlu, iki gövde yarısı ve çekirdek parçaları yay çizip düşer, seker, söner;
##     geride duman tüten kararmış taban kalır.
##
## v5.54: GÖRÜNÜM kullanıcının yeni taret sayfasından (araclar/grafik/v554/taret.py -> assets/v554/taret):
##   KAFA = lzr_bekle_0..2 / lzr_sarj_0..6 / lzr_ates_0..2 (tek parça kapsul + dayanak; kapsul merkezi
##   etrafında +-35 derece döner, sola bakınca ayna), TABAN = lzr_taban (yalnız sabit ayak şeridi), moloz
##   lzr_enkaz. Nişan / kilit / şarj halkaları / ışın mantığı DEĞİŞMEDİ (halkalar merceğin üstünde). Namlu alevi
##   NamluAlevi, ölüm patlaması fx_bpat (Dunya.patlama büyük + araç) + fx_duman; çizilmiş parça uçuşu (Enkaz) kalktı.
##   HD görünümde kafa, arkası kaidenin içinde kalsın diye taban (lzr_taban) ile ön kaide (lzr_on) arasında döner.
extends Dusman

const BEKLE := 110
const SARJ := 46
const KILIT := 16               # şarjın son bu kadar karesinde nişan kilitli
const ATES := 34
const SOGU := 18
const PIVOT := Vector2(0, -27.6)         # kapsul merkezi: kafanın dönme noktası (taret köküne göre; taret.py meta.json)
const NAMLU_YEREL := Vector2(27.9, -1.8)  # kafa yerelinde (sağa bakan) namlu ağzı (mercek ön kenarı)
const CEKIRDEK_YEREL := Vector2(20.0, -1.8)   # mercek merkezi
const CEKIRDEK_HD := Vector2(24.4, -1.8)
const YAY := 35.0                        # derece, en çok sapma
const TAKIP := 0.8                       # derece / kare
const TEPME := 0.105                     # radyan (yaklaşık 6 derece), kafanın geri devrilmesi
const SARJ_KARE := 7                     # lzr_sarj_0..6

const KURE_DIS := Color(0.85, 0.12, 0.08)
const KURE_ORTA := Color(1.0, 0.5, 0.12)
const KURE_CEKIRDEK := Color(1.0, 0.92, 0.6)

var _sola := true
var _t := 0
var _evre := 0
var _isin: Isin
var _isin_alan: Area2D
var _kafa: Node2D
var _kafa_spr: Sprite2D
var _taban_spr: Sprite2D
var _on_spr: Sprite2D
var _sap := 0.0                  # nişan sapması (radyan, + aşağı)
var _kilit := false
var _arka_say := 0
var _tepme_t := -1               # atıştan beri geçen kare (-1: yok)
var _isin_son := Vector2.ZERO    # ışının bittiği nokta (taret yerelinde)
var _isin_carpti := false
var _malzeme_tamam := false
var _rng := RandomNumberGenerator.new()


class Isin:
	extends Node2D
	var uzunluk := 0.0
	var kalin := 0

	func _draw() -> void:
		if uzunluk <= 0 or Sprites.atlas == null:
			return
		if Ayar.evren == 64:
			CizHD.isik(self, Vector2.ZERO, Vector2(uzunluk, 0), Color("ff4a30"), 1.6 + 1.5 * kalin)
			CizHD.bulut(self, Vector2.ZERO, 5.0 + 2.0 * kalin, Color(1.0, 0.7, 0.45, 0.8))
			return
		var agiz = Sprites.index.get("lazer_agiz_%d" % kalin)
		var parca = Sprites.index.get("lazer_isin_%d" % kalin)
		if agiz == null or parca == null:
			return
		var x := 0.0
		var ilk := true
		while x < uzunluk:
			var o = agiz if ilk else parca
			var w := minf(16.0, uzunluk - x)
			draw_texture_rect_region(Sprites.atlas, Rect2(x, -8, w, 16), Rect2(o[0], o[1], w, 16))
			x += 16.0
			ilk = false


## v5.39: taretin üstündeki efekt katmanı (küre, halka, nabız, titreme çizgileri).
class Fx:
	extends Node2D
	var ana

	func _physics_process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if ana != null and is_instance_valid(ana) and not ana.olu:
			ana._fx_ciz(self)


func kur() -> void:
	puan = 1000
	can.kur(8)
	kutular(0, Rect2(-28, -44, 56, 44), Rect2(-28, -44, 56, 44))
	govde_kutu.monitorable = false
	yere_otur(0)
	_sola = oyuncu_solda()
	_t = ilk_ates(60)
	_rng.seed = hash(str(global_position))
	# v5.39: tek sprite yerine iki katman (anahtar boş: Dusman'ın kendi sprite'ı gizli kalır)
	anahtar = ""
	kod = 0
	_taban_spr = Sprite2D.new()
	_taban_spr.centered = false
	Sprites.show(_taban_spr, "lzr_taban")
	add_child(_taban_spr)
	_kafa = Node2D.new()
	_kafa.position = PIVOT
	add_child(_kafa)
	_kafa_spr = Sprite2D.new()
	_kafa_spr.centered = false
	Sprites.show(_kafa_spr, "lzr_bekle_0")
	_kafa.add_child(_kafa_spr)
	_on_spr = Sprite2D.new()
	_on_spr.centered = false
	if Ayar.evren == 64:
		Sprites.show(_on_spr, "lzr_on")
	add_child(_on_spr)
	_isin = Isin.new()
	add_child(_isin)
	_isin_alan = tehlike(Rect2(0, -8, 1, 16), "lazer_taret")
	var fx := Fx.new()
	fx.ana = self
	add_child(fx)


# --------------------------------------------------------------- nişan ----

func _yon_isareti() -> float:
	return -1.0 if _sola else 1.0


## Kafanın dönmesi (radyan): sola bakarken ayna olduğu için işaret ters; tepme namluyu kaldırır.
func _kafa_donusu() -> float:
	return _yon_isareti() * (_sap - _tepme_degeri())


func _tepme_degeri() -> float:
	if _tepme_t < 0:
		return 0.0
	var t := float(_tepme_t)
	return TEPME * exp(-t / 6.0) * cos(t * 0.18)


## Kafa yerelindeki bir noktanın taret köküne göre konumu.
func _kafa_noktasi(yerel: Vector2) -> Vector2:
	return PIVOT + Vector2(_yon_isareti() * yerel.x, yerel.y).rotated(_kafa_donusu())


func _namlu_yerel() -> Vector2:
	return _kafa_noktasi(NAMLU_YEREL)


## Işının yönü (kilitli / izlenen nişan; tepme katılmaz).
func _isin_yonu() -> Vector2:
	return Vector2(_yon_isareti() * cos(_sap), sin(_sap))


func _takip() -> void:
	var o = en_yakin_oyuncu()
	if o == null:
		return
	# baş hizası: eski yatay ışınla aynı yükseklik; yatan oyuncu altından geçer
	var hedef: Vector2 = hedef_noktasi(o) + Vector2(0, -18)
	var p: Vector2 = global_position + PIVOT + Vector2(0, NAMLU_YEREL.y)
	var dx: float = hedef.x - p.x
	if _evre == 0 and dx * _yon_isareti() < -24.0:
		_arka_say += 1
		if _arka_say >= 24:
			_sola = not _sola      # oyuncu arkada kaldı: yüz çevir (yalnız beklerken)
			_sap = 0.0
			_arka_say = 0
	else:
		_arka_say = 0
	var ist := atan2(hedef.y - p.y, maxf(absf(dx) - 24.0, 12.0))
	ist = clampf(ist, -deg_to_rad(YAY), deg_to_rad(YAY))
	_sap = move_toward(_sap, ist, deg_to_rad(TAKIP))


func davran(_delta: float) -> void:
	if not _malzeme_tamam:
		_malzeme_tamam = true
		if bulasik:      # Kovan sarmasının gölgelendiricisi katmanlara da geçsin
			_kafa_spr.material = sprite.material
			_taban_spr.material = sprite.material
			_on_spr.material = sprite.material
	_t -= 1
	match _evre:
		0:
			_takip()
			if _t <= 0 and global_position.x - dunya.cam.x < Dunya.VIEW.x - 24:
				_evre = 1
				_t = SARJ
				_kilit = false
				dunya.ses("charge")
		1:
			if _t > KILIT:
				_takip()
			elif not _kilit:
				_kilit = true
				dunya.yonlu_ses("turret",global_position.x)           # kilitlenme: kısa uyarı sesi
			if _t <= 0:
				_evre = 2
				_t = ATES
				_ates_basla()
		2:
			if _t <= 0:
				_evre = 3
				_t = SOGU
		3:
			if _t <= 0:
				_evre = 0
				_t = ates_arasi(BEKLE)
				_kilit = false
	if _tepme_t >= 0:
		_tepme_t += 1
		if _tepme_t > 40:
			_tepme_t = -1
	# v5.54: kafa karesi: bekleme döngüsü, şarj ilerlemesi (kilit: son kare), ateş (yumuşak 3 kare döngüsü)
	var anah := "lzr_bekle_%d" % [0, 1, 2, 1][(dunya.frame / 14) % 4]
	match _evre:
		1:
			var ilr := clampf(float(SARJ - _t) / float(SARJ), 0.0, 1.0)
			anah = "lzr_sarj_%d" % mini(int(ilr * SARJ_KARE), SARJ_KARE - 1)
		2:
			anah = "lzr_ates_0" if Erisim.flas_kademe() != Erisim.FLAS_NORMAL else "lzr_ates_%d" % ((dunya.frame / 5) % 3)
		3:
			anah = "lzr_bekle_0"
	Sprites.show(_kafa_spr, anah)
	_kafa_spr.position.y = 2.2 if anah.begins_with("lzr_ates") else 0.0      # ateş karelerinde mercek 2 piksel yukarıda çizili
	var geri := clampf(_tepme_degeri() / TEPME, 0.0, 1.0) * 1.5
	_kafa.position = PIVOT - _isin_yonu() * geri
	_kafa.rotation = _kafa_donusu()
	_kafa.scale.x = _yon_isareti()
	_taban_spr.scale.x = _yon_isareti()
	_on_spr.scale.x = _yon_isareti()
	# ışın
	var acik := _evre == 2
	var boy := 0.0
	if acik:
		boy = _isin_boyu()
	_isin.uzunluk = boy
	_isin.kalin = 1 if acik and Erisim.bit(_t, 1) else 0
	var nm := _namlu_yerel()
	var yon := _isin_yonu()
	_isin.position = nm
	_isin.rotation = yon.angle()
	_isin.scale.y = -1.0 if _sola else 1.0
	_isin.queue_redraw()
	_isin_alan.monitorable = acik and ATES - _t >= 4
	if acik:
		_isin_son = nm + yon * boy
		_isin_alan.position = nm
		_isin_alan.rotation = yon.angle()
		Kutular.boyutla(_isin_alan, Rect2(0, -8, maxf(boy, 1.0), 16))
		if _isin_carpti and _t % 5 == 0 and ATES - _t >= 4:
			Parcacik.kivilcim(global_position + _isin_son, -yon, 3, Color(1.0, 0.55, 0.2))


func _ates_basla() -> void:
	dunya.ses("fire_3")
	dunya.salla(0.05)
	_tepme_t = 0
	var yon := _isin_yonu()
	NamluAlevi.dusman(dunya, global_position + _namlu_yerel(), yon.angle(), Color(1.0, 0.55, 0.15), 1.3)


## Işın boyu: namlu ağzından kilitli yönde, katı kareye ya da ekran kenarına kadar.
func _isin_boyu() -> float:
	var yon := _isin_yonu()
	var bas: Vector2 = global_position + _namlu_yerel()
	var n := 0.0
	_isin_carpti = false
	var sol: float = dunya.cam.x - 8.0
	var sag: float = dunya.cam.x + Dunya.VIEW.x + 8.0
	var ust: float = dunya.cam.y - 16.0
	var alt: float = dunya.cam.y + Dunya.VIEW.y + 16.0
	while n < 560.0:
		var q: Vector2 = bas + yon * n
		if q.x < sol or q.x > sag or q.y < ust or q.y > alt:
			break
		if dunya.fizik.kati_mi(floori(q.x) >> 4, floori(q.y) >> 4):
			_isin_carpti = true
			break
		n += 4.0
	return n


# ------------------------------------------------------- efekt katmanı ----

func _disk(c: Node2D, p: Vector2, r: float, renk: Color) -> void:
	if Ayar.evren == 64:
		c.draw_circle(p, r + 0.3, renk, true, -1.0, true)
		return
	var q := p.floor()
	var ri := int(ceil(r))
	for y in range(-ri, ri + 1):
		for x in range(-ri, ri + 1):
			if float(x * x + y * y) <= r * r + 0.25:
				c.draw_rect(Rect2(q + Vector2(x, y), Vector2.ONE), renk)


func _halka(c: Node2D, p: Vector2, r: float, renk: Color) -> void:
	if Ayar.evren == 64:
		c.draw_arc(p, r, 0.0, TAU, 32, renk, 1.0, true)
		return
	var q := p.floor()
	var ri := int(ceil(r)) + 1
	for y in range(-ri, ri + 1):
		for x in range(-ri, ri + 1):
			if absf(sqrt(float(x * x + y * y)) - r) < 0.55:
				c.draw_rect(Rect2(q + Vector2(x, y), Vector2.ONE), renk)


## Enerji küresi: koyu kırmızı dış, turuncu orta, sıcak çekirdek (flaş kademesine göre kısılır).
func _kure(c: Node2D, p: Vector2, r: float) -> void:
	if r < 0.8:
		return
	var sicak := KURE_ORTA.lerp(KURE_CEKIRDEK, 0.35 + 0.65 * Erisim.flas_carpan())
	_disk(c, p, r, KURE_DIS)
	if r >= 2.0:
		_disk(c, p, r - 1.0, KURE_ORTA)
	if r >= 3.0:
		_disk(c, p, r - 2.0, sicak)
	else:
		_disk(c, p, maxf(r - 1.0, 0.5), sicak)


func _nabiz_alfa() -> float:
	if Erisim.flas_kademe() == Erisim.FLAS_KAPALI:
		return 0.45                          # sabit ton
	var donem := 96.0 if Erisim.yumusak() else 40.0   # en çok 1,5 Hz (YUMUŞAK ~0,6 Hz)
	return 0.15 + 0.7 * (0.5 + 0.5 * sin(float(dunya.frame) * TAU / donem))


func _fx_ciz(c: Node2D) -> void:
	var yx := _yon_isareti()
	var cekirdek := _kafa_noktasi(CEKIRDEK_HD if Ayar.evren == 64 else CEKIRDEK_YEREL)
	var nm := _namlu_yerel()
	var n_atis := ATES - _t
	match _evre:
		1:
			var ilerleme := clampf(float(SARJ - _t) / float(SARJ), 0.0, 1.0)
			# çekirdeğe içe büzülen halkalar
			for i in 2:
				var faz := fposmod(ilerleme * 2.0 + float(i) * 0.5, 1.0)
				_halka(c, cekirdek, 10.0 - 8.0 * faz, Color(1.0, 0.25, 0.15, 0.25 + 0.6 * faz))
			if _kilit:
				# kilit: sabit halka + artı nişangâh (parlaklık flaş kademesine göre kısılır)
				var ka := 0.4 + 0.5 * Erisim.flas_carpan()
				_halka(c, cekirdek, 5.0, Color(1.0, 0.8, 0.45, ka))
				var q := cekirdek.floor()
				for u in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					CizHD.blok(c, Rect2(q + u * 8.0, Vector2.ONE), Color(1.0, 0.8, 0.45, ka))
					CizHD.blok(c, Rect2(q + u * 9.0, Vector2.ONE), Color(1.0, 0.8, 0.45, ka))
			# namluda büyüyen küre
			var r := 0.8 + 4.2 * ilerleme
			if Erisim.bit(_t, 2) == 1 and not Ayar.yanip_yumusak:
				r += 0.5
			_kure(c, nm + Vector2(yx * 2.0, 0), r)
		2:
			var r2 := 3.5
			if n_atis < 3:
				r2 = 7.0
			elif n_atis < 7:
				r2 = 5.5
			elif _t <= 6:
				r2 = 5.5          # ışın bitiminde küre parlaması
			_kure(c, nm + Vector2(yx * 2.0, 0), r2)
			if n_atis >= 4:
				# ışının bittiği yerde küre
				var re := 3.0 + (1.0 if Erisim.bit(_t, 3) == 1 else 0.0)
				if _t <= 6:
					re = 5.0
				_kure(c, _isin_son, re)
		3:
			var r3 := 3.0 - float(SOGU - _t) * 0.4
			_kure(c, nm + Vector2(yx * 2.0, 0), r3)
	# kilit ve ateş sırasında çekirdek: kırmızı-turuncu parıltı, merkezde sıcak nokta
	if (_evre == 1 and _kilit) or _evre == 2:
		var sicak := Color(1.0, 0.5, 0.18).lerp(Color(1.0, 0.9, 0.65), Erisim.flas_carpan())
		_disk(c, cekirdek, 3.5, Color(1.0, 0.2, 0.1, 0.55))
		_disk(c, cekirdek, 2.5, Color(1.0, 0.35, 0.12))
		_disk(c, cekirdek, 1.2, sicak)
	# canı <= %40: çekirdek nabzı (ateş etmiyorken)
	if can.oran() <= 0.4 and (_evre == 0 or _evre == 3):
		var a := _nabiz_alfa()
		_disk(c, cekirdek, 3.0, Color(1.0, 0.45, 0.3, a * 0.8))
		_disk(c, cekirdek, 1.5, Color(1.0, 0.8, 0.6, a))
		_halka(c, cekirdek, 5.0, Color(1.0, 0.25, 0.15, a * 0.7))
	# atış sonrası gövdede küçük titreme çizgileri
	if _tepme_t >= 2 and _tepme_t <= 10:
		var g := Color(0.85, 0.85, 0.9, 0.85)
		c.draw_line(PIVOT + Vector2(-yx * 30.0, -14.0), PIVOT + Vector2(-yx * 33.0, -17.0), g, 1.0)
		c.draw_line(PIVOT + Vector2(-yx * 32.0, -8.0), PIVOT + Vector2(-yx * 36.0, -9.0), g, 1.0)
		c.draw_line(PIVOT + Vector2(-yx * 30.0, -2.0), PIVOT + Vector2(-yx * 33.0, 0.0), g, 1.0)


# ------------------------------------------------------------------ ölüm ----

func oldu() -> void:
	_isin.uzunluk = 0
	_isin.queue_redraw()
	_isin_alan.set_deferred("monitorable", false)
	dunya.ses("explosion")
	# v5.54: büyük patlama (fx_bpat) kafanın olduğu yerde; patlama örtünce taban molozla değişir, kafa gizlenir
	var kp: Vector2 = global_position + _kafa_noktasi(Vector2.ZERO)
	dunya.patlama(kp, true, true)
	get_tree().create_timer(8.0 / 60.0, false, true).timeout.connect(func():
		if is_instance_valid(self):
			_kafa.visible = false
			_on_spr.visible = false
			_taban_spr.scale = Vector2.ONE
			Sprites.show(_taban_spr, "lzr_enkaz")
			renk = Color(0.8, 0.8, 0.85))
	TaretEfekt.parcala(dunya, kp, _vurus_yonu if _vurus_yonu != Vector2.ZERO else Vector2.UP, 12)
	if Sprites.has("fx_duman_0"):
		EfektKare.oynat(dunya.efektler, global_position + Vector2(0, -4), "fx_duman", 8, 7, 0, false, Color(1, 1, 1, 0.85), 1.4)
	TaretEfekt.duman_tuttur(self, Vector2(0, -12), 220)
