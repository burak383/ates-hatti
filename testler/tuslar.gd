## TUŞLAR sayfası: tuş ve kol düğmesi atama, çakışınca yer değiştirme, ESC ile vazgeçme, kayıt, varsayılana dönüş.
##   XDG_DATA_HOME=BOŞ_KLASÖR godot --headless --path . --fixed-fps 60 res://testler/tuslar.tscn -- --menu --sessiz
extends Node

var hata := 0
var b


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await _bekle(40)
	b = ekran.vp.get_child(0).screen
	b._sayfa_kur("kontrol")
	await _bekle(20)
	await _tus(KEY_DOWN)      # sağ
	await _tus(KEY_ENTER)
	_sina("bekliyor", Tuslar.bekleyen == "right" and b.degerler[1].text == "YENİ TUŞA BAS", [Tuslar.bekleyen, b.degerler[1].text])
	await _tus(KEY_D)
	_sina("atandı", Tuslar.klavye.right == [KEY_D] and b.sayfa == "kontrol" and b.satir == 1, [Tuslar.klavye.right, b.sayfa, b.satir])
	b._sec("t_jump")
	await _tus(KEY_X)      # ATEŞ'in tuşu: yer değişir, menü geri gitmez
	_sina("yer değişti", Tuslar.klavye.jump == [KEY_X] and Tuslar.klavye.fire == [KEY_Z] and b.sayfa == "kontrol", Tuslar.klavye)
	b._sec("t_fire")
	await _tus(KEY_SPACE)      # ATIL'ın ikinci tuşu
	_sina("ikinci tuş", Tuslar.klavye.fire == [KEY_SPACE] and Tuslar.klavye.dash == [KEY_C], Tuslar.klavye)
	b._sec("t_dash")
	await _tus(KEY_ESCAPE)
	_sina("vazgeçti", Tuslar.bekleyen == "" and Tuslar.klavye.dash == [KEY_C] and b.sayfa == "kontrol", [Tuslar.bekleyen, b.sayfa])
	b._sec("t_dash")
	await _dugme(JOY_BUTTON_A)
	_sina("kol", Tuslar.kol.dash == [0] and Tuslar.kol.jump == [3], Tuslar.kol)
	_sina("oyun okur", InputMap.action_get_events("fire").any(func(e) -> bool: return e is InputEventKey and e.physical_keycode == KEY_SPACE))
	_sina("ipucu", Dil.cevir("Z / A").contains("X") or TusIpucu.stil != "klavye", Dil.cevir("Z / A"))
	var kayit := Kayit.cfg_yukle(Ayar.PATH)
	_sina("kayıt", kayit.get_value("ayar", "tuslar", {}).get("right") == [KEY_D] and kayit.get_value("ayar", "kol", {}).get("dash") == [0])
	Tuslar.yukle({"jump": []}, "bozuk")
	_sina("bozuk kayıt", Tuslar.klavye == Tuslar.KLAVYE and Tuslar.kol == Tuslar.KOL, Tuslar.kol)
	Tuslar.ata("jump", KEY_X, false)
	b._sec("t_")
	await _bekle(5)
	_sina("varsayılan", not Tuslar.degisti_mi() and not b._tus_bekle)
	print("TUSLAR hata=", hata)
	get_tree().quit(int(hata > 0))


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sina(ad: String, dogru: bool, ek = "") -> void:
	if not dogru:
		hata += 1
		print("HATA ", ad, " ", ek)


func _tus(k: int) -> void:
	for basili in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = basili
		Input.parse_input_event(e)
		await _bekle(4)
	await _bekle(4)


func _dugme(n: int) -> void:
	for basili in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = n
		e.pressed = basili
		Input.parse_input_event(e)
		await _bekle(4)
	await _bekle(4)
