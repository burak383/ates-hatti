## Boss of level 13, "KANAL YİYİCİ": the sand worm's cousin that the hive bred
## in the sewers - it swims through the sewage instead of the sand. Same
## moves as the Kum Solucanı (boss_kum_solucani.gd), sickly green and pale.
## Its JAW, then the HEAD.
extends "res://game/enemies/boss_kum_solucani.gd"


func _kur() -> void:
	super._kur()
	boss_adi = "KANAL YİYİCİ"
	score = 20000
	tint = Color(0.72, 1.0, 0.78)


func draw_sprite() -> void:
	super.draw_sprite()
	# the worm's sprites hang under a clipping rect: tint that
	if kap:
		kap.modulate = Color(0.62, 0.95, 0.66)
