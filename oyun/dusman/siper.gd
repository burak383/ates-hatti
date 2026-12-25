## Kum torbası ardındaki nişancı: siper ona dokunmayı zararsız kılar,
## başını kaldırıp ikişer atar.
## v5.19: nişancı gerçekten torbaların ardına saklanır (çizimi torba
## hizasında kesilir, gizliyken hedef kutusu kapalı olduğundan mermi
## torbaya çarpar), kalkıp nişan alır, ikişer atıp yeniden iner.
extends Dusman

# Döngü: GIZLI (torba ardında) -> KALK -> NISAN -> ATES (iki atış) -> IN -> GIZLI
enum { GIZLI, KALK, NISAN, ATES, IN }

# HD (büyük çizimli) düşman setleri: çizim kayması, kesim yüksekliği, namlu ucu.
const HD_SET := ["c", "k", "m", "o", "t", "u", "x", "z", "e", "f", "n"]
const HD_YER := Vector2(9, -1)
const HD_KESIM := -2.0    # çizimin bu y'nin altı torbanın içinde kalır (kesilir)
const HD_NAMLU := Vector2(24, -11)
# v5.39: ateş kareleri (<set>_ates_0..7) olan setlerde namlu ucu ve ağız alevi kare sırası
# (_alev 5..1 -> kıvılcım, büyük alev, büyük alev, tepme, dönüş).
const ATES_NAMLU := Vector2(31, -7)
# v5.54: e / f / n (L1, L2, L4) tüfeği daha kısa: namlu ucu = HD_YER.x + kare namlu ucu (v554/asker.py); torba
# <set>_26t_1 de bu setlerde HD ölçüsünde (49x20, çapa 16,4).
const ATES_NAMLU_SET := { "e": Vector2(25, -8), "f": Vector2(26, -8), "n": Vector2(22, -7) }
const HD64_NAMLU := Vector2(33, -12)     # HD çizimdeki tüfek ucu
const ATES_SIRA := [0, 7, 6, 5, 5, 4]

# Tek (küçük) setlerde kesim çizgisi tema harfine göre değişir.
const TEK_KESIM := { "": 1.0, "e": 1.0, "f": 1.0, "n": -2.0 }
const TEK_NAMLU := Vector2(13, 1)
const KALKIS := 8    # kare, kalkış / iniş animasyon süreleri
const INIS := 6

var _evre := GIZLI
var _t := 0               # evrenin kalan karesi
var _atis := 0
var _nisan_sol := false
var _sabir := 2
var _alev := 0            # ağız alevi karesi
var _hd := false
var _ates_seti := false   # v5.39
var _kesim := 1.0
var _torba: Sprite2D      # nişancının önünde duran torba çizimi
var _torba_anahtar := ""
var _kutu_ust := INF      # hedef kutusunun üst kenarı (değişince yeniden boyutlanır)


func kur() -> void:
	puan = 800
	can.kur(5)
	kutular(4)
	govde_kutu.monitorable = false
	var ds: String = dunya.dusman_seti
	_hd = ds in HD_SET
	_ates_seti = _hd and Sprites.has(ds + "_ates_0")
	_kesim = HD_KESIM if _hd else float(TEK_KESIM.get(ds, 1.0))
	_torba_anahtar = (ds if ds != "" else "e") + "_26t_1"
	kod = 39 if _hd else 38
	yere_otur()
	if Sprites.has(_torba_anahtar):
		_torba = Sprites.make_sprite()
		add_child(_torba)
	_t = ilk_ates(48) + randi() % 24
	_evre = GIZLI


# Nişan verilen tarafa sadık kal. Yakına giren oyuncunun arkasından
# dönüp ateş etmek yerine torbaya in, sonraki kalkışta yeniden yönel.
static func salvo_uygun(dx: float, sol: bool, ikinci: bool, kolay: bool) -> bool:
	var mesafe := -dx if sol else dx
	var sinir := 48.0 if kolay else 36.0
	if ikinci:
		sinir += 40.0 if kolay else 22.0
	return mesafe >= sinir


func _hat_acik(ikinci: bool) -> bool:
	var o = en_yakin_oyuncu()
	if o == null:
		return false
	var dx: float = o.global_position.x - global_position.x
	return salvo_uygun(dx, _nisan_sol, ikinci, Ayar.zorluk == Ayar.KOLAY)


