extends SceneTree

func _initialize() -> void:
	call_deferred("_dene")

func _dene() -> void:
	var a = root.get_node("Ayar")
	var adet := 0
	for mod in [0,8,16,32]:
		a.evren_modu = mod
		for n in range(1,22):
			a.evren_sec(n)
			var beklenen: int = mod if mod else (8 if n>=12 and n<=15 else (32 if n>=19 else 16))
			if a.evren != beklenen:
				push_error("Evren %d / %d" % [n,mod])
				quit(1)
				return
			adet += 1
	print("EVREN ", adet, "/84")
	quit(0)
