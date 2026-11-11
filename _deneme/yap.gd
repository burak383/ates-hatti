extends SceneTree
func _init() -> void:
	var b := BolumYapici.new()
	print("SONUC: ", b.build("res://_deneme/bolum1.txt", "res://_deneme/bolum1.tscn"))
	var b2 := BolumYapici.new()
	print("ASIL: ", b2.build("res://levels/bolum1.txt", "res://_deneme/asil1.tscn"))
	quit()
