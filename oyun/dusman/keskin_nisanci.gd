## Ayakta duran keskin nişancı: oyuncuya döner, üç açıdan biriyle nişan
## alır, seri atar. attrs bit 0-1: seride kaç atış.
## v5.19: atışta geri tepiyor; büyük (HD) düşman setlerinde ağız alevi
## yalnız atış anında görünür ve her seriden sonra, oyuncu yakında değilse,
## başladığı yerin etrafında birkaç adım yer değiştirir (_yuru).
extends Dusman

# Namlu ucu (yukarı, düz, aşağı bakan kare için), dosyada sol/sağ yön ayna alınır.
const NAMLU := [Vector2(10, -13), Vector2(13, -4), Vector2(10, 0)]
# HD (büyük çizimli) düşman setleri; bunlarda yürüme ve tek namlu noktası vardır.
const HD_SET := ["c", "k", "m", "o", "t", "u", "x", "z"]
const HD_NAMLU := Vector2(15, -10)
# v5.39: kullanıcının ateş kareleri (<set>_ates_0..7) olan setlerde namlu ucu (tüfek daha uzun) ve
# kare dizisi: 0-3 nişan (hafif soluma), 4 kıvılcım, 5 büyük ağız alevi, 6 geri tepme, 7 dönüş.
const ATES_NAMLU := Vector2(22, -6)
const ATES_SURE := 10                # atıştan sonra ateş karelerinin oynadığı kare sayısı
const NISAN_DONGU := [0, 1, 2, 3, 2, 1]
const ADIM_HIZ := 30.0    # px/s, yer değiştirirken
const MENZIL := 22.0      # başladığı x'ten en çok bu kadar uzaklaşır (px)

var _seri := 0
var _kalan := 0
var _bekle := 0
var _tepme := 0          # atıştan sonra geri tepme karesi sayacı
var _hd := false
var _ates_seti := false  # v5.39: ateş / nişan karesi dizisi var (c, k, m, o, t, u, x, z)
var _ates_t := 0         # v5.39: atıştan beri geçen kare (0: atış animasyonu yok)
var _bas_x := 0.0        # doğduğu x; yer değiştirmenin merkezi
var _hedef_x := INF      # INF: yürümüyor
var _yuru_t := 0         # yürümenin kalan karesi (en çok 70)


func kur() -> void:
	puan = 500
	kutular(2)
	_seri = attrs & 3
	_kalan = _seri
	_bekle = ilk_ates(1)
	kod = 0x24
	_hd = dunya.dusman_seti in HD_SET
	_ates_seti = _hd and Sprites.has(dunya.dusman_seti + "_ates_0")
	if _hd:
		govde_kur(15.0, 5.0, 24.0)
	yere_otur()
	_bas_x = global_position.x


func davran(delta: float) -> void:
	if _ates_t > 0:
		_ates_t += 1
		if _ates_t > ATES_SURE:
			_ates_t = 0
	var o = en_yakin_oyuncu()
	if _hd and _hedef_x < INF:
		_yuru(delta)
		return
	var sol: bool = o == null or o.global_position.x < global_position.x
	kod_attr = (attrs & 0x20) | 0x01 | (0x40 if sol else 0)
	if _tepme > 0:
		_tepme -= 1
		kod_attr |= 0x04
	var f := 1
	if o:
		var dy: float = global_position.y - hedef_noktasi(o).y
		if absf(dy) >= 16.0:
			f = 0 if dy > 0 else 2
	if _hd:
		kod = 36 if _tepme > 0 else 39
		yuru(0.0, 0.0, delta)
	else:
		kod = 35 + f
	_bekle -= 1
	if _bekle > 0:
		return
	var n: Vector2 = (ATES_NAMLU if _ates_seti else HD_NAMLU) if _hd else NAMLU[f]
	if sol:
		n.x = -n.x
	var m := nisanla_ates(global_position + n, 3)
	_tepme = 4 if m else 0
	if m and _ates_seti:
		_ates_t = 1
	_bekle = 0x0c
	_kalan -= 1
	if _kalan <= 0:
		_kalan = _seri
		_bekle = ates_arasi(0x60)
		# Seri bitti: HD sette %60 ihtimalle (oyuncu 40 px'ten uzaktaysa) birkaç adım at.
		if _hd and randf() < 0.6 and (o == null or absf(o.global_position.x - global_position.x) > 40.0):
			_hedef_x = _bas_x + randf_range(-MENZIL, MENZIL)
			_yuru_t = 70


# Hedef x'e yürür; vardıysa, süre bittiyse ya da yol tıkandıysa durup en az
# 18 kare bekler.
func _yuru(delta: float) -> void:
	var dx := _hedef_x - global_position.x
	_yuru_t -= 1
	_bekle -= 1
	var yon := signf(dx)
	if absf(dx) < 1.5 or _yuru_t <= 0 or not yuru(yon, ADIM_HIZ, delta):
		_hedef_x = INF
		velocity.x = 0.0
		_bekle = maxi(_bekle, 18)
		return
	kod = 28
	kod_attr = 1 | (64 if yon < 0.0 else 0)


## v5.39: atış anındaki kare (1..ATES_SURE): 4 kıvılcım, 5 büyük alev, 6 tepme, 7 dönüş.
func _ates_karesi() -> int:
	if _ates_t <= 0:
		return NISAN_DONGU[(((dunya.frame >> 3) + int(get_instance_id() % 6))) % NISAN_DONGU.size()]
	if _ates_t <= 2:
		return 4
	if _ates_t <= 4:
		return 5
	if _ates_t <= 7:
		return 6
	return 7


func _ciz() -> void:
	if _ates_seti and not olu:
		# yürürken eski yürüyüş karesi (kod 28); durunca nişan / ateş kareleri
		anahtar = "%s_ates_%d" % [dunya.dusman_seti, _ates_karesi()] if _hedef_x == INF else ""
	super._ciz()
	# Geri tepme: çizim bakılan yönün tersine 1 px kayar (ateş karelerinde tepme çizimde var).
	var geri := 1.0 if _tepme > 2 and not olu and not _ates_seti else 0.0
	sprite.position.x = geri if kod_attr & 64 else -geri


func oldu() -> void:
	dusus_baslat(36 if _hd else 35)
