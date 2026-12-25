extends Node

var hata := 0
var say := 0
var tus := [0,0]

func _ready() -> void:
	call_deferred("_denetle")

func dene(ok: bool, ad: String) -> void:
	say += 1
	if not ok:
		hata += 1
	print("OK " if ok else "BASARISIZ ", ad)

func bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func cek(ad: String) -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--kare-yol")
	if i >= 0 and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[i+1].path_join(ad + ".png"))

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(110)
	var oyun = ekran.vp.get_child(0)
	var d = oyun.dunya
	var arena = preload("res://oyun/dusman/patron/patron_temel.gd").ArenaKatmani
	for hp in [100,51,50,31,30,1,0]:
		dene(arena.asama(hp,100)=={100:1,51:1,50:2,31:2,30:3,1:3,0:0}[hp],"arena %d"%hp)
	var gun := Meydan.LISTE[-7]
	var hafta := Meydan.LISTE[-6]
	dene(Meydan.hazirla(gun,4).id!=Meydan.hazirla(gun,5).id and gun.id=="gun","günlük geçiş")
	dene(Meydan.hazirla(hafta,4).id==Meydan.hazirla(hafta,10).id and Meydan.hazirla(hafta,11).id!=Meydan.hazirla(hafta,10).id,"pazartesi geçişi")
	var kayitli = Ayar.gorunum[0]
	Ayar.gorunum[0] = "bilinmeyen"
	dene(Gorunum.secili(1)=="mavi" and Gorunum.isik_rengi(1)==Gorunum.ISIK.mavi[0],"bozuk görünümden kurtarma")
	Ayar.gorunum[0] = kayitli
	var sahneler := {}
	var takip = preload("res://oyun/dunya/takip.gd").new()
	for i in 27:
		var veri: Array = takip.SAHNELER[i]
		takip.rota = veri[2]
		sahneler[veri[0]] = true
		dene(takip.manevra(72).is_finite() and veri[1] in [3,4,5],"takip %d"%(i+1))
	takip.free()
	dene(sahneler.size()==27,"27 kargo görevi")
	var pozlar := {}
	for uzaklik in KosFaz.DONGU:
		pozlar[OyuncuGorunum.kos_pozu(uzaklik,0)] = true
	dene(pozlar.size()==16 and OyuncuGorunum.kos_pozu(KosFaz.DONGU,0)==0,"16 koşu fazı ve döngü")
	var p = d.oyuncular[0]
	var q = d.oyuncular[1]
	p.girdi.kaynak = func(): return tus[0]
	q.girdi.kaynak = func(): return tus[1]
	dene(not d.god_mode and p.yerde_mi() and q.yerde_mi(), "ölümsüzlük kapalı ve iki oyuncu yerde")
	var bas := Ses._vurmali(false)
	var zil := Ses._vurmali(true)
	dene(bas.data.size()==9000 and zil.data.size()==3700 and bas.data[50]!=0,"ritim sesleri")
	var av = d.aktorler.get_node_or_null("Takip")
	dene(av!=null and av.bas>0 and av.tur==0,"bölüm 1 takip rotası")
	var pad := ekran.dokunmatik
	d.duraklat(true)
	await bekle(3)
	await cek("duraklat")
	for id in ["ac","sol"]:
		var dok := InputEventScreenTouch.new()
		dok.position = pad._panel()[id].get_center()
		dok.pressed = true
		pad.girdi(dok)
		dok.pressed = false
		pad.girdi(dok)
	await bekle(2)
	dene(pad._duzen and pad._solak(), "dokunma olayı solak düzenini açtı")
	await cek("duzen")
	pad._bas(2,pad._panel().iptal.get_center())
	d.duraklat(false)
	await bekle(4)
	var canlar := Vector2i(p.canlar, q.canlar)
	p.koruma = 0
	p.can.kalan = 1
	p.vur("deneme")
	await bekle(60)
	print("YER ",p.global_position," ",q.global_position," ",p.dm.ad)
	dene(p._yardim and p.dm.ad=="yerde_olu","yardım penceresi")
	tus[1] = Girdi.ASAGI
	await bekle(8)
	dene(p._kaldir == 0.0, "uzaktan yardım yok")
	q.global_position = p.global_position + Vector2(22,-1)
	q.reset_physics_interpolation()
	await bekle(18)
	dene(p._kaldir > 0.0 and not p.canli(), "yardım sürüyor")
	await cek("yardim")
	tus[1] = 0
	await bekle(3)
	dene(p._kaldir == 0.0,"bırakınca ilerleme sıfır")
	tus[1] = Girdi.ASAGI
	await bekle(42)
	tus[1] = 0
	dene(p.kurtarildi and p.canli() and not p._yardim and p.koruma>0,"kaldırma ve koruma")
	dene(Vector2i(p.canlar,q.canlar)==canlar,"iki can havuzu da korunur")
	p.koruma = 0
	p.can.kalan = 1
	p.vur("tekrar")
	await bekle(165)
	dene(p.canli() and not p._yardim and p.canlar==canlar.x-1,"ikinci kayıp normal doğuş")
	dene(d.ates_sirasi(p,true) and not d.ates_sirasi(q,true),"eş zamanlı bomba engeli")
	dene(not d.ates_sirasi(q),"salvo aralığı")
	var acici = preload("res://oyun/dunya/ust_gecit.gd")
	var alan := false
	for xx in range(7,d.fizik.gw-38):
		for yy in range(7,d.fizik.gh):
			if d.fizik.kati_mi(xx+2,yy) and acici._acik_yol(d.fizik,xx,yy)>=6:
				var sandik := KirilirSiper.new()
				sandik.position = Vector2(xx*16+40, yy*16+FizikKurucu.YUZEY)
				sandik.dunya = d
				d.aktorler.add_child(sandik)
				sandik._ac()
				sandik.queue_free()
				for ek in get_tree().get_nodes_in_group("ust_gecit"):
					if ek.kisa:
						alan = true
						ek.queue_free()
				if alan:
					break
		if alan:
			break
	dene(alan, "kırılır kilit ve kısa köprü")
	await bekle(2)
	var t = p.tabanca
	t.kilit_bas = 1.6
	t.kilit = 1.55
	t.denendi = false
	t._bosalt_dene()
	dene(d.ustalik==0 and t.kilit>1.55,"erken basma")
	for i in 3:
		t = p.tabanca if i != 1 else q.tabanca
		t.denendi = false
		t.kilit_bas = 1.6
		t.kilit = 0.8
		t.pencere = Vector2(0.40,0.56)
		t._bosalt_dene()
		t._bosalt_dene()
		dene(d.ustalik==i+1 and t.kilit==0.0, "ortak sayaç ve tek teslim %d" % i)
		if i < 2:
			dene(d.gecit_sayisi == 0,"erken açılmadı")
	dene(d.gecit_sayisi>0 and p.koruma>0, "üst geçit ve ustalık koruması")
	var yollar := get_tree().get_nodes_in_group("ust_gecit")
	print("GEÇİTLER ", yollar.map(func(g): return g.global_position))
	if not yollar.is_empty():
		var yol = yollar[0]
		p.global_position = yol.global_position + Vector2(28,45)
		q.global_position = p.global_position + Vector2(-24,0)
		p.reset_physics_interpolation()
		await bekle(4)
		tus[0] = Girdi.ZIPLA
		await bekle(52)
		tus[0] = 0
		dene(p.is_on_floor() and absf(p.global_position.y-yol.global_position.y)<1.0 and p._platformda(), "alttan sıçra ve üstte dur")
		await cek("gecit")
		tus[0] = Girdi.SAG
		await bekle(int((yol.genislik-66)/Oyuncu.kosu_hizi()*60.0))
		tus[0] = 0
		dene(yol.alindi and not yol.is_physics_processing(),"geçit ödülü tek sefer")
		await bekle(3)
		tus[0] = Girdi.ASAGI | Girdi.ZIPLA
		await bekle(3)
		tus[0] = 0
		await bekle(32)
		dene(p.global_position.y>yol.global_position.y+24,"geçitten aşağı in")
	p.aktif_son = d.frame
	dene(q.aktif_saldiri("mor") and q.takim_son==d.frame and p.takim_son==d.frame,"takım salvosu")
	q.koruma = 0
	q.kalkan = 0
	q.can.kalan = 1
	q.canlar = 0
	q.vur("zaman")
	await bekle(308)
	dene(not q.oyunda() and p.canli(),"süre dolunca seyirci")
	p.tabanca.sifirla()
	for i in 5:
		p.tabanca.seri_ekle()
	dene(p.tabanca.guc > 2.4,"beşli seri")
	p.tabanca.isle(3.0,false)
	dene(p.tabanca.guc == 0,"güç süresi")
	p.silah_no = Silahlar.NORMAL
	p.yedek_silah = Silahlar.LAZER
	p.silah_degistir()
	dene(p.tabanca.birlesim==1 and p.silah_no==Silahlar.LAZER,"sarmal kuruldu")
	p.tabanca._birlesim_at(p.global_position,0.0)
	dene(p.tabanca.birlesim==0,"tek atımlık sarmal")
	p.tabanca.birlesim_son -= 181
	p.tabanca.birlestir(Silahlar.ROKET,Silahlar.HIZLI)
	dene(p.tabanca.birlesim==2,"kırıcı kuruldu")
	p.tabanca._birlesim_at(p.global_position,0.0)
	p.izli_fisek = 0
	p.tabanca.isi = 95.0
	p.tabanca.kilit = 0.5
	p.atil_bekleme = 1.0
	for kod in ["komando","hayalet","muhendis","kamuflaj","mor","oncu07","kizil","mavi"]:
		p.aktif_son = d.frame-Kahraman.bekleme(kod)
		dene(p.aktif_saldiri(kod) and not p.aktif_saldiri(kod),"aktif saldırı "+kod)
	dene(p.izli_fisek >= 3 and p.atil_bekleme == 0.0 and p.ikinci_atil,"uzmanlık: izli, yenileme ve çift atılma")
	dene(p.tabanca.isi <= 45 and p.tabanca.kilit == 0.0 and p.tabanca.guc >= 2.0,"uzmanlık: ısı ve güç")
	dene(p.koruma >= 1 and p.kalkan >= 1,"uzmanlık: koruma ve kalkan")
	dene(not q.aktif_saldiri("mor"),"seyirci özel atış yapamaz")
	for kahraman in ["komando","hayalet","muhendis"]:
		dene(Gorunum.acik_mi(kahraman) and Gorunum.bul(kahraman).id==kahraman and Gorunum.PALETLER[kahraman].size()<=24,"seçim "+kahraman)
	for kimlik in ["komando","hayalet","muhendis","mavi","kamuflaj","mor","oncu07","kizil"]:
		p.taktik_son = d.frame-300
		dene(p.taktik(kimlik) and not p.taktik(kimlik),"taktik ve bekleme "+kimlik)
	dene(p.ikinci_atil and p.kalkan>0 and p.koruma>=3 and p.tabanca.guc>=3.5,"yetenek etkileri")
	p.aktif_son = d.frame-720
	tus[0] = Girdi.SELECT | Girdi.ATIL
	await bekle(3)
	dene(d.frame-p.aktif_son<8 and p.dm.ad!="atil","tuşla özel salvo")
	tus[0] = 0
	await bekle(2)
	p.bomba_son = d.frame-300
	dene(p.yakin_destek() and not p.yakin_destek(),"bomba ve tekrar kilidi")
	const Yan := preload("res://oyun/silah/ikincil.gd")
	dene(Yan.veri(false,1).delici and Yan.veri(false,3).hasar > Yan.veri(false,1).hasar,"keskin nişancı seviyeleri")
	dene(Yan.veri(true,1).alan > 0 and Yan.veri(true,3).alan > Yan.veri(true,1).alan,"plazma alan yükseltmesi")
	var ilk_atis: int = d.atis
	p.ikincil_son = d.frame - 180
	tus[0] = Girdi.SELECT | Girdi.ATES | Girdi.YUKARI
	await bekle(3)
	dene(d.atis == ilk_atis + 1 and not Yan.at(p,true),"keskin atış ve ikincil kilidi")
	tus[0] = 0
	await bekle(2)
	p.ikincil_son = d.frame - 180
	tus[0] = Girdi.SELECT | Girdi.ATES | Girdi.ASAGI
	await bekle(3)
	dene(d.atis == ilk_atis + 2 and d.frame - p.ikincil_son < 8,"plazma tuşu")
	tus[0] = 0
	var kalan: int = p.canlar
	d._can_odunc(q)
	dene(q.canli() and p.canlar==kalan-1, "mevcut can paylaşımı")
	oyun._bolumu_kapat()
	await bekle(3)
	dene(oyun.dunya==null,"bölümü güvenle kapat")
	var ayar_test := preload("res://game/goruntu_butcesi.gd").new()
	for hz in [60,90,120]:
		ayar_test.sifirla()
		ayar_test.geri = 12
		for i in 2:
			dene(ayar_test.karar(hz * 0.7,hz,1,1)==1,"kısa düşüş yok sayılır")
		dene(ayar_test.karar(hz * 0.7,hz,1,1)==0,"yükte kalite kısılır")
		for i in 11:
			ayar_test.karar(hz,hz,0,1)
		dene(ayar_test.karar(hz,hz,0,1)==1,"kararlı hızda kalite döner")
	dene(Engine.physics_ticks_per_second == 60,"fizik 60 Hz")
	print("ORTAK ",say-hata,"/",say," hata=",hata)
	get_tree().quit(1 if hata else 0)
