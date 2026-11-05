## Mid-boss of level 12, "KRİSTAL DEV" (golem by Redshrike and William.Thompsonj,
## CC-BY, recoloured violet): a soldier the hive has grown into crystal. Charges,
## leaps (shockwaves) and sheds crystal shards. HEAD CRYSTAL and CHEST.
extends GenelPatron


func _kur() -> void:
	boss_adi = "KARAKONCOLOS"      # v4.0: the shaggy winter night-walker
	score = 9000
	serit = Serit.new("res://assets/v40/patron/karakoncolos", 72, 2.0, Vector2(35, 71))
	add_child(serit)
	govde = Rect2(-30, -116, 60, 116)
	hiz = 1.2
	var bas := parca("BAŞ", 26, Rect2(30, 13, 14, 12), Vector2(37, 18))
	var gogus := parca("GÖĞÜS", 34, Rect2(26, 28, 20, 16), Vector2(36, 36))
	gerek = {"yelpaze": bas, "ates": gogus}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 4, "ara": 10, "hiz": 1}}
	saldiri_1 = ["hucum", "yelpaze", "sicra", "ates"]
	saldiri_2 = ["sicra", "yelpaze", "hucum", "ates", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
