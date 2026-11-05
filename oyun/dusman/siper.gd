## Kum torbası ardındaki nişancı: siper ona dokunmayı zararsız kılar,
## başını kaldırıp ikişer atar.
extends Dusman

var _atis := 0
var _bekle := 0


func kur() -> void:
	puan = 800
	can.kur(5)
	kutular(4)
	govde_kutu.monitorable = false
	kod = 0x26
	_bekle = ilk_ates(0x67)
	yere_otur()


func davran(_delta: float) -> void:
	kod_attr = 0x01 | (0x40 if oyuncu_solda() else 0)
	_bekle -= 1
	if _bekle > 0:
		return
	var sol := kod_attr & 0x40 != 0
	nisanla_ates(global_position + Vector2(-13 if sol else 13, 1), 2)
	_atis += 1
	_bekle = 0x10 if _atis & 1 else ates_arasi(0x80)


func oldu() -> void:
	dusus_baslat(0x26)
