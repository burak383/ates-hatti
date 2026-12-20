extends "res://testler/ortak.gd"
func _denetle()->void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran:Ekran=preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(115)
	var oyun=ekran.vp.get_child(0)
	var d=oyun.dunya
	var g=d.gecitler
	var p=d.oyuncular[0]
	var q=d.oyuncular[1]
	dene(Ayar.evren==64,"Ana dünya HD")
	dene(g.cag==[16,16],"başlangıç")
	g.tus(0)
	await bekle(2)
	dene(g.cag==[32,16] and p.tabanca.guc>0,"gelecek ve bağımsız geçiş")
	g.tus(0)
	g.tus(1)
	await bekle(2)
	dene(g.cag==[32,32] and g.ortak==1,"süre kilidi ve senkron")
	dene(Ayar.evren==32,"32 bit pencere")
	await cek("senkron")
	await bekle(74)
	dene(Ayar.evren==64,"Geçitten HD dünyaya geri dön")
	g.tus(0)
	await bekle(2)
	dene(g.cag==[8,32] and is_instance_valid(g.basamak[0]),"arşiv ve basamak")
	dene(Ayar.evren==8,"8 bit pencere")
	await cek("arsiv")
	await bekle(74)
	dene(Ayar.evren==64,"Geçitten HD dünyaya geri dön")
	g.tus(0)
	await bekle(2)
	dene(g.cag==[16,32] and g.basamak[0]==null,"basamak kalktı")
	dene(Ayar.evren==16,"16 bit pencere")
	await bekle(59)
	dene(Ayar.evren==64,"Son soğutmadan HD dünyaya geri dön")
	q.global_position=p.global_position+Vector2(22,0)
	p.canlar=3
	var once:int=q.canlar
	d.girdiler[0].dokunus |= Girdi.YUKARI
	g.tus(0)
	await bekle(2)
	dene(q.canlar==once+1 and p.canlar==2,"can devri")
	p.silah_no=1
	q.silah_no=2
	d.girdiler[1].dokunus |= Girdi.ASAGI
	g.tus(1)
	await bekle(2)
	dene(p.silah_no==2 and q.silah_no==1,"silah takası")
	oyun._bolumu_kapat()
	await bekle(3)
	print("GECIT ",say-hata,"/",say," hata=",hata)
	get_tree().quit(1 if hata else 0)
