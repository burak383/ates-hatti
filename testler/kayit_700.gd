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
	var g := _imza(kok)
	for ad in DirAccess.get_files_at(kok):
		DirAccess.remove_absolute(kok.path_join(ad))
	DirAccess.remove_absolute(kok)
	var h := _saat()
	print("KAYIT ",[a,b,c,d,e,g,h])
	quit(0 if a and b and c and d and e and g and h else 1)

# Sunucu tarihi 22 Aralık 2026: gün 20809, hafta 2973. Gece yarısından sonraki iki saatte dünkü görev de geçerli.
func _saat() -> bool:
	var ogle := PackedStringArray(["Server: x","date: Tue, 22 Dec 2026 12:00:00 GMT"])
	var gece := PackedStringArray(["Date: Tue, 22 Dec 2026 01:30:00 GMT"])
	return (Kayit.gunu_tutar("gun_20809",ogle) and Kayit.gunu_tutar("yerel_20809_2",ogle) and Kayit.gunu_tutar("hafta_2973",ogle)
		and Kayit.gunu_tutar("gun_20808",gece) and Kayit.gunu_tutar("gun_20809",gece)
		and not Kayit.gunu_tutar("gun_20810",ogle) and not Kayit.gunu_tutar("gun_20808",ogle) and not Kayit.gunu_tutar("hafta_2974",ogle)
		and not Kayit.gunu_tutar("gun_20809",PackedStringArray()))

# İmza: sağlam dosya güvenli; değiştirilen, imzası silinen ya da adı değişen dosya telefonda güvenli değil.
func _imza(kok: String) -> bool:
	Kayit.imza_zorunlu = true
	var yol := kok+"/ayar.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("magaza","kredi",120)
	cfg.set_value("ayar","dil","tr; imza ")
	var ok: bool = Kayit.cfg_kaydet(cfg,yol) and Kayit.guvenli(Kayit.cfg_yukle(yol)) and Kayit.cfg_yukle(yol).get_value("magaza","kredi")==120
	var metin := FileAccess.get_file_as_string(yol)
	for bozuk in [metin.replace("120","9999"),metin.left(metin.rfind(Kayit.IMZA)),metin.replace("imza ","imza 0")]:
		var f := FileAccess.open(yol,FileAccess.WRITE)
		f.store_string(bozuk)
		f.close()
		ok = ok and not Kayit.guvenli(Kayit.cfg_yukle(yol)) and not Kayit.cfg_yukle(yol).get_sections().is_empty()
	ok = ok and Kayit._nesneli("a=Object(GDScript)") and Kayit._nesneli('[x]\nb=[1, Resource ("res://a.gd")]') and not Kayit._nesneli('ad="Object(1) \\" Resource("')
	var g := FileAccess.open(kok+"/baska.cfg",FileAccess.WRITE)
	g.store_string(metin)
	g.close()
	ok = ok and not Kayit.guvenli(Kayit.cfg_yukle(kok+"/baska.cfg"))
	Kayit.imza_zorunlu = false
	return ok and Kayit.guvenli(Kayit.cfg_yukle(yol))
