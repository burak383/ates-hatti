## 2. aşamanın yaratıkları (tek betik, tür attrs'ta). Her birinin bir
## nedeni var - asker değil, yabancı bir ekosistemin hayvanları:
##   0 YENGEÇ     yerde sana koşar, son adımları atılarak geçer
##   1 SIÇRAYAN   bekler, sonra yay çizerek üstüne sıçrar
##   2 AHTAPOT    yerin üstünde süzülür, dümdüz aşağı spor bırakır
##   3 SALYANGOZ  durur, yaklaşınca 3 asit damlası yelpazesi tükürür
##   4 SOLUCAN    yerin altında saklanır (vurulmaz), üstünden geçince çıkıp ısırır
##   5 KURBAĞA    devriye gezer, sana sıçrar, zıpkınını saplar
##   6 BALIK      suda yaşar, sana doğru yay çizerek sıçrar
##   7 SPOR       süzülen spor: sana yaklaşır, vurulunca / yakında 6 damlaya patlar
##   8 YUMURTA    yumurta kümesi: yakınındayken yengeç çıkarır (8 isabet)
##   9 MAYIN      sudaki yüzen mayın: değmek öldürür
extends Dusman

enum { YENGEC, SICRAYAN, AHTAPOT, SALYANGOZ, SOLUCAN, KURBAGA, BALIK, SPOR, YUMURTA, MAYIN }
const AD := ["yengec", "sicrayan", "ahtapot", "salyangoz", "solucan", "kurbaga", "balik", "spor", "yumurta", "mayin"]
const G := 720.0
const KUTU := [Rect2(-13, -10, 26, 25), Rect2(-12, -6, 24, 21), Rect2(-11, -15, 22, 30), Rect2(-14, -12, 28, 27),
	Rect2(-8, -14, 16, 29), Rect2(-12, -18, 24, 33), Rect2(-12, -9, 24, 18), Rect2(-6, -6, 12, 12),
	Rect2(-15, -9, 30, 24), Rect2(-16, -16, 32, 32)]
const CAN := [3, 3, 4, 6, 4, 5, 2, 1, 8, 3]
const PUAN := [300, 400, 500, 600, 500, 700, 300, 200, 1000, 300]

