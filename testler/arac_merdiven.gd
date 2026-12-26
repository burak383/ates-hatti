## 2. bölüm: tanktan inme (SELECT, tankın üstüne düşünce yeniden binmeme, merdivene geçme) ve merdivenin tepesine varma.
##   godot --headless --path . --fixed-fps 60 res://testler/arac_merdiven.tscn -- --bolum 2 --sessiz --zorluk normal --sahnesiz
extends Node

var d
var o
var tus := 0
var hata := 0


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await _bekle(60)
	d = ekran.vp.get_child(0).dunya
	o = d.oyuncular[0]
	o.girdi.kaynak = func() -> int: return tus
	var tank = null
	for c in d.aktorler.get_children():
		if c is ZirhliArac:
			tank = c
	d.dusmansiz = true
	d.isinla(tank.global_position + Vector2(-12, -4))
	await _bekle(20)
	await _bas(Girdi.ASAGI, 2)
	_sina("bindi", o.dm.ad == "arac", o.dm.ad)
	await _bekle(20)
	await _bas(Girdi.SELECT, 3)
	_sina("indi", o.dm.ad == "oyun", o.dm.ad)
	await _bekle(150)
	_sina("yeniden binmedi", o.dm.ad == "oyun" and tank.surucu == null, o.dm.ad)
	_sina("silah değişmedi", o._select_kare == 0)
	await _bas(Girdi.ASAGI, 2)
	_sina("isteyince bindi", o.dm.ad == "arac", o.dm.ad)
	# Merdiven 75. sütunda: önüne sür, YUKARI tut
	for i in 1500:
		if absf(tank.global_position.x - 1208.0) < 10.0:
			break
		tus = Girdi.SAG if tank.global_position.x < 1208.0 else Girdi.SOL
		await get_tree().physics_frame
	tus = 0
	await _bekle(20)
	print("TANK ", tank.global_position)
	d.dusmansiz = false
	d.god_mode = false
	tus = Girdi.YUKARI
	await _bekle(30)
	_sina("merdivene geçti", o.dm.ad == "merdiven", [o.dm.ad, o.global_position])
	var can: int = o.canlar
	var vurulma: int = d.vurulma
	for i in 900:
		await get_tree().physics_frame
		if o.dm.ad == "oyun" and o.global_position.y < 19 * 16:
			break
	tus = 0
	_sina("tepeye çıktı", o.canli() and o.canlar == can and o.global_position.y < 19 * 16, [o.dm.ad, o.canlar, can, o.global_position])
	print("ARAC MERDIVEN hata=", hata, " vurulma=", d.vurulma - vurulma, " koruma=", snappedf(o.koruma, 0.1))
	get_tree().quit(int(hata > 0))


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _bas(t: int, n: int) -> void:
	tus = t
	await _bekle(n)
	tus = 0
	await _bekle(2)


func _sina(ad: String, dogru: bool, ek = "") -> void:
	if not dogru:
		hata += 1
		print("HATA ", ad, " ", ek)
