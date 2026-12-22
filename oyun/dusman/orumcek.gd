## Örümcek robot: şaftın arka duvarında tırmanır, oyuncuyu biraz izler,
## arada durup çift atış yapar. Arkada olduğu için dokunmak zararsız.
extends Dusman

# v5.41: yeşil-turuncu zırhlı mekanik örümcek (kullanıcının sayfası: orumcek_yuru_0..7,
# orumcek_saldiri_0..5, orumcek_olum_0..7).
## Saldırı karesi: durma süresi 30 karedir; ateş `_duruyor == 14`te (16. kare). 0-2. kareler telegraf
## (bacaklar kalkar, göz parlar), 3-4 pençe savurma yayı, 5 toparlanma.
const SALDIRI_KARE := [5, 10, 16, 21, 26]      # kare eşikleri (geçen kare < eşik -> o kare)
## Ölüm kareleri süresi (fizik karesi): çatlama, parlama, parçalanma, yeşil-mor patlama, duman, enkaz.
const OLUM_SURE := [5, 5, 5, 6, 6, 6, 7, 16]
const OLUM_PATLAMA := 5                          # bu kareye girince parça / kıvılcım saçılır
const YURU_ADIM := 2.5                           # px yol / yürüme karesi

var _ev := Vector2()
var _t := 0
var _hedef_y := 0.0
var _duruyor := 0
var _bekle := 0
var _sola := false              # v5.41: bakış (kaynak kareler sağa bakar; oyuncu solda ise ayna)
var _yol := 0.0                 # v5.41: yürüme karesini hıza bağlayan alınan yol
var _onc := Vector2()
var _olum_t := -1               # v5.41: >= 0: ölüm kare animasyonu çalışıyor


func kur() -> void:
	puan = 600
	can.kur(4)
	kutular(0, Rect2(-16, -16, 32, 32), Rect2(-16, -16, 32, 32))
	govde_kutu.monitorable = false
	_ev = global_position
	_hedef_y = _ev.y
	_t = randi() % 40
	_bekle = ilk_ates(90)
	_onc = global_position
	kareli_olum = true


func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < -40 or s.y > Dunya.VIEW.y + 120 or s.y < -160


func davran(_delta: float) -> void:
	_t += 1
	var o = en_yakin_oyuncu()
	if _duruyor > 0:
		_duruyor -= 1
		if _duruyor == 14 and o:
			for off in [-6.0, 6.0]:
				nisanla_ates(global_position + Vector2(-14 if _sola else 14, -10 + off * 0.5), 1)
	else:
		if o and _t % 50 == 0:
			_hedef_y = clampf(hedef_noktasi(o).y - 40, _ev.y - 90, _ev.y + 60)
		global_position.y += clampf(_hedef_y - global_position.y, -0.7, 0.7)
		global_position.x = _ev.x + sin(_t * 0.05) * 6.0
		_bekle -= 1
		if _bekle <= 0 and o and absf(global_position.y - dunya.cam.y - Dunya.VIEW.y / 2) < 110:
			_duruyor = 30
			_bekle = ates_arasi(200)
	# v5.41: yeni kareler. Bakış oyuncuya döner (saldırı sürerken sabit); yürüme kareleri hıza bağlı.
	if o and _duruyor <= 0:
		var dx: float = hedef_noktasi(o).x - global_position.x
		if absf(dx) > 8.0:
			_sola = dx < 0.0
	kod_attr = (kod_attr & ~0x40) | (0x40 if _sola else 0)
	if _duruyor > 0:
		var e := 30 - _duruyor
		var k := 0
		while k < SALDIRI_KARE.size() and e >= SALDIRI_KARE[k]:
			k += 1
		anahtar = "orumcek_saldiri_%d" % k
	else:
		_yol += global_position.distance_to(_onc) + 0.12      # dururken bile yavaşça kıpırdar
		anahtar = "orumcek_yuru_%d" % (int(_yol / YURU_ADIM) % 8)
	_onc = global_position


func oldu() -> void:
	# v5.41: ölüm kare animasyonu (çatlar, yeşil-mor patlama, duman, enkaz); kodla savrulma / patlama yok.
	# Kutular _can_bitti'de kapandı; Bulaşık gölgelendiricisi sprite'ta kalır.
	_olum_t = 0
	dunya.ses("explosion")


func _ciz() -> void:
	if _olum_t >= 0:
		var t := _olum_t
		var i := 0
		while i < OLUM_SURE.size() and t >= OLUM_SURE[i]:
			t -= OLUM_SURE[i]
			i += 1
		if i >= OLUM_SURE.size():
			queue_free()
			return
		# 5.-6. kareler parlak yeşil / beyaz: ışık hassasiyeti AZALTILMIŞ / KAPALI'da kısık sürüm
		var soluk: bool = Erisim.flas_kademe() != Erisim.FLAS_NORMAL and (i == 5 or i == 6)
		anahtar = "orumcek_olum_%d%s" % [i, "_s" if soluk else ""]
		if t == 0 and i == OLUM_PATLAMA:
			var p := global_position + Vector2(0, 2)
			if Ayar.evren == 64:
				dunya.patlama(p, false, true)
			if Parcacik.aktif != null:
				Parcacik.parca(p, Vector2.UP, 5, Parcacik.PALET_CELIK, 1.0)
				Parcacik.kivilcim(p, Vector2.UP, 6, Color(0.55, 1.0, 0.35))
			else:
				dunya.kivilcim(p)
		_olum_t += 1
	super._ciz()


func _hd_goster() -> void:
	if _olum_t >= 0:
		_hd_poz(true,12,Vector2.ZERO)
		var toplam := 0
		for sure in OLUM_SURE:
			toplam += sure
		var t := clampf(float(_olum_t - 1) / (toplam - 1),0.0,1.0)
		_hd_birim.scale.y *= 1.0-0.58*t
		_hd_birim.modulate = Color(1.0,1.0-t*0.55,1.0-t*0.7,1.0-t*t)
		return
	var n := 8 + (int(_yol / YURU_ADIM) % 4)
	if _duruyor > 0:
		n = 12 if _duruyor > 24 else (13 if _duruyor > 14 else 15)
		if _duruyor in [14,13] and Erisim.flas_kademe() == Erisim.FLAS_NORMAL:
			n = 14
	_hd_poz(true,n,Vector2.ZERO)
