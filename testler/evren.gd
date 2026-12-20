extends SceneTree

func _initialize() -> void:
	call_deferred("_dene")

func _dene() -> void:
	var a = root.get_node("Ayar")
	var adet := 0
	var cfg := ConfigFile.new()
	assert(a.evren_tercihi(cfg)==64)
	for mod in [0,8,16,32,64]:
		cfg.set_value("ayar","evren",mod)
		assert(a.evren_tercihi(cfg)==(64 if mod==0 else mod))
		a.evren_modu = mod
		for n in range(1,22):
			a.evren_sec(n)
			var beklenen: int = mod if mod else 64
			if a.evren != beklenen:
				push_error("Evren %d / %d" % [n,mod])
				quit(1)
				return
			adet += 1
	print("EVREN ", adet, "/105")
	quit(0)
