## Boss of level 13, "ŞAHMERAN" (v4.0; was the Kanal Yiyici worm): the snake
## queen of the old tales, sleeping under the city until the hive's spores
## woke her. Moves like the Kum Solucanı (boss_kum_solucani.gd) - she swims
## through the sewage; her coils and crowned head are anadolu_v40.py's.
## Her CROWN, then her HEAD.
extends "res://oyun/dusman/patron/boss_kum_solucani.gd"


func _kur() -> void:
	super._kur()
	# v4.0: Şahmeran, the snake queen under the old city, woken by the spores
	boss_adi = "ŞAHMERAN"
	on = "sahmeran"
	cene.ad = "TAÇ"
	puan = 20000
	if Ayar.evren == 64:      # boynun kesik yüzünü ilk halka örter
		kap.move_child(bas, halkalar[0].get_index())
