extends Node
var e:Ekran
var l
var rol:String
var yol:String
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or not Kayit.yazma_kapali() or not args.has("--lan-dene"):
		get_tree().quit(2)
		return
	rol = args[args.find("--lan-dene")+1]
	yol = args[args.find("--lan-dene")+2]
	e = preload("res://game/ekran.tscn").instantiate()
	add_child(e)
	l = e.yerel
	if args.has("--gecikme"):
		l.gecikme = 30
	await get_tree().create_timer(1).timeout
	e.vp.get_child(0).screen._sec("lan")
	if not (args.has("--firebase-test") or args.has("--canli-test")):
		l.yerel_ag()
	await get_tree().create_timer(0.3).timeout
	await cek("liste")
	var vpn := args.has("--vpn-dene")
	var uzak := args.has("--uzak-dene") or vpn
	var otomatik := args.has("--kod-dene") or uzak
	if args.has("--firebase-test") or args.has("--canli-test"):
		if not await bulut(args.has("--sosyal-test")):
			print("BULUT FAIL ",l.durum," ",l.bilgi.text," ",l.lobi.f.hata)
			get_tree().quit(1)
			return
	else:
		if rol=="ev":
			l.isim.text = "Bozkır"
			l.parola.text = "" if otomatik else "Deneme-235"
			if uzak:
				if vpn:
					l._vpn()
				else:
					l._internet()
				await cek("vpn" if vpn else "internet")
				l.adres.text = "100.90.80.70" if vpn else "203.0.113.5"
				l.panel.find_children("*","Button",true,false)[-1].pressed.emit()
				if not l.uzak or l.duyuru or l.sifre.length()!=32:
					get_tree().quit(1)
					return
			else:
				l._kur()
			if args.has("--telefon-dene"):
				await get_tree().create_timer(450).timeout
				get_tree().quit()
				return
			if otomatik:
				var dosya := FileAccess.open(yol.path_join("davet.tmp"),FileAccess.WRITE)
				dosya.store_string(l.davet() if uzak else l.davet().replace(l.ip,"127.0.0.1"))
				dosya.close()
			elif l.davet().contains("Deneme-235"):
				get_tree().quit(1)
				return
			print("LISTEN ",l.durum," ",l.ip)
			await cek("oda")
		else:
			await get_tree().create_timer(2.5).timeout
			print("ROOMS ",l.odalar)
			l.adres.text = "127.0.0.1"
			l._sec()
			l.secili = 2
			l.parola.text = "Yanlis01"
			l._baglan()
			if not await bekle("liste",12):
				return
			print("REJECT ",l.bilgi.text)
			await get_tree().create_timer(2.2).timeout
			if otomatik:
				l.davet_oku(FileAccess.get_file_as_string(yol.path_join("davet.tmp")))
				if l.durum!="sor" or l.parola.text.length()!=(32 if uzak else 6):
					get_tree().quit(1)
					return
			else:
				if l.odalar.is_empty():
					l.adres.text = "127.0.0.1"
					l._sec()
				else:
					l._oda_sec(l.odalar.keys()[0])
				l.parola.text = "Deneme-235"
			if uzak:
				if not l.uzak or l.tunel!=vpn or l.ip!=("100.90.80.70" if vpn else "203.0.113.5"):
					get_tree().quit(1)
					return
				# Sadece testte örnek genel adres yerine aynı makinedeki eşe bağlan.
				l.ip = "127.0.0.1"
			l._baglan()
	if not await bekle(rol,75):
		return
	print("JOIN ",rol)
	if args.has("--paylasim-dene"):
		await get_tree().create_timer(0.65).timeout
		var g = l.ana.dunya.paylasim
		var eski: int = Ayar.evren_modu
		g.tus(0)
		await get_tree().create_timer(1.12).timeout
		if Ayar.evren_modu != eski:
			print("EVREN HATA ",rol," ",Ayar.evren_modu," ",eski)
			get_tree().quit(1)
			return
		print("SABIT EVREN OK ",rol," ",Ayar.evren_modu)
	if args.has("--kurtar-dene"):
		await get_tree().create_timer(1.1).timeout
		var kare:int = l.ana.dunya.frame
		if rol=="konuk":
			l.ag.close()
		await get_tree().create_timer(6.5).timeout
		if not l.lobi.aktarim or l.donuyor or not is_instance_valid(l.ana.dunya) or l.ana.dunya.frame<=kare:
			print("RECONNECT FAIL ",l.durum)
			get_tree().quit(1)
			return
		print("RECONNECT OK ",kare," ",l.ana.dunya.frame)
		if rol=="ev":
			l.sonuc("clear")
		await get_tree().create_timer(2.0).timeout
		if l.lobi.tur!=2 or l.durum!=rol:
			print("REPLAY FAIL ",l.lobi.tur," ",l.durum)
			get_tree().quit(1)
			return
		print("REPLAY OK")
	var an := Time.get_ticks_msec()
	if rol=="konuk":
		while l.gelen<4 and Time.get_ticks_msec()-an<7000:
			await get_tree().process_frame
		print("FRAMES ",l.gelen," ",l.no)
		if l.gelen==0:
			get_tree().quit(1)
			return
		var kol := e.dokunmatik._dinlenme_merkezi()
		e.dokunmatik._bas(0,kol+Vector2.RIGHT*e.dokunmatik._stick_r*0.7)
		e.dokunmatik._bas(1,e.dokunmatik._kontrol.ates[0])
		await get_tree().create_timer(1.8).timeout
		await cek("oyun")
		e.dokunmatik._hepsini_birak()
		await get_tree().create_timer(0.55).timeout
		print("GUEST OK ",l.gelen," FRAME ",l.ana.dunya.frame," POS ",l.ana.dunya.oyuncular[1].global_position," CORR ",l.duzeltme)
		print("PING ",l.ping," LOSS ",l.kayip," RELAY ",l.lobi.aktarim)
		if l.gelen<30 or l.ana.dunya.frame<20 or l.ana.dunya.oyuncular[1].global_position.x<=l.ana.dunya.oyuncular[0].global_position.x+30:
			get_tree().quit(1)
			return
		l.bitir("test")
		await get_tree().create_timer(0.7).timeout
	else:
		var uygun := false
		while Time.get_ticks_msec()-an<11000 and l.evde():
			var d = l.ana.dunya
			if d and d.girdiler.size()==2 and d.girdiler[1].basili(Girdi.SAG) and d.girdiler[1].basili(Girdi.ATES) and not d.girdiler[0].basili(Girdi.SAG):
				uygun = true
			await get_tree().physics_frame
		print("P2 ",uygun," ",l.durum," ",l.giden," BYTES ",l.toplam_bayt)
		if not uygun:
			get_tree().quit(1)
			return
	if not await bekle("liste",10):
		return
	l.geri()
	print("LAN OK ",rol)
	get_tree().quit(0)

