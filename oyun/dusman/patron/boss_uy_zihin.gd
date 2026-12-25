## 27. bölümün patronu, İLK ZİHİN (birinci aşama): Öteki Dünya'nın hiç yenilmemiş Demir Zihin'i. ÇEKİÇ (YUMRUK ile KAYA yağmuru):
## yumruk duvara vurunca tavan iner; yeşil izin üstü güvenlidir. Çekirdeği sönünce gövdesini bırakır, BİRLEŞEN ZİHİN doğar.
extends "res://oyun/dusman/patron/boss_demir_zihin.gd"

const SONRAKI := "res://assets/v57/patron/kovan_zihni"      # ikinci aşamanın dokusu da bölüm başında yüklensin (on_yukleme_uret.py okur)


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "İLK ZİHİN", Color.TRANSPARENT, Color.WHITE, 1.1, "ilk_zihin")
	saldiri_1 = ["cekic", "izgara", "yelpaze", "lazer"]
	saldiri_2 = ["cekic", "izgara", "fuze", "bomba"]


func _cekic() -> void:
	match adim:
		0:
			_hazirlan(42, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("fire_6")
			hamle(_el(), {"resim": Hamle.YUMRUK, "ton": Color(1.0, 0.86, 0.55), "boy": 38.0, "r": 10.0, "ters": true, "gecer": true, "omur": 400, "adim": _cekic_adim})
			adim = 2
			t = 260
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _cekic_adim(h: Hamle) -> void:
	var once := h.dokunus
	_yumruk_adim(h)
	if once != 0 or h.dokunus != 1:
		return
	# Duvara vurdu: tavandan taş iner, oyuncunun bir yanındaki açıklık yeşil yanar.
	var bos := clampf(oyuncu_x() + (54.0 if oyuncu_x() < dunya.cam.x + 130.0 else -54.0), dunya.cam.x + 40.0, pos.x - 120.0)
	izle(bos, 54, 40.0, Color(0.45, 1.0, 0.6), true)
	var x: float = dunya.cam.x + 22.0
	while x < pos.x - 84.0:
		if absf(x - bos) > 34.0:
			Uyanis.dusur(self, x, Hamle.KAYA, 22.0, 44, Color(1.0, 0.8, 0.35))
		x += 44.0


## Son patron değil: gövde sönünce aynı yerde ikinci aşama doğar.
func _bitis() -> void:
	delay -= 1
	if delay <= 0 and evre == 3:
		evre = 4
		dunya.boss_muzik = "patron27_son"
		dunya.dogur("boss_uy_birlesen", Vector2(pos.x, floor_y - 4.0))
		queue_free()