var cins := 0
var sola := true
var _t := 0
var _havada := false
var _evre := 0
var _bas := Vector2()
var _cocuklar: Array = []
# v5.40: yengeç kare animasyonları (kullanıcının sprite'ları: yürüme 8, saldırı 8, ölüm 10 kare)
const YENGEC_ADIM := 2.75           # px: yürüme karesi başına yol (8 kare = 22 px; ayak kaymasın)
const YENGEC_TELGRAF := 25          # fizik karesi (~0,42 sn): atılmadan önce kıskaç kaldırma uyarısı
const YENGEC_ATILMA := 23           # saldırı kareleri 4-7 (atılma + toparlanma)
const YENGEC_TELGRAF_ARA := 48     # fizik karesi: iki uyarı arası en az süre
const YENGEC_OLUM := [5, 5, 5, 5, 4, 4, 4, 4, 3, 3]   # ölüm karelerinin süresi (42 kare = 0,7 sn)
var _yk_f := 0.0                    # yürüme fazı (px cinsinden birikmiş yol)
var _yk_x := 0.0
var _yk_tel := 0
var _yk_sald := 0
var _yk_ara := 0
var _yk_olum := -1                  # >= 0: ölüm animasyonu oynuyor
# v5.43: sıçrayan yaratık kareleri (kullanıcının sayfası: sicrayan_bekle_0..5, _ziplama_0..7, _isir_0..5, _olum_0..8).
# Davranış / hasar / kutu aynı; yalnız çizim.
const SICRAYAN_OLUM := [5, 5, 6, 6, 6, 6, 7, 9, 16]   # ölüm karelerinin süresi (66 kare = 1,1 sn)
const SICRAYAN_KALKIS := 5          # fizik karesi: havadaki ilk kareler "kalkış" (toz) karesi
var _sc_olum := -1                  # >= 0: sıçrayan ölüm animasyonu
var _sc_hava := 0                   # havada geçen fizik karesi
var _sc_uzak := 9999.0              # oyuncuya uzaklık (yalnız çizim için)
# v5.54: ahtapot / salyangoz / kurbağa kareleri (kullanıcının sayfası A: ahtapot_bekle_0..5, _saldiri_0..5, _olum_0..7;
# salyangoz_yuru_0..3, _saldiri_0..7, _olum_0..7; kurbaga_hareket_0..5, _ates_0..5, _olum_0..7). Davranış / hasar / kutu aynı.
# Saldırı kareleri mermi anına eşlenir: ahtapot kare 2 = damla bırakılır (_t % 110 == 60), salyangoz kare 4 = tükürük
# (_evre == 10), kurbağa kare 2-4 = zıpkın uzar (24 karelik saplama penceresi; kurbağanın mermisi yok).
const YARATIK_OLUM := {
	AHTAPOT: [6, 6, 6, 6, 7, 8, 9, 14],
	SALYANGOZ: [6, 6, 6, 7, 7, 8, 9, 14],
	KURBAGA: [5, 5, 6, 6, 7, 8, 9, 14],
	SPOR: [5, 5, 6, 7, 8, 9],                  # v5.54 (sayfa B): yeşil buluta dağılır (40 kare)
	YUMURTA: [6, 6, 7, 8, 9, 14],              # yeşil sıvıya dağılır (50 kare)
}
# parlak yeşil bulut / sıvı karelerinin başladığı kare (ışık hassasiyetinde _s sürümü bundan itibaren); öncekilerde 3
const YARATIK_SOLUK := { SPOR: 1, YUMURTA: 2 }
# v5.54 (sayfa B): spor_ucus_0..3 / _olum_0..5; yumurta_bekle_0..3 / _catla_0..5 / _olum_0..5; mayin_nabiz_0..3;
# balik_ziplama_0..8; solucan_hareket_0..9. Yumurta kümesi: çatlama 42 fizik karesi, yavru (yengeç) kare 4 başında doğar.
# Mayın patlayınca oyunun kendi patlaması (patla). Balık sıçrayışı dikey hıza göre kare seçer; sayfadaki su sıçraması
# silindi (oyunun kendi su kıvılcımı var). Solucan: çıkış (_evre 1) / ısırık (2) / gömülme (3) kodun süreleriyle aynı.
const YUMURTA_CATLA := 42
const YUMURTA_DOGUM := 24
# v5.54 (3): çatlama bitince kabuk birden kapanmaz: yumurta_dolma_0..7 (kırık kabuk -> kabarma -> yumurtalar büyür ->
# parıltı (kare 6) -> dolu küme), kare başı 14 fizik karesi = 112 kare (~1,9 sn); sonra bekle'ye döner.
const YUMURTA_DOLMA_KARE := 8
const YUMURTA_DOLMA_SURE := 14
const YUMURTA_DOLMA_PARILTI := 6
const SOLUCAN_ISIR := [5, 6, 5, 4]
# v5.54 (2): solucan kutusu karenin görünen boyuna uyar. Kare tepesi (-çapa y; kare 5 en yüksek, 27 px) ile
# zemin (+15) arası; genişlik 24 (eski). Eski kutu -9..+9 idi, yüksek karelerde tepe ve alt dışarıda kalıyordu.
const SOLUCAN_UST := [7, 3, 0, -5, -7, -11, -7, 0, 6, 8]
const SOLUCAN_ZEMIN := 15.0
var _sol_kutu := -1
var _yu_t := -1                     # >= 0: yumurta çatlama animasyonu (fizik karesi)
var _bl_t := 0                      # balık havada geçen fizik karesi
const AHTAPOT_TELGRAF := 12         # fizik karesi: damla bırakılmadan önce saldırı karesi 0-1 (kare 2 = bırakma)
const AHTAPOT_SALDIRI := 36         # 6 kare x 6 fizik karesi
var _ah_t := -1                     # >= 0: ahtapot saldırı animasyonu oynuyor (fizik karesi)


func kur() -> void:
	cins = clampi(attrs & 15, 0, 9)
	puan = PUAN[cins]
	can.kur(CAN[cins])
	kutular(0, KUTU[cins], KUTU[cins])
	govde_kutu.set_meta("sebep", AD[cins])
	if cins == YENGEC:
		# Kabuğun kenarı ve kalkık kıskaçlar dahil tüm çizim hedef kalır.
		Kutular.boyutla(govde_kutu, Rect2(-10, -8, 20, 22))
		govde_kutu.monitorable = false
	_t = randi() % 40
	if cins in [YENGEC, SICRAYAN, SALYANGOZ, SOLUCAN, KURBAGA, YUMURTA]:
		govde_kur(15.0, 6.0, 18.0)
		yere_otur()
	_bas = global_position
	kareli_olum = cins == SICRAYAN or (YARATIK_OLUM.has(cins) and (cins != SPOR or Sprites.has("spor_olum_0")))
	match cins:
		SICRAYAN: _t = 30 + randi() % 50
		SALYANGOZ: _t = 40
		YUMURTA: _t = 60
		SOLUCAN, BALIK:
			_gizli(true)
			if cins == BALIK:
				_t = 40 + randi() % 60


