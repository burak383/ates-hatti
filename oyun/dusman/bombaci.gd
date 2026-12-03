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
	if yeni:
		if _bomba_t < 0:
			_bomba_t = 0
			_bomba_yon = (128 if kod_attr & 64 else 0) | 1     # yön, atış başladığı andaki bakışa göre
		else:
			return                                             # önceki atış sürüyor: bu kare atma
	elif dunya.dogur("grenade", global_position + Vector2(0, -21), (128 if kod_attr & 64 else 0) | 1):
		_atis = 0x0c
	_bekle = 0x18
	_kalan -= 1
	if _kalan < 0:
		_kalan = _seri
		_bekle = ates_arasi(0x51)


## v5.43: atış karesi (bekleme = bomba_0; atış 6 kare; bomba BOMBA_BIRAK. karede doğar).
func _bomba_ciz() -> void:
	var k := 0
	if _bomba_t >= 0:
		k = _bomba_t / BOMBA_KARE_SURE
		if _bomba_t % BOMBA_KARE_SURE == 0 and k == BOMBA_BIRAK_SET.get(dunya.dusman_seti, BOMBA_BIRAK):
			dunya.dogur("grenade", global_position + Vector2(0, -21), _bomba_yon)
		_bomba_t += 1
		if k >= 6:
			_bomba_t = -1
			k = 0
	anahtar = "%s_bomba_%d" % [dunya.dusman_seti, k]


func oldu() -> void:
	dusus_baslat(0x27)
