## Bombacı asker: oyuncuya el bombası savurur. attrs bit 2-3: seride kaç bomba.
extends Dusman

var _seri := 0
var _kalan := 0
var _bekle := 0
var _atis := 0
# v5.43: kullanıcının atış sayfası (<set>_bomba_0..5): bomba 3. karede elden çıkar. Atış kararı / bekleme
# süreleri aynı; yalnız bomba, animasyonun 3. karesine (BOMBA_KARE_SURE x 3 fizik karesi sonra) ertelenir.
const BOMBA_KARE_SURE := 3          # fizik karesi / kare (6 kare = 18 fizik karesi)
const BOMBA_BIRAK := 3              # bombanın elden çıktığı kare
const BOMBA_BIRAK_SET := { "f": 4, "n": 4 }    # v5.54: L2 / L4 sayfalarında bomba 5. karede (indeks 4) elden çıkar
var _bomba_t := -1                  # >= 0: atış animasyonu oynuyor
var _bomba_yon := 0


func govde_pozu() -> float:
	if _bomba_t < 0:
		return -0.045 if _bekle < 10 else 0.0
	return [-0.035,-0.075,-0.04,0.07,0.095,0.04][mini(5,_bomba_t / BOMBA_KARE_SURE)]


func kur() -> void:
	puan = 500
	kutular(2)
	_seri = (attrs >> 2) & 3
	_kalan = _seri
	_bekle = ilk_ates(1)
	kod = 0x27
	yere_otur()


## 12.28: oyuncu dibine girince elinde bomba beklemez, geriye sıçrar.
var _sek := 0
var _sek_yon := 0.0
var _sek_ara := 0
const SEK := 18
const SEK_YOL := 30.0

func _geri_sicra() -> bool:
	_sek_ara = maxi(0, _sek_ara - 1)
	if _sek == 0:
		var o = en_yakin_oyuncu()
		if o == null or _sek_ara > 0 or _bomba_t >= 0 or absf(o.global_position.x - global_position.x) > 52 or absf(o.global_position.y - global_position.y - 15) > 24:
			return false
		_sek_yon = 1.0 if o.global_position.x < global_position.x else -1.0
		if not Takim.guvenli(self, _sek_yon, SEK_YOL):
			_sek_ara = 20
			return false
		_sek = SEK
		_sek_ara = ates_arasi(90)
	_sek -= 1
	# yay: çıkış ve iniş aynı yükseklikte (Takim.guvenli düz zemini doğruladı)
	global_position += Vector2(_sek_yon * SEK_YOL / SEK, -10.0 * (sin(PI * _sek / SEK) - sin(PI * (_sek + 1.0) / SEK)))
	return true


func davran(_delta: float) -> void:
	if _geri_sicra():
		return
	kod_attr = 0x01 | (0x40 if oyuncu_solda() else 0)
	kod = 0x27
	var yeni := Sprites.has(dunya.dusman_seti + "_bomba_0")
	if yeni:
		_bomba_ciz()
	if _atis > 0:
		_atis -= 1
		kod = 0x28
	_bekle -= 1
	if _bekle > 0:
		return
	# Elindeki bombayı fırlatmadan önce yakın hedefe ve diğer bombalara bak.
	var hedef = en_yakin_oyuncu()
	if hedef == null or (absf(hedef.global_position.x-global_position.x)<48 and absf(hedef.global_position.y-global_position.y)<35):
		_bekle = 12
		return
	if not dunya.ates_sirasi(self,true):
		_bekle = 8
		return
	if yeni:
		if _bomba_t < 0:
			_bomba_t = 0
			_bomba_yon = (128 if kod_attr & 64 else 0) | 1
			_planla(hedef,_bomba_yon)     # yön, atış başladığı andaki bakışa göre
		else:
			return                                             # önceki atış sürüyor: bu kare atma
	elif _firlat((128 if kod_attr & 64 else 0) | 1):
		_atis = 0x0c
	_bekle = 0x18
	_kalan -= 1
	if _kalan < 0:
		_kalan = _seri
		_bekle = ates_arasi(0x51)