# v5.32: yüzen mayın metaldir, öteki yaratıklar organik
func yuzey_turu() -> int:
	return Isabet.METAL if cins == MAYIN else Isabet.ORGANIK


func _gizli(evet: bool) -> void:
	hedef_kutu.monitorable = not evet
	govde_kutu.monitorable = not evet
	if evet:
		remove_from_group("hedef")
	elif not is_in_group("hedef"):
		add_to_group("hedef")


func davran(delta: float) -> void:
	_t += 1
	var o = en_yakin_oyuncu()
	var op: Vector2 = hedef_noktasi(o) if o else global_position
	match cins:
		YENGEC:
			if not _ucus(delta):
				# Yön uyarının başında kilitlenir. Arkaya geçmek ve sıçramak güvenli.
				var hiz := 0.0
				if _yk_sald > 0:
					_yk_sald -= 1
					hiz = 132.0
					if _yk_sald == 0:
						govde_kutu.monitorable = false
						_yk_ara = YENGEC_TELGRAF_ARA
				elif _yk_tel > 0:
					_yk_tel -= 1
					if _yk_tel == 0:
						_yk_sald = YENGEC_ATILMA
						govde_kutu.monitorable = true
				elif _yk_ara > 0:
					_yk_ara -= 1
					if _yk_ara < 36 and o and absf(op.x - global_position.x) < 36:
						sola = op.x > global_position.x
						hiz = 56.0
				elif o:
					sola = op.x < global_position.x
					var ux: float = absf(op.x - global_position.x)
					if ux < 78 and _suru_saldiriyor():
						hiz = -30.0 if ux < 62 else 0.0      # 12.28: sırasını bekler, üst üste binmez
					elif ux <= 56 and absf(op.y - global_position.y) < 34:
						_yk_tel = YENGEC_TELGRAF
					else:
						hiz = 48.0
				yuru(-1.0 if sola == (hiz >= 0.0) else 1.0, absf(hiz), delta, 15.0, G)
		SICRAYAN:
			_sc_uzak = (op - global_position).length() if o else 9999.0
			if _havada:
				_sc_hava += 1
			if not _ucus(delta):
				if o:
					sola = op.x < global_position.x        # v5.43: bakış oyuncuya döner (yalnız çizim)
				yuru(0.0, 0.0, delta, 15.0, G)
				if o and _t > 70 and absf(op.x - global_position.x) < 160:
					var h := Takim.ongoru(self, o, 0.5)
					_zipla(h, clampf(absf(h.x - global_position.x) / 40.0, 0.8, 2.4) * 60.0, -264.0)
		KURBAGA:
			_tuk_bekle -= 1
			if not _ucus(delta):
				if _tuk > 0:
					_kurbaga_tukur(o, op, delta)
				elif _evre > 0:
					_evre -= 1
					yuru(0.0, 0.0, delta, 15.0, G)
				elif o and _tuk_bekle <= 0 and _t > 30 and _tukurebilir(op):
					_tuk = KURBAGA_TUK_SURE
					_tuk_blob = dunya.asit_mermisi(_agiz(), "kurbaga")
					if _tuk_blob != null:
						_tuk_blob.sahip = self
					else:
						_tuk = 0
						_tuk_bekle = 60
				elif o and absf(op.x - global_position.x) < 34 and _t > 30:
					sola = op.x < global_position.x
					_evre = 24
					_t = 0
				elif o and absf(op.x - global_position.x) < 140 and _t > 80:
					var h := Takim.ongoru(self, o, 0.45)
					_zipla(h, clampf(absf(h.x - global_position.x) / 36.0, 1.0, 2.6) * 60.0, -228.0)
				else:
					if o:
						sola = op.x < global_position.x
					yuru(-1.0 if sola else 1.0, 36.0, delta, 15.0, G)
		AHTAPOT:
			if o:
				var dx: float = op.x - global_position.x
				global_position.x += clampf(dx * 0.01, -0.5, 0.5)
				sola = dx < 0
			global_position.y = _bas.y + sin(_t * 0.06) * 6.0
			if _ah_t >= 0:
				_ah_t += 1
				if _ah_t >= AHTAPOT_SALDIRI:
					_ah_t = -1
			elif _t % 110 == 60 - AHTAPOT_TELGRAF and o and absf(op.x - global_position.x) < 90 and Sprites.has("ahtapot_saldiri_0"):
				_ah_t = 0
			if _t % 110 == 60 and o and absf(op.x - global_position.x) < 90:
				dunya.dusman_mermisi(global_position + Vector2(0, 12), Vector2(0, 84), "ahtapot")
		SALYANGOZ:
			yuru(0.0, 0.0, delta, 15.0, G)
			if o:
				sola = op.x < global_position.x
			if _evre > 0:
				_evre -= 1
				if _evre == 10 and o:
					var from := global_position + Vector2(-12 if sola else 12, -6)
					var v := Dunya.nisanli_hiz(from, op, 1)
					for a in [-0.25, 0.0, 0.25]:
						dunya.dusman_mermisi(from, v.rotated(a), "salyangoz")
					dunya.yonlu_ses("enemy_fire",global_position.x)
			elif o and _t > 100 and absf(op.x - global_position.x) < 200:
				_evre = 40
				_t = 0
		SOLUCAN:
			_solucan(o, op)
		BALIK:
			_balik(o, op, delta)
		SPOR:
			if o:
				var d: Vector2 = op - global_position
				var hedef: Vector2 = dunya.spor_rotasi(global_position,op)
				global_position += global_position.direction_to(hedef) * 0.45
				if d.length() < 26:
					_spor_patla()
					return
			global_position.y += sin(_t * 0.1) * 0.3
		YUMURTA:
			yuru(0.0, 0.0, delta, 15.0, G)
			_cocuklar = _cocuklar.filter(func(c): return is_instance_valid(c) and not c.olu)
			if _yu_t >= 0:
				# v5.54: çatlama; yavru kare 4'te (kabuktan çıkarken) doğar
				_yu_t += 1
				if _yu_t == YUMURTA_DOGUM:
					_yumurta_dogur(o, op)
				if _yu_t >= YUMURTA_CATLA + _yumurta_dolma_suresi():
					_yu_t = -1
			elif o and _t > 240 and absf(op.x - global_position.x) < 180 and _cocuklar.size() < 2 and get_tree().get_nodes_in_group("dusman").size() < Dunya.DUSMAN_SINIRI:
				_t = 0
				if Sprites.has("yumurta_catla_0"):
					_yu_t = 0
				else:
					_evre = 20
					_yumurta_dogur(o, op)
			if _evre > 0:
				_evre -= 1
		MAYIN:
			global_position.y = _bas.y + sin(_t * 0.05) * 3.0
	_goster()


