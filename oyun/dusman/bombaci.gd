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


func davran(_delta: float) -> void:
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
			_bomba_yon = (128 if kod_attr & 64 else 0) | 1     # yön, atış başladığı andaki bakışa göre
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
func _firlat(yon: int) -> bool:
	var hedef = en_yakin_oyuncu()
	if hedef == null:
		return false
	var uzak: Vector2 = hedef.global_position - global_position
	var isaret := -1.0 if yon & 128 else 1.0
	# Atış anına kadar oyuncu yön değiştirdiyse bombayı kendi ayağına düşürme.
	if uzak.x*isaret < 48 and absf(uzak.y)<40:
		return false
	var b = dunya.dogur("grenade",global_position+Vector2(0,-21),yon)
	if b == null:
		return false
	var ileri := clampf(hedef.velocity.x*0.20,-18,18)
	var sure := clampf((60.0+sqrt(maxf(0,3600+576*(uzak.y+21))))/288,0.42,1.18)
	b.velocity = Vector2(isaret*clampf((uzak.x+ileri)*isaret/sure,67,112),-60)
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
	dusus_baslat(0x27)
