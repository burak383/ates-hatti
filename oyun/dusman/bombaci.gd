## Bombacı asker: oyuncuya el bombası savurur. attrs bit 2-3: seride kaç bomba.
extends Dusman

var _seri := 0
var _kalan := 0
var _bekle := 0
var _atis := 0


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
	if _atis > 0:
		_atis -= 1
		kod = 0x28
	_bekle -= 1
	if _bekle > 0:
		return
	if dunya.dogur("grenade", global_position + Vector2(0, -21), (0x80 if kod_attr & 0x40 else 0) | 0x01):
		_atis = 0x0c
	_bekle = 0x18
	_kalan -= 1
	if _kalan < 0:
		_kalan = _seri
		_bekle = ates_arasi(0x51)


func oldu() -> void:
	dusus_baslat(0x27)