## Çatlamadan sonra dolma animasyonunun uzunluğu (kareler yoksa 0: eski davranış, kabuk hemen kapanır).
func _yumurta_dolma_suresi() -> int:
	return YUMURTA_DOLMA_KARE * YUMURTA_DOLMA_SURE if Sprites.has("yumurta_dolma_0") else 0


func _yumurta_dogur(o, op: Vector2) -> void:
	var c = dunya.dogur("yaratik", global_position + Vector2(0, -2), YENGEC)
	if c:
		c.sola = (op.x < global_position.x) if o else sola
		_cocuklar.append(c)


func _suru_saldiriyor() -> bool:
	for e in get_tree().get_nodes_in_group("dusman"):
		if e != self and e is Dusman and e.tur == "yaratik" and e.cins == YENGEC and e.dunya == dunya and not e.olu:
			if (e._yk_tel > 0 or e._yk_sald > 0) and absf(e.global_position.x - global_position.x) < 100:
				return true
	return false


## Havadaysa düşer, inince durur. Uçuyorsa true.
func _ucus(delta: float) -> bool:
	if not _havada:
		return false
	velocity.y += G * delta
	move_and_slide()
	if is_on_floor() and velocity.y >= 0.0:
		_havada = false
		velocity = Vector2.ZERO
		_t = 0
	return true


func _zipla(op: Vector2, vx: float, vy: float) -> void:
	sola = op.x < global_position.x
	_havada = true
	_sc_hava = 0
	velocity = Vector2((-1.0 if sola else 1.0) * vx, vy)
	dunya.ses("creature_jump")


