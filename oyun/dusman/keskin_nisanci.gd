## Ayakta duran keskin nişancı: oyuncuya döner, üç açıdan biriyle nişan
## alır, seri atar. attrs bit 0-1: seride kaç atış.
## v5.19: atışta geri tepiyor; büyük (HD) düşman setlerinde ağız alevi
## yalnız atış anında görünür ve her seriden sonra, oyuncu yakında değilse,
## başladığı yerin etrafında birkaç adım yer değiştirir (_yuru).
extends Dusman

# Namlu ucu (yukarı, düz, aşağı bakan kare için), dosyada sol/sağ yön ayna alınır.
const NAMLU := [Vector2(10, -13), Vector2(13, -4), Vector2(10, 0)]
# HD (büyük çizimli) düşman setleri; bunlarda yürüme ve tek namlu noktası vardır.
const HD_SET := ["c", "k", "m", "o", "t", "u", "x", "z", "e", "f", "n"]
const HD_NAMLU := Vector2(15, -10)
# v5.39: kullanıcının ateş kareleri (<set>_ates_0..7) olan setlerde namlu ucu (tüfek daha uzun) ve
# kare dizisi: 0-3 nişan (hafif soluma), 4 kıvılcım, 5 büyük ağız alevi, 6 geri tepme, 7 dönüş.
const ATES_NAMLU := Vector2(22, -6)
# v5.54: L1 / L2 / L4 setlerinin (e, f, n) tüfeği c'den kısa; namlu ucu kareden ölçüldü (araclar/grafik/v554/asker.py)
# ve yukarı nişan pozları (<set>_nisan_0 dik çapraz, _1 çapraz, _2 hafif yukarı): oyuncu yukarıdaysa seçilir.
const ATES_NAMLU_SET := { "e": Vector2(16, -7), "f": Vector2(17, -7), "n": Vector2(13, -6) }
const NISAN_NAMLU_SET := {
	"e": [Vector2(15, -23), Vector2(18, -16), Vector2(16, 1)],
	"f": [Vector2(12, -24), Vector2(15, -16), Vector2(16, 0)],
	"n": [Vector2(12, -22), Vector2(15, -15), Vector2(14, -1)] }
const NISAN_ACI := [55.0, 28.0, 9.0]     # yukarı açı (derece) eşikleri: poz 0, 1, 2
# HD çizimdeki tüfek uçları: yukarı bakan üç poz ve düz atış.
const HD64_NAMLU := [Vector2(14, -26), Vector2(19.5, -22.5), Vector2(22, -17), Vector2(24, -11)]
const ATES_SURE := 10                # atıştan sonra ateş karelerinin oynadığı kare sayısı
const NISAN_DONGU := [0, 1, 2, 3, 2, 1]
const ADIM_HIZ := 30.0    # px/s, yer değiştirirken
const MENZIL := 22.0      # başladığı x'ten en çok bu kadar uzaklaşır (px)

var _seri := 0
var _kalan := 0
var _bekle := 0
var _tepme := 0          # atıştan sonra geri tepme karesi sayacı
var _hd := false
var _nisan_seti := false # v5.54: yukarı nişan pozları (<set>_nisan_0..2) var (e, f, n)
var _nisan_poz := -1     # v5.54: şimdiki yukarı nişan pozu (-1: ileri / ateş kareleri)
var _ates_seti := false  # v5.39: ateş / nişan karesi dizisi var (c, k, m, o, t, u, x, z)
var _ates_t := 0         # v5.39: atıştan beri geçen kare (0: atış animasyonu yok)
var _bas_x := 0.0        # doğduğu x; yer değiştirmenin merkezi
var _hedef_x := INF      # INF: yürümüyor
var _sarjor := 0
var _geri_adim := 0
var _yuru_t := 0         # yürümenin kalan karesi (en çok 70)


func govde_pozu() -> float:
	if _tepme > 0:
		return -0.07
	if _hedef_x != INF:
		return 0.045
	return 0.04 if _bekle < 12 else 0.0


func kur() -> void:
	puan = 500
	kutular(2)
	_seri = attrs & 3
	_kalan = _seri
	_bekle = ilk_ates(1)
	kod = 0x24
	_hd = dunya.dusman_seti in HD_SET
	_ates_seti = _hd and Sprites.has(dunya.dusman_seti + "_ates_0")
	_nisan_seti = _ates_seti and Sprites.has(dunya.dusman_seti + "_nisan_0")
	if _hd:
		govde_kur(15.0, 5.0, 24.0)
	yere_otur()
	_bas_x = global_position.x