func bekle(hedef:String,sn:int) -> bool:
	var an := Time.get_ticks_msec()
	while l.durum!=hedef and Time.get_ticks_msec()-an<sn*1000:
		await get_tree().process_frame
	if l.durum!=hedef:
		print("FAIL ",l.durum," ",l.bilgi.text)
		get_tree().quit(1)
		return false
	return true

func cek(ad:String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(yol.path_join(rol+ad+".png"))

func bulut(sosyal:bool) -> bool:
	var b = l.lobi
	var f = b.f
	if not f.test:
		f.dosya = ""
	await b.ac()
	if l.durum!="bulut" or f.uid=="":
		return false
	print("FIREBASE AUTH OK")
	await cek("cevrimici")
	var dosya := yol.path_join("oda.tmp")
	if rol=="ev":
		if sosyal:
			var k := FileAccess.open(dosya,FileAccess.WRITE)
			k.store_string(f.uid)
			k.close()
			for i in 50:
				var d = await f.oku("requests/"+f.uid)
				if d is Dictionary:
					var kim:String = d.keys()[0]
					if not await f.arkadas(kim,true):
						return false
					await acik_liste(b)
					await cek("arkadas")
					print("FRIENDS OK")
					b.kur(kim)
					return true
				await get_tree().create_timer(0.4).timeout
			return false
		b.kur("")
		for i in 200:
			if b.oda!="":
				var k := FileAccess.open(dosya,FileAccess.WRITE)
				k.store_string(b.oda)
				k.close()
				await cek("kod")
				b.kabul = true
				if OS.get_cmdline_user_args().has("--mobil-es"):
					for j in 260:
						if l.evde():
							print("MOBILE PEER OPEN")
							break
						await get_tree().create_timer(1).timeout
					var hareket := false
					for j in 3600:
						if not l.evde():
							break
						if l.tuslar & Girdi.SAG and not hareket:
							hareket = true
							print("MOBILE MOVE OK")
						await get_tree().physics_frame
					if l.evde():
						l.bitir("test")
					get_tree().quit(0 if hareket else 1)
				return true
			await get_tree().create_timer(0.05).timeout
		return false
	for i in 100:
		if FileAccess.file_exists(dosya):
			break
		await get_tree().create_timer(0.15).timeout
	var hedef := FileAccess.get_file_as_string(dosya)
	l.secili = 2
	if not sosyal:
		b.katil(hedef)
		return true
	if not await f.arkadas(hedef):
		return false
	for i in 60:
		var d = await f.oku("invites/"+f.uid)
		if d is Dictionary and d.has(hedef):
			print("INVITE OK")
			await acik_liste(b)
			await cek("davet")
			b.davet_al(hedef,d[hedef])
			return true
		await get_tree().create_timer(0.5).timeout
	return false

func acik_liste(b) -> void:
	b.menu()
	for i in 80:
		if not b.dostlar.is_empty():
			break
		await get_tree().create_timer(0.1).timeout
	print("LISTE ",b.dostlar.map(func(d): return d[1]+" "+d[4]))