func _solucan(o, op: Vector2) -> void:
	match _evre:
		0:
			if o and _t > 60 and absf(op.x - global_position.x) < 56:
				_evre = 1
				_t = 0
				hedef_kutu.monitorable = true
				add_to_group("hedef")
				dunya.ses("dive")
				sola = op.x < global_position.x
			elif o and _t > 60 and absf(op.x - global_position.x) < 190 and absf(op.y - global_position.y) < 30:
				# 12.28: toprağın altından oyuncuya yaklaşır; kabaran toz yerini belli eder.
				var yon := signf(op.x - global_position.x)
				if Takim.guvenli(self, yon, 10):
					global_position.x += yon * 0.6 * Takim.zeka()
					if _t % 9 == 0:
						Parcacik.kivilcim(global_position + Vector2(0, 14), Vector2.UP, 2, Color(0.62, 0.5, 0.36))
		1:
			if _t >= 20:
				_evre = 2
				_t = 0
				govde_kutu.monitorable = true
		2:
			if _t >= 60:
				_evre = 3
				_t = 0
				govde_kutu.monitorable = false
		3:
			if _t >= 20:
				_evre = 0
				_t = 0
				_gizli(true)


## v5.54 (2): solucan hasar + gövde kutusunu kare `fi`nin görünen boyuna ayarlar (kare değişince).
func _solucan_kutusu(fi: int) -> void:
	if fi == _sol_kutu or fi < 0 or fi >= SOLUCAN_UST.size():
		return
	_sol_kutu = fi
	var ust: float = SOLUCAN_UST[fi]
	var r := Rect2(-12.0, ust, 24.0, SOLUCAN_ZEMIN - ust)
	Kutular.boyutla(hedef_kutu, r)
	Kutular.boyutla(govde_kutu, r)


func _balik(o, op: Vector2, delta: float) -> void:
	if _havada:
		_bl_t += 1
		velocity.y += 576.0 * delta
		position += velocity * delta
		if velocity.y > 0 and global_position.y >= _bas.y:
			global_position = Vector2(global_position.x, _bas.y)
			_havada = false
			_gizli(true)
			_t = 0
			Parcacik.kivilcim(global_position, Vector2.UP, 6, Color(0.7, 0.9, 1.0))
		return
	if o and _t > 100 and absf(op.x - global_position.x) < 150:
		sola = op.x < global_position.x
		_havada = true
		_bl_t = 0
		_gizli(false)
		velocity = Vector2(clampf((Takim.ongoru(self, o, 0.6).x - global_position.x) / 60.0, -1.8, 1.8) * 60.0, -312.0)
		Parcacik.kivilcim(global_position, Vector2.UP, 8, Color(0.7, 0.9, 1.0))
		dunya.ses("creature_jump")


func _spor_patla() -> void:
	if _sc_olum >= 0:
		return
	# dört çapraz mermi: düz şeritler (tam altı, yanı) güvenli kalır; zorda altı yöne saçılır
	var zor := Ayar.zorluk == Ayar.ZOR
	for k in (6 if zor else 4):
		dunya.dusman_mermisi(global_position, Vector2.from_angle(k * TAU / 6.0 + 0.3 if zor else k * PI / 2.0 + PI / 4.0) * 72.0, "spor")
	if not olu:
		olu = true
		dunya.puan_ekle(puan)
		_kutulari_kapat()
	if Sprites.has("spor_olum_0"):
		# v5.54: yeşil buluta dağılma karesi (kodla patlama yok); mermiler yukarıda çıktı
		_sc_olum = 0
		dunya.ses(Isabet.ses_olum(self))
		return
	patla()


func oldu() -> void:
	if cins == SPOR:
		_spor_patla()
		return
	if cins == YENGEC and Sprites.has("yengec_olum_0"):
		# v5.40: ölüm kare animasyonu (çatlar, mor parlama, parçalar saçılır); kodla savrulma ve
		# patlama yok. Kutular _can_bitti'de kapandı; Bulaşık gölgelendiricisi sprite'ta kalır.
		_yk_olum = 0
		dunya.ses("explosion")
		return
	if cins == SICRAYAN or (YARATIK_OLUM.has(cins) and Sprites.has(AD[cins] + "_olum_0")):
		# v5.43: ölüm kare animasyonu (yeşil sıvıya ve dumana dağılır); kodla savrulma / patlama yok.
		# Havada ölürse yere inene kadar düşer (_ciz). Kutular _can_bitti'de kapandı.
		_sc_olum = 0
		velocity.x = 0.0
		dunya.ses(Isabet.ses_olum(self))
		return
	patla(cins == MAYIN or cins == YUMURTA)