## v5.43: atış karesi (bekleme = bomba_0; atış 6 kare; bomba BOMBA_BIRAK. karede doğar).
# Hedefi kol kalkarken sabitle. Rakip izden kaçarsa el bombası havada dönmez.
var _plan := Vector2.ZERO
var _iz := PackedVector2Array()

func _planla(o, yon:int) -> void:
	_iz.clear()
	var fark: Vector2 = o.global_position-global_position
	var isaret := -1.0 if yon & 128 else 1.0
	var bilgi: float = float(BOMBA_BIRAK_SET.get(dunya.dusman_seti,BOMBA_BIRAK)*BOMBA_KARE_SURE)/60.
	var sure := clampf((60.0+sqrt(maxf(0,3600+576*(fark.y+21))))/288,0.42,1.18)
	var ileri := clampf(o.velocity.x*(bilgi+sure)*0.55,-23,23)
	_plan = Vector2(isaret*clampf((fark.x+ileri)*isaret/sure,67,112),-60)
	# Bomba.gd ile aynı 60 Hz ayrık balistik. İlk duvar/zeminde sonlanır.
	var p := Vector2(0,-21)
	var v := _plan
	for i in 94:
		p += v/60.
		v.y += 4.8
		if dunya.fizik.kod_px(global_position+p)!=0 and global_position.y+p.y-dunya.cam.y>16:
			if absf(p.x)<28:
				_plan = Vector2.ZERO
				_iz.clear()
			else:
				_iz.append(p)
			break
		if i%4==0:
			_iz.append(p)
	queue_redraw()

func _draw() -> void:
	if olu or _iz.is_empty() or _bomba_t<0:
		return
	for p in _iz:
		CizHD.blok(self,Rect2(p,Vector2(1,1)),Color("ffda95"))
	var q := _iz[-1]
	for taraf in [-1,1]:
		draw_line(q+Vector2(2*taraf,-2),q+Vector2(7*taraf,-2),Color("ff7835"),2.)

func _firlat(yon: int) -> bool:
	var hedef = en_yakin_oyuncu()
	if hedef == null:
		return false
	var uzak: Vector2 = hedef.global_position - global_position
	var isaret := -1.0 if yon & 128 else 1.0
	if _bomba_t<0:
		_planla(hedef,yon)
	_iz.clear()
	queue_redraw()
	if _plan==Vector2.ZERO or (uzak.x*isaret < 48 and absf(uzak.y)<40):
		return false
	var b = dunya.dogur("grenade",global_position+Vector2(0,-21),yon)
	if b == null:
		return false
	b.velocity = _plan
	return true


func _bomba_ciz() -> void:
	var k := 0
	if _bomba_t >= 0:
		k = _bomba_t / BOMBA_KARE_SURE
		if _bomba_t % BOMBA_KARE_SURE == 0 and k == BOMBA_BIRAK_SET.get(dunya.dusman_seti, BOMBA_BIRAK):
			_firlat(_bomba_yon)
		_bomba_t += 1
		if k >= 6:
			_bomba_t = -1
			k = 0
	anahtar = "%s_bomba_%d" % [dunya.dusman_seti, k]


func oldu() -> void:
	queue_redraw()
	dusus_baslat(0x27)


func _hd_goster() -> void:
	var n := 0
	if _bomba_t > 0:
		var t := _bomba_t - 1
		var birak: int = BOMBA_BIRAK_SET.get(dunya.dusman_seti,BOMBA_BIRAK) * BOMBA_KARE_SURE
		if t < birak:
			n = mini(5, floori(6.0*t / birak))
		else:
			n = 6 if t < birak+2 else 7
	elif _bomba_t < 0 and _atis > 0 and anahtar.is_empty():
		n = 7
	_hd_poz(false,n,Vector2(0,15))