func davran(_delta: float) -> void:
	if _evre == GIZLI or _evre == KALK:
		_nisan_sol = oyuncu_solda()
	kod_attr = 0x01 | (0x40 if _nisan_sol else 0)
	if _alev > 0:
		_alev -= 1
	_t -= 1
	if _t > 0:
		return
	match _evre:
		GIZLI:
			if _sabir > 0 and Takim.tehdit(self) != 0.0:      # 12.28: üstüne ateş gelirken başını kaldırmaz
				_sabir -= 1
				_t = 10
				return
			_sabir = roundi(4 * Takim.zeka())
			_evre = KALK
			_t = KALKIS
		KALK:
			_evre = NISAN
			_t = 10 + randi() % 12
		NISAN:
			if not _hat_acik(false) or not dunya.ates_sirasi(self):
				_evre = IN
				_t = INIS
				return
			_evre = ATES
			_atis = 0
			_t = 0
			_ates()
		ATES:
			if _atis < 2 and _hat_acik(true) and dunya.ates_sirasi(self):
				_ates()
			else:
				_evre = IN
				_t = INIS
		IN:
			_evre = GIZLI
			_t = ates_arasi(72) + randi() % 30


func _ates() -> void:
	var sol := kod_attr & 64 != 0
	var n: Vector2 = (ATES_NAMLU_SET.get(dunya.dusman_seti, ATES_NAMLU) if _ates_seti else HD_NAMLU) if _hd else TEK_NAMLU
	if _hd:
		n = HD64_NAMLU
	var m := nisanla_ates(global_position + Vector2(-n.x if sol else n.x, n.y), 2, _atis == 1)
	_alev = 5 if m else 0
	_atis += 1
	_t = 16 if _atis < 2 else 14


# Gizliyken gelen mermiyi torba tutar: hasar yok, sadece vuruş sesi ve kıvılcım.
# (Hedef kutusu kapalıysa mermi zaten torbaya gider.)
func vur(miktar: int, kaynak = null) -> bool:
	if not olu and _torba != null and _evre == GIZLI:
		if hedef_kutu == null or not hedef_kutu.monitorable:
			return false
		Isabet.sekme(dunya)
		if not (kaynak is Mermi):    # v5.32: mermi kendi yönlü kıvılcımını çıkarır
			Parcacik.kivilcim(global_position + Vector2(0, -4), Vector2.UP, 4, Color(1.0, 0.9, 0.6))
		return true
	return super(miktar, kaynak)


func _ciz() -> void:
	if _hd and not olu:
		kod = 36 if _alev > 0 else 39
		if _ates_seti:
			anahtar = "%s_ates_%d" % [dunya.dusman_seti, ATES_SIRA[clampi(_alev, 0, 5)]]
	super._ciz()
	if _torba == null:
		return
	var sol := kod_attr & 0x40 != 0
	if not olu:
		Sprites.show(_torba, _torba_anahtar, sol)
	if not sprite.visible:
		return
	var yer: Vector2 = HD_YER if _hd else Vector2.ZERO
	if olu and _hd:
		sprite.position = Vector2(-yer.x if sol else yer.x, yer.y)
		return
	# Çizim torbanın içine ne kadar gömülü: GIZLI'de tam, KALK / IN'de süreye
	# göre kayar. Torba hizasının altı kesilir (region_rect), böylece nişancı
	# torbanın arkasından çıkıyormuş gibi görünür.
	var derin: float = _kesim - (yer.y + sprite.offset.y)
	var dy := 0.0
	match _evre:
		GIZLI:
			dy = derin
		KALK:
			dy = derin * float(_t) / KALKIS
		IN:
			dy = derin * (1.0 - float(_t) / INIS)
	if olu:
		dy = 0.0
	sprite.position = Vector2(-yer.x if sol else yer.x, yer.y + dy)
	var ust: float = sprite.position.y + sprite.offset.y
	var r: Rect2 = sprite.region_rect if sprite.region_enabled \
			else Rect2(Vector2.ZERO, sprite.texture.get_size())
	var gorunur := clampf(_kesim - ust, 0.0, r.size.y)
	if gorunur < 1.0:
		sprite.visible = false
	else:
		sprite.region_enabled = true
		sprite.region_rect = Rect2(r.position, Vector2(r.size.x, gorunur))
	if olu:
		return

	# Hedef kutusunun üstü görünen kısmı izler: saklanırken vurulacak yer kalmaz.
	var kutu_ust: float = minf(-5.0, ust) if gorunur >= 4.0 else -5.0
	if kutu_ust != _kutu_ust:
		_kutu_ust = kutu_ust
		Kutular.boyutla(hedef_kutu, Rect2(-16, kutu_ust, 32, 14.0 - kutu_ust))


func oldu() -> void:
	if _torba != null:
		# Nişancı düşerken torba yerinde kalsın: düşmanın hareketinden ayrılır.
		var g := _torba.global_position
		_torba.top_level = true
		_torba.global_position = g
		_torba.reset_physics_interpolation()
	dusus_baslat(36 if _hd else 38)


func _hd_goster() -> void:
	if not _torba:
		_hd_poz(false,11,Vector2(0,15))
		_hd_birim.tepme(_alev)
		return
	var n := 13 if _alev >= 4 and Erisim.flas_kademe() == Erisim.FLAS_NORMAL else 11
	_hd_poz(false,n,sprite.position + Vector2(0,15),_kesim)
	_hd_birim.tepme(_alev)