## v5.40: yengeç ölüm animasyonunu burada çizer (Dusman._ciz anahtar'ı kullanır).
func _ciz() -> void:
	if _sc_olum >= 0:
		if _havada:
			_ucus(get_physics_process_delta_time())       # havada ölen: önce yere iner (kare 0'da bekler)
		else:
			_sc_olum += 1
		var sure: Array = YARATIK_OLUM.get(cins, SICRAYAN_OLUM)
		var t := _sc_olum
		var i := 0
		while i < sure.size() and t >= sure[i]:
			t -= sure[i]
			i += 1
		if i >= sure.size():
			queue_free()
			return
		# parlak yeşil sıvı karelerinde ışık hassasiyeti AZALTILMIŞ / KAPALI'da kısık sürüm
		var soluk: bool = Erisim.flas_kademe() != Erisim.FLAS_NORMAL and i >= YARATIK_SOLUK.get(cins, 3)
		anahtar = "%s_olum_%d%s" % [AD[cins] if YARATIK_OLUM.has(cins) else "sicrayan", i, "_s" if soluk else ""]
		if t == 0 and i == 2 and Parcacik.aktif != null:
			Parcacik.kivilcim(global_position + Vector2(0, 2), Vector2.UP, 5, Color(0.55, 1.0, 0.35))
		kod_attr = 0x40 if sola else 0
		super._ciz()
		if i == sure.size() - 1:
			sprite.self_modulate.a = 1.0 - float(t) / sure[i]      # son karede birden yok olmaz, söner
		return
	if _yk_olum >= 0:
		var t := _yk_olum
		var i := 0
		while i < YENGEC_OLUM.size() and t >= YENGEC_OLUM[i]:
			t -= YENGEC_OLUM[i]
			i += 1
		if i >= YENGEC_OLUM.size():
			queue_free()
			return
		# 6.-8. kareler: parlak mor / beyaz yıldız; ışık hassasiyeti AZALTILMIŞ / KAPALI'da kısık sürüm
		var soluk: bool = Erisim.flas_kademe() != Erisim.FLAS_NORMAL and i >= 5 and i <= 7
		anahtar = "yengec_olum_%d%s" % [i, "_s" if soluk else ""]
		if _yk_olum == 28:
			var p := global_position + Vector2(0, -2)
			if Parcacik.aktif != null:
				Parcacik.kivilcim(p, Vector2.UP, 5, Color(0.8, 0.4, 1.0))
			else:
				dunya.kivilcim(p)
		_yk_olum += 1
	super._ciz()


## v5.43: sıçrayan yaratığın kare seçimi (yalnız çizim). Havada: kalkış (toz) / yükseliş / tepe / düşüş;
## oyuncuya yakın düşüşte ısırık karesi; inişte toz karesi; yerde yakında ısırık; sıçramadan önce çömelme.
func _sc_kare() -> String:
	if _havada:
		if velocity.y > 0.0 and _sc_uzak < 56.0:
			return "sicrayan_isir_%d" % (1 if _sc_uzak > 44.0 else (2 if _sc_uzak > 30.0 else 3))
		if _sc_hava < SICRAYAN_KALKIS:
			return "sicrayan_ziplama_2"
		if velocity.y < -120.0:
			return "sicrayan_ziplama_3"
		return "sicrayan_ziplama_4" if velocity.y < 120.0 else "sicrayan_ziplama_5"
	if _t < 5:
		return "sicrayan_ziplama_6"                  # iniş (toz)
	if _t < 11:
		return "sicrayan_ziplama_7"                  # toparlanma
	if _sc_uzak < 30.0:
		return "sicrayan_isir_%d" % ((_t / 5) % 6)    # dibindeki oyuncuya ısırık
	if _t >= 60 and _t <= 70 and _sc_uzak < 160.0:
		return "sicrayan_ziplama_1"                  # sıçrama öncesi çömelme (süre / koşul aynı, yalnız uyarı)
	return "sicrayan_bekle_%d" % ((_t / 7) % 6)


## v5.54: salyangoz saldırı karesi (e = saldırıdan beri geçen fizik karesi, 0..39): kare 4 = tükürük, e == 30 (_evre == 10).
func _salyangoz_kare(e: int) -> int:
	for i in [[8, 0], [15, 1], [22, 2], [30, 3], [33, 4], [36, 5], [38, 6]]:
		if e < i[0]:
			return i[1]
	return 7


## v5.56: kurbağa asit tükürüğü. Orta mesafede (zıpkın menzilinin dışında) 40 karelik yükleme (ağızda büyüyen
## yeşil damla + ates_0 / ates_1 karesi = uyarı, ~0,67 sn), ates_2'de damla oyuncuya nişanlı atılır (tek mermi,
## sınıf 2 = 60 px/s x zorluk / mermi hızı), sonra toparlanma. Bekleme ates_arasi (zorluk) ile ölçeklenir.
const KURBAGA_TUK_SURE := 56
const KURBAGA_TUK_ATIS := 40
const KURBAGA_TUK_ARA := 210
var _tuk := 0
var _tuk_bekle := 20
var _tuk_blob: AsitTukuruk = null


