extends "res://testler/ortak.gd"

const Hat := preload("res://oyun/dunya/yan_hat.gd")

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran:Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(90)
	var oyun = ekran.vp.get_child(0)
	var oncesi := Ayar.madalyalar.duplicate(true)
	Ayar.madalyalar = {}
	dene(Hat.acik(0) and not Hat.acik(1) and not Hat.acik(2),"Gizli hat sırası")
	if not oyun.screen is BaslikEkrani:
		oyun._show_title("modlar")
	var menu = oyun.screen
	menu._sayfa_kur("modlar")
	dene("hat" in menu.ids and menu.hat_i==0,"Özel Modlar ve hat seçimi")
	menu._degistir("hat",1)
	menu._sec("hat")
	dene(menu.hat_i==1 and menu.cikis==0 and menu._deger("hat")=="< 2 / 3 >","İkinci hat kilidi")
	menu._degistir("hat",-1)
	for i in 3:
		oyun.oyun_modu = "meydan"
		oyun.meydan_g = Hat.gorev(i)
		oyun.level_i = 0
		dene(Hat.acik(i),"Hat %d açık"%(i+1))
		for ust in [false,true]:
			oyun._start_level()
			await bekle(85)
			var d = oyun.dunya
			var o = d.oyuncular[0]
			d.bitti.disconnect(oyun._on_finished)
			dene(d.gw==128 and d.gh==15 and d.tema==Hat.HATLAR[i].tema and o.canli(),"Hat %d harita ve doğuş"%(i+1))
			if not ust:
				o.global_position=Vector2(1924,180)
				dene(d._meydan_adim() and d.tamam and d.yan_hat.say==0,"Hat %d alt çıkış"%(i+1))
			else:
				var h = d.yan_hat
				o.global_position=Hat.KILIT[0]
				d.gecitler.cag[0]=16
				dene(not d._meydan_adim() and h.say==0,"Farklı çağda kilit kapalı")
				for k in 3:
					var p:Vector2 = Hat.KILIT[k]
					o.global_position=p
					d.gecitler.cag[0]=h.sira[k]
					var tamam:bool = d._meydan_adim()
					dene(d.fizik.kod(int(p.x/16),8)==1 and h.say==k+1 and tamam==(k==2),"Hat %d üst yol geçidi %d"%[i+1,k+1])
				dene(d.tamam,"Hat %d kestirme"%(i+1))
		Ayar.madalyalar[oyun.meydan_g.id] = {"m":"B","sure":1800}
	Ayar.madalyalar = oncesi
	oyun._bolumu_kapat()
	await bekle(3)
	print("HATLAR ",say-hata,"/",say," hata=",hata)
	get_tree().quit(1 if hata else 0)
