## 26. bölümün ara patronu, KÖR SALYANGOZ: kuyuda ışıksız büyümüş. PARLAK SÜMÜK (HORTUM ile BALÇIK): fışkırttığı damlaların bir
## bölümü yerde parlayan leke bırakır; lekeler hem yakar hem karanlıkta yol gösterir.
extends "res://oyun/dusman/patron/ara_dev_salyangoz.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "KÖR SALYANGOZ", Color(0.72, 1.25, 1.35, 0.76), Color("6dffd2"), 1.1)
	saldiri_1 = ["hortum", "bomba", "yelpaze", "hucum"]
	saldiri_2 = ["hortum", "yelpaze", "bomba", "hucum"]
	ayar["hucum"] = {"uyari": 56}      # 12.77: karanlıkta hücumu görüp atılmaya zaman
	ayar["hortum"] = {"uyari": 58, "ara": 8}


func _damla_patla(h: Hamle) -> void:
	super._damla_patla(h)
	if h.dokunus > 0 and int(h.global_position.x / 12.0) % 4 == 0 and evre == 1:
		var leke := Uyanis.leke(self, h.global_position.x, Hamle.SALYA, 20.0, 70)
		HDIsik.isik_ekle(leke, Color(0.4, 1.0, 0.8), 0.7, 0.8, Vector2(0, -6))