func _agiz() -> Vector2:
	return global_position + Vector2(-14 if sola else 14, -5)


func _tukurebilir(op: Vector2) -> bool:
	var dx := absf(op.x - global_position.x)
	return dx >= 56.0 and dx <= 170.0 and absf(op.y - global_position.y) < 70.0


func _kurbaga_tukur(o, op: Vector2, delta: float) -> void:
	yuru(0.0, 0.0, delta, 15.0, G)
	var e := KURBAGA_TUK_SURE - _tuk
	if o and e < KURBAGA_TUK_ATIS - 10:
		sola = op.x < global_position.x
	_tuk -= 1
	if _tuk_blob != null and is_instance_valid(_tuk_blob) and _tuk_blob.yukleniyor:
		_tuk_blob.global_position = _agiz()
		if e == KURBAGA_TUK_ATIS:
			var v := Dunya.nisanli_hiz(_agiz(), op, 2) * Ayar.mermi_carpani() if o else Vector2(-60.0 if sola else 60.0, 0.0)
			_tuk_blob.birak(v)
			dunya.yonlu_ses("enemy_fire",global_position.x)
	if _tuk == 0:
		_tuk_bekle = ates_arasi(KURBAGA_TUK_ARA)
		_t = 0


## ates_0 / ates_1: uyarı (ağız şişer), 2-4: tükürük, 5: toparlanma.
func _kurbaga_tuk_kare(e: int) -> int:
	if e < 20: return 0
	if e < KURBAGA_TUK_ATIS: return 1
	if e < KURBAGA_TUK_ATIS + 4: return 2
	if e < KURBAGA_TUK_ATIS + 8: return 3
	if e < KURBAGA_TUK_ATIS + 12: return 4
	return 5


## v5.54: kurbağa atış karesi (e = 0..23): kare 2-4 zıpkın uzar, sonra toparlanma.
func _kurbaga_kare(e: int) -> int:
	for i in [[5, 0], [10, 1], [14, 2], [18, 3], [21, 4]]:
		if e < i[0]:
			return i[1]
	return 5


## v5.54: yumurta çatlama karesi (e = 0..41): 0-3 çatlar (6'şar kare), 4 yavru çıkar (kare 24'te doğar), 5 kabuk.
func _yumurta_kare(e: int) -> int:
	for i in [[6, 0], [12, 1], [18, 2], [24, 3], [33, 4]]:
		if e < i[0]:
			return i[1]
	return 5


## v5.54: balık sıçrama karesi dikey hıza göre (-312 çıkış ... +312 iniş); ilk 3 kare düz (sudan çıkış).
func _balik_kare() -> int:
	if _bl_t < 3:
		return 0
	var v := velocity.y
	if v < -260.0: return 1
	if v < -190.0: return 2
	if v < -110.0: return 3
	if v < -35.0: return 4
	if v < 35.0: return 5
	if v < 140.0: return 6
	if v < 240.0: return 7
	return 8


