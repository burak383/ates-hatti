## 27. bölümün ara patronu, TAHT MUHAFIZI: İlk Zihin'in kapısındaki son nöbetçi. YANAN YOL (YARMA ile IZGARA): yardığı çizginin
## üstüne sırayla ışık direkleri iner; hücumdan sonra çizgiden uzaklaş.
extends "res://oyun/dusman/patron/ara_son_muhafiz.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "TAHT MUHAFIZI", Color(1.42, 1.16, 0.7, 0.76), Color("fff3c0"), 1.6)
	saldiri_1 = ["yarma", "ates", "fuze", "sicra"]
	saldiri_2 = ["yarma", "sicra", "fuze", "yarma", "ates"]


var _bas := 0.0


func _yarma() -> void:
	var once := adim
	if once == 1:
		_bas = pos.x
	super._yarma()
	if once == 2 and adim == 3:
		for i in 3:
			Uyanis.direk(self, lerpf(_bas, pos.x, 0.15 + 0.35 * i), 34 + i * 12, Color(1.0, 0.85, 0.4))
