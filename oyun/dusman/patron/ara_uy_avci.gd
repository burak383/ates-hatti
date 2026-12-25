## 22. bölümün ara patronu, AYAZ AVCISI: Öteki Dünya'nın buz tutmuş avcı gemisi. BUZLA (DİKİŞ ile buz dikenleri): namlu zemini
## diker, geçtiği yerde bir süre buz kristali kalır; dikişin üstünden zıpla, kristallerin arasına in.
extends "res://oyun/dusman/patron/ara_avci_gemisi.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "AYAZ AVCISI", Color(0.72, 1.12, 1.62, 0.74), Color("7ff3ff"), 1.25)
	saldiri_1 = ["dikis", "fuze", "dalis", "ates"]
	saldiri_2 = ["dikis", "bomba", "dalis", "dikis", "fuze"]


func _dikis_adim(h: Hamle) -> void:
	super._dikis_adim(h)
	if h.yas == h.uyari and int(h.global_position.x / 14.0) % 5 == 0:
		Uyanis.leke(self, h.global_position.x, Hamle.KRISTAL, 21.0, 92)