func _goster() -> void:
	var k := ""
	match cins:
		YENGEC:
			if _yk_tel > 0:
				k = "yengec_saldiri_%d" % (2 + (YENGEC_TELGRAF - _yk_tel) * 2 / YENGEC_TELGRAF)
			elif _yk_sald > 0:
				k = "yengec_saldiri_%d" % (4 + (YENGEC_ATILMA - _yk_sald) * 4 / YENGEC_ATILMA)
			elif Sprites.has("yengec_yuru_0"):
				_yk_f += absf(global_position.x - _yk_x)
				k = "yengec_yuru_%d" % (int(_yk_f / YENGEC_ADIM) % 8)
			else:
				k = "yengec_%d" % ((_t >> 2) % 4)
			# beklerken nefes alır
			sprite.scale.y = 1.0 + (0.03 * sin(_t * 0.1) if _yk_x == global_position.x else 0.0)
			_yk_x = global_position.x
		SICRAYAN: k = _sc_kare()
		AHTAPOT:
			if not Sprites.has("ahtapot_bekle_0"):
				k = "ahtapot_%d" % ((_t >> 3) % 4)
			elif _ah_t >= 0:
				k = "ahtapot_saldiri_%d" % clampi(_ah_t / 6, 0, 5)
			else:
				k = "ahtapot_bekle_%d" % ((_t >> 3) % 6)
		SALYANGOZ:
			if not Sprites.has("salyangoz_yuru_0"):
				k = "salyangoz_tukur_%d" % clampi((40 - _evre) / 4, 0, 9) if _evre > 0 else "salyangoz_dur_%d" % ((_t >> 4) % 4)
			elif _evre > 0:
				k = "salyangoz_saldiri_%d" % _salyangoz_kare(40 - _evre)
			else:
				k = "salyangoz_yuru_%d" % ((_t >> 4) % 4)
		SOLUCAN:
			match _evre:
				1: k = ("solucan_hareket_%d" % clampi(_t / 4, 0, 4)) if Sprites.has("solucan_hareket_0") else "tsolucan_cik_%d" % clampi(_t / 2, 0, 9)
				2: k = ("solucan_hareket_%d" % SOLUCAN_ISIR[(_t / 8) % 4]) if Sprites.has("solucan_hareket_0") else "tsolucan_isir_%d" % ((_t >> 2) % 6)
				3: k = ("solucan_hareket_%d" % (6 + clampi(_t / 5, 0, 3))) if Sprites.has("solucan_hareket_0") else "tsolucan_cik_%d" % clampi(9 - _t / 2, 0, 9)
				_: k = "-"
			if k.begins_with("solucan_hareket_"):
				_solucan_kutusu(int(k.get_slice("_", 2)))
		KURBAGA:
			if not Sprites.has("kurbaga_hareket_0"):
				k = "kurbaga_atak_%d" % clampi((24 - _evre) / 6, 0, 3) if _evre > 0 else "kurbaga_yuru_%d" % ((_t >> 3) % 6)
			elif _havada:
				k = "kurbaga_hareket_2" if velocity.y < -100.0 else "kurbaga_hareket_3"
			elif _tuk > 0:
				k = "kurbaga_ates_%d" % _kurbaga_tuk_kare(KURBAGA_TUK_SURE - _tuk)
			elif _evre > 0:
				k = "kurbaga_ates_%d" % _kurbaga_kare(24 - _evre)
			elif _t < 6:
				k = "kurbaga_hareket_4"                  # iniş
			else:
				k = "kurbaga_hareket_%d" % [0, 1, 4, 5][(_t >> 3) % 4]
		BALIK:
			if not _havada:
				k = "-"
			elif Sprites.has("balik_ziplama_0"):
				k = "balik_ziplama_%d" % _balik_kare()
			else:
				k = "balik_%d" % ((_t >> 2) % 4)
		SPOR: k = ("spor_ucus_%d" if Sprites.has("spor_ucus_0") else "spor_%d") % ((_t >> 3) % 4)
		YUMURTA:
			if not Sprites.has("yumurta_bekle_0"):
				k = "yumurta_acik" if _evre > 0 else "yumurta_%d" % ((_t >> 4) % 4)
			elif _yu_t >= YUMURTA_CATLA:
				var di := mini((_yu_t - YUMURTA_CATLA) / YUMURTA_DOLMA_SURE, YUMURTA_DOLMA_KARE - 1)
				k = "yumurta_dolma_%d" % di
				# ışık hassasiyeti: parıltı karesi sönük (_s)
				if di == YUMURTA_DOLMA_PARILTI and (Erisim.flas_kademe() != Erisim.FLAS_NORMAL or Ayar.yanip_yumusak):
					k += "_s"
			elif _yu_t >= 0:
				k = "yumurta_catla_%d" % _yumurta_kare(_yu_t)
			else:
				k = "yumurta_bekle_%d" % ((_t >> 4) % 4)
		MAYIN:
			if not Sprites.has("mayin_nabiz_0"):
				k = "mayin"
			elif Erisim.flas_kademe() != Erisim.FLAS_NORMAL or Ayar.yanip_yumusak:
				k = "mayin_nabiz_1"                      # ışık hassasiyeti: nabız yok, sabit orta parlaklık
			else:
				k = "mayin_nabiz_%d" % [0, 1, 2, 3, 2, 1][(_t / 14) % 6]   # yavaş nabız (84 karelik döngü, komşu kareler)
	anahtar = k
	kod_attr = 0x40 if sola else 0
	if cins == BALIK:
		if Sprites.has("balik_ziplama_0"):
			sprite.rotation = 0.0                            # eğim kareye çizili
		else:
			sprite.rotation = velocity.angle() + (PI if velocity.x < 0 else 0.0) if _havada else 0.0
