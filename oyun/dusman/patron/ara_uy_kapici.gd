## 23. bölümün ara patronu, KAPI MUHAFIZI: Ters Şehir'in geçitlerini tutan nöbetçi. PERDELİ IŞINLANMA (IŞINLAN ile
## YÖRÜNGE ışını): kaybolduğu ve belirdiği yere birer ışık direği iner; ikisinin arasında dur.
extends "res://oyun/dusman/patron/ara_kovan_muhafizi.gd"

const KEHRIBAR := Color(1.0, 0.72, 0.25)


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "KAPI MUHAFIZI", Color(1.5, 0.92, 0.62, 0.74), Color("ffd257"), 0.95)
	saldiri_1 = ["isinlan", "ates", "direkler", "hucum"]
	saldiri_2 = ["isinlan", "direkler", "yelpaze", "isinlan", "lazer"]


func _isinlan() -> void:
	var once := adim
	var yer := pos.x
	super._isinlan()
	if once == 1 and adim == 2:
		Uyanis.direk(self, yer, 40, KEHRIBAR)
		if phase2():
			var yan := -1.0 if target_x > yer else 1.0
			Uyanis.direk(self, ekranda_x(target_x + yan * 104.0), 62, KEHRIBAR)
