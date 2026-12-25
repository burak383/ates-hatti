## 25. bölümün ara patronu, GÖK KARAKONCOLOS: asılı adalarda yaşayan dev. GÖKTAŞI (GÖK ile SAVUR): ekranın üstüne sıçrar,
## indiği ana kadar kaya yağar; hem gölgeden hem izlerden uzak dur.
extends "res://oyun/dusman/patron/ara_kristal_dev.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "GÖK KARAKONCOLOS", Color(1.5, 1.2, 0.72, 0.7), Color("fff0a0"), 0.85)
	saldiri_1 = ["gok", "savur", "hucum", "yelpaze"]
	saldiri_2 = ["gok", "savur", "ates", "gok", "hucum"]


func _gok() -> void:
	super._gok()
	if adim == 2 and t > 30 and t % 26 == 0:
		var yan := 1.0 if t % 52 == 0 else -1.0
		Uyanis.dusur(self, oyuncu_x() + yan * 74.0, Hamle.KAYA, 24.0, 34, Color(1.0, 0.8, 0.4))
