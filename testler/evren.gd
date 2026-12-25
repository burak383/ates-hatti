## Görünüm seçimi (HD, 32, 16, 8 bit): kayıttan okuma, bozuk değer ve süzgeç düğümü.
extends SceneTree

func _initialize() -> void:
	call_deferred("_dene")


func _dene() -> void:
	var a = root.get_node("Ayar")
	var cfg := ConfigFile.new()
	var hata := int(a.evren_tercihi(cfg) != 64)
	for mod in [0, 7, 8, 16, 32, 64]:
		cfg.set_value("ayar", "evren", mod)
		hata += int(a.evren_tercihi(cfg) != (mod if mod in a.EVRENLER else 64))
	var ekran = load("res://game/ekran.tscn").instantiate()
	root.add_child(ekran)
	for mod in [8, 64, 16, 64, 32]:
		a.evren_modu = mod
		await process_frame
		await process_frame
		var bitli: bool = mod != 64
		hata += int(ekran.arayuz.visible == bitli)
		hata += int((ekran.resim.texture.get_size() == Vector2(426, 240)) != bitli)
	a.evren_modu = 64
	print("EVREN hata=", hata)
	quit(int(hata > 0))
