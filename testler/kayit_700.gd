extends SceneTree

func _initialize() -> void:
	var kok := OS.get_user_data_dir().path_join("kontrol_700_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	var yol := kok+"/deneme.json"
	if DirAccess.make_dir_absolute(kok)!=OK:
		quit(1)
		return
	var a := Kayit.yaz(yol,'{"puan":700}',"json")
	var b := Kayit.yaz(yol,'{"puan":701}',"json")
	var c := not Kayit.yaz(yol,'{',"json") and Kayit.oku(yol,"json")=='{"puan":701}'
	var f := FileAccess.open(yol,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	var d := Kayit.oku(yol,"json")=='{"puan":700}' and Kayit.kurtarilan.has(yol)
	var e := Kayit.ayikla(PackedStringArray(["--god","--silah","L","--dil","tr"]))==PackedStringArray(["--dil","tr"])
	for ek in ["",".bak",".tmp"]:
		if FileAccess.file_exists(yol+ek):
			DirAccess.remove_absolute(yol+ek)
	DirAccess.remove_absolute(kok)
	print("KAYIT ",[a,b,c,d,e])
	quit(0 if a and b and c and d and e else 1)