func davran(delta: float) -> void:
	if _sarjor > 0:
		_sarjor -= 1
		queue_redraw()
	if _ates_t > 0:
		_ates_t += 1
		if _ates_t > ATES_SURE:
			_ates_t = 0
	var o = en_yakin_oyuncu()
	if _hd and _hedef_x < INF and _tepme == 0:
		_yuru(delta)
		return
	_geri_adim = maxi(0,_geri_adim-1)
	if _hd and _geri_adim==0 and _tepme==0 and is_on_floor() and dunya.frame%6==0:
		var geri := Takim.tehdit(self)
		var aday_x := global_position.x+geri*14
		if absf(aday_x-_bas_x)<=MENZIL and Takim.guvenli(self,geri,14):
			_geri_adim = 120
			_hedef_x = aday_x
			_yuru_t = 32
			_yuru(delta)
			return
	var sol: bool = o == null or o.global_position.x < global_position.x
	kod_attr = (attrs & 0x20) | 0x01 | (0x40 if sol else 0)
	if _tepme > 0:
		_tepme -= 1
		kod_attr |= 0x04
	var f := 1
	_nisan_poz = -1
	if o:
		var dy: float = global_position.y - hedef_noktasi(o).y
		if absf(dy) >= 16.0:
			f = 0 if dy > 0 else 2
		if _nisan_seti and dy >= 10.0:
			var aci := rad_to_deg(atan2(dy, maxf(1.0, absf(hedef_noktasi(o).x - global_position.x))))
			for i in NISAN_ACI.size():
				if aci >= NISAN_ACI[i]:
					_nisan_poz = i
					break
	if _hd:
		kod = 36 if _tepme > 0 else 39
		yuru(0.0, 0.0, delta)
	else:
		kod = 35 + f
	_bekle -= 1
	if _bekle > 0:
		return
	if o and not Takim.goruyor(self, hedef_noktasi(o)):
		# 12.28: duvara sıkmaz; menzilinde oyuncuyu gören bir yer varsa oraya geçer, yoksa bekler.
		_bekle = 12
		if _hd and is_on_floor():
			for x in [-MENZIL, -MENZIL / 2, MENZIL / 2, MENZIL]:
				var kay: float = _bas_x + x - global_position.x
				if absf(kay) > 4 and Takim.goruyor(self, hedef_noktasi(o), kay) and Takim.guvenli(self, signf(kay), absf(kay)):
					_hedef_x = _bas_x + x
					_yuru_t = 70
					break
		return
	if not dunya.ates_sirasi(self):
		_bekle = 6
		return
	var n: Vector2 = (ATES_NAMLU_SET.get(dunya.dusman_seti, ATES_NAMLU) if _ates_seti else HD_NAMLU) if _hd else NAMLU[f]
	if _nisan_poz >= 0:
		n = NISAN_NAMLU_SET[dunya.dusman_seti][_nisan_poz]
	if _hd:
		n = HD64_NAMLU[_nisan_poz]
	if sol:
		n.x = -n.x
	var m := nisanla_ates(global_position + n, 3, _kalan % 2 == 0)
	_tepme = 4 if m else 0
	if m and _ates_seti:
		_ates_t = 1
	_bekle = 0x0c
	_kalan -= 1
	if _kalan <= 0:
		_kalan = _seri
		_bekle = ates_arasi(0x60)
		_sarjor = mini(34,_bekle)
		# Seri bitti: HD sette %60 ihtimalle (oyuncu 40 px'ten uzaktaysa) birkaç adım at.
		# Şarjör değiştirirken yaklaşan oyuncudan uzaklaş, köşeye sıkışma.
		# En yakın engelin gerisine çekil. Kenar, duvar ve dost denetimi _yuru içinde.
		var saklan := INF
		if _hd and o != null:
			var yon := -1.0 if sol else 1.0
			for metre in [12,24,36]:
				var aday: float = global_position.x-yon*metre
				if absf(aday-_bas_x)<=MENZIL and dunya.fizik.kod_px(Vector2(aday-yon*12,global_position.y-3))==1:
					saklan = aday
					break
		if saklan!=INF:
			_hedef_x = saklan
			_yuru_t = 48
		elif _hd and o != null and absf(o.global_position.x-global_position.x)<60:
			_hedef_x = _bas_x + (MENZIL if sol else -MENZIL)
			_yuru_t = 42
		elif _hd and randf() < 0.6 and (o == null or absf(o.global_position.x - global_position.x) > 40.0):
			_hedef_x = _bas_x + randf_range(-MENZIL, MENZIL)
			_yuru_t = 70


# Hedef x'e yürür; vardıysa, süre bittiyse ya da yol tıkandıysa durup en az
# 18 kare bekler.
func _draw() -> void:
	if _sarjor>0 and not olu:
		CizHD.blok(self,Rect2(-6,-24,12,3),Color("101828"))
		CizHD.blok(self,Rect2(-5,-23,10*(1-_sarjor/34.0),1),Color("ffe586"))


func _yuru(delta: float) -> void:
	var dx := _hedef_x - global_position.x
	_yuru_t -= 1
	_bekle -= 1
	var yon := signf(dx)
	if absf(dx) < 1.5 or _yuru_t <= 0 or dunya.yol_dolu(self,yon,38) or not yuru(yon, ADIM_HIZ, delta):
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
		if _hedef_x != INF:
			anahtar = ""
		elif _nisan_poz >= 0:
			anahtar = "%s_nisan_%d" % [dunya.dusman_seti, _nisan_poz]
		else:
			anahtar = "%s_ates_%d" % [dunya.dusman_seti, _ates_karesi()]
	super._ciz()
	# Geri tepme: çizim bakılan yönün tersine 1 px kayar (ateş karelerinde tepme çizimde var).
	var geri := 1.0 if _tepme > 2 and not olu and (not _ates_seti or _nisan_poz >= 0) else 0.0
	sprite.position.x = geri if kod_attr & 64 else -geri


func oldu() -> void:
	queue_redraw()             # şarjör çubuğu kalmasın
	dusus_baslat(36 if _hd else 35)


func _hd_goster() -> void:
	var n := 11
	if _hedef_x != INF or kod == 28:
		n = 14 + ((dunya.frame / 6) % 2)
	elif _nisan_poz >= 0:
		n = 8 + _nisan_poz
	elif kod == 35:
		n = 10
	elif kod == 37:
		n = 12
	elif _tepme >= 3 and Erisim.flas_kademe() == Erisim.FLAS_NORMAL:
		n = 13
	_hd_poz(false,n,Vector2(0,15))
	_hd_birim.tepme(_tepme)
