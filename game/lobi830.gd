extends Node
const Es = preload("res://game/es830.gd")
const F = preload("res://game/bulut830.gd")
var f := F.new()
var l
var oturum := 0
var oda := ""
var ev := false
var kanal
var alan:LineEdit
var sayfa := ""
var kabul := false
var beklenen := ""
var sonraki := 0
var bas := 0

func _ready() -> void:
	l = get_parent()
	add_child(f)
	Sunucu.f = f

func _process(_dt:float) -> void:
	var simdi := Time.get_ticks_msec()
	baglanti_kontrol(simdi)
	if f.uid!="" and (l.evde() or l.konuk()) and oda!="" and simdi>sonraki:
		sonraki = simdi+40000
		f.nabiz()
	if l.durum!="bulut":
		return
	if kanal:
		kanal.poll()
	var an := Time.get_ticks_msec()
	if ekip:
		ekip_adim(an)
	elif an>bak and sayfa.begins_with("ÇEVRİMİÇİ"):
		bak = an+5000
		bildirim(oturum)
	if an>sonraki and f.uid!="" and sayfa!="giris":
		sonraki = an+40000
		f.nabiz()

func iptal() -> void:
	oturum += 1
	ekip = false
	rakip = ""
	if ev and oda!="":
		oda_kapat(oda)
		if beklenen!="":
			f.sil("invites/"+beklenen+"/"+f.uid)
	if kanal:
		kanal.close()
	kanal = null
	oda = ""
	ev = false
	sayfa = ""
	beklenen = ""
	kabul = false

func ekran(ad:String) -> void:
	sayfa = ad
	l._temizle()
	l._yazi(ad,Rect2(26,65,770,34),21,l.TURKUAZ)

func ac() -> void:
	l._kapat()
	l.durum = "bulut"
	ekran("giris")
	l.bilgi.text = "Firebase oturumu açılıyor…"
	var n := oturum
	var ok := await f.nabiz()
	if n!=oturum:
		return
	if not ok:
		l._hata(f.hata)
		return
	sonraki = Time.get_ticks_msec()+40000
	menu()

func menu(m:="") -> void:
	if OS.has_feature("editor") and m!="":
		print("LOBI ",m)
	iptal()
	ekran("ÇEVRİMİÇİ   /   "+SEMBOL[f.avatar]+"  "+f.ad+"   •   "+f.kodum)
	l._dugme("PROFİL",Rect2(663,60,166,44),profil)
	l._dugme("ODA KUR",Rect2(26,116,254,56),kur.bind(""),true)
	l._dugme("HIZLI OYUN",Rect2(302,116,252,56),hizli_oyun)
	l._dugme("ARKADAŞ KODUM",Rect2(576,116,255,56),func():
		DisplayServer.clipboard_set(f.kodum if f.kodum!="" else f.uid)
		l.bilgi.text = "Oyuncu kimliğin kopyalandı. Arkadaşına özel mesajla gönder.")
	alan = l._alan("6 haneli oda kodu",Rect2(26,188,323,54),6)
	l._dugme("YAPIŞTIR",Rect2(362,188,192,54),davet_yapistir)
	l._dugme("KOD İLE KATIL",Rect2(576,188,255,54),func(): katil(alan.text.strip_edges()),true)
	l._dugme("ARKADAŞLARIM",Rect2(26,259,254,56),liste.bind("links",0))
	l._dugme("İSTEKLER",Rect2(302,259,252,56),liste.bind("requests",0))
	l._dugme("DAVETLERİM",Rect2(576,259,255,56),liste.bind("invites",0))
	l._dugme("AÇIK ODALAR",Rect2(576,326,255,50),genel)
	l._yazi("Bölüm %d    •    %s    •    Doğrudan WebRTC"%[l.bolum,l._ad()],Rect2(26,331,804,42),17)
	l.bilgi.text = m if m!="" else "Hızlı oyun ilk arkadaş davetine katılır. Kimliğin bu cihazda saklanır."

func hizli_oyun() -> void:
	var n := oturum
	var d = await f.oku("invites/"+f.uid)
	if n!=oturum:
		return
	if d is Dictionary and not d.is_empty():
		var k:String = d.keys()[0]
		davet_al(k,d[k])
	else:
		l.bilgi.text = "Bekleyen davet yok. Oda kurabilir veya kod girebilirsin."

func liste(t:String, s:int) -> void:
	oturum += 1
	var n := oturum
	ekran({"blocks":"ENGELLENENLER","son":"SON OYNANANLAR","links":"ARKADAŞLARIM","requests":"ARKADAŞLIK İSTEKLERİ","invites":"OYUN DAVETLERİ"}[t])
	l._dugme("MENÜ",Rect2(669,61,161,40),menu)
	if t=="links":
		alan = l._alan("Arkadaş kimliği",Rect2(26,110,415,45),64)
		l._dugme("YAPIŞTIR",Rect2(450,110,155,45),func(): alan.text = DisplayServer.clipboard_get().strip_edges().left(64))
		l._dugme("İSTEK GÖNDER",Rect2(617,110,214,45),ekle,true)
	l.bilgi.text = "Yükleniyor…"
	var r:Dictionary = {"ok":true,"data":f.son_esler}
	if t!="son":
		r = await f.istek(t+"/"+f.uid)
	if oturum!=n:
		return
	var d:Dictionary = r.data if r.data is Dictionary else {}
	var a := d.keys()
	if t=="son":
		a.sort_custom(func(x,y): return d[x]>d[y])
	var i := 0
	for k in a.slice(s,s+3):
		var p = await f.oku("players/"+k)
		var iki := false
		if t=="links":
			iki = await f.oku("links/"+k+"/"+f.uid)==true
		if oturum!=n:
			return
		var y := 166+52*i
		var ad:String = SEMBOL[clampi(int(p.get("avatar",0)),0,5)]+" "+AdSuz.goster(p.name) if p is Dictionary else "Oyuncu"
		if t=="links":
			ad += (("  •  Oyunda" if p is Dictionary and p.get("game",false) else "  •  Çevrimiçi") if p is Dictionary and absf(Time.get_unix_time_from_system()-float(p.at)/1000.0)<90 else "  •  Çevrimdışı") if iki else "  •  Bekliyor"
		l._yazi(ad,Rect2(26,y,400,45),17)
		if t=="links" and iki:
			l._dugme("DAVET ET",Rect2(435,y,192,44),kur.bind(k),true)
		elif t=="requests":
			l._dugme("KABUL",Rect2(435,y,192,44),onayla.bind(k),true)
		elif t=="invites":
			l._dugme("KATIL",Rect2(435,y,192,44),davet_al.bind(k,d[k]),true)
		if t=="blocks":
			l._dugme("ENGELİ AÇ",Rect2(641,y,190,44),engel.bind(k,false))
		elif t=="son":
			l._dugme("İSTEK GÖNDER",Rect2(435,y,192,44),istek.bind(k))
			l._dugme("ENGELLE",Rect2(641,y,190,44),engel_sor.bind(t,k,ad))
		else:
			l._dugme("SİL" if t=="links" else "RED",Rect2(633,y,85,44),kaldir.bind(t,k))
			l._dugme("ENGEL",Rect2(726,y,105,44),engel_sor.bind(t,k,ad))
		i += 1
	if s>0:
		l._dugme("‹ ÖNCEKİ",Rect2(26,335,240,44),liste.bind(t,s-3))
	l._dugme("YENİLE",Rect2(308,335,240,44),liste.bind(t,0))
	if s+3<a.size():
		l._dugme("SONRAKİ ›",Rect2(590,335,240,44),liste.bind(t,s+3))
	l.bilgi.text = ("%d kayıt"%a.size() if r.ok else f.hata)

func istek(k:String) -> void:
	var n := oturum
	var ok := await f.arkadas(k)
	if n==oturum:
		menu("İstek gönderildi." if ok else f.hata)

func ekle() -> void:
	var n := oturum
	var ok := await f.arkadas(alan.text.strip_edges())
	if n==oturum:
		if ok:
			liste("links",0)
		else:
			l.bilgi.text = f.hata

func onayla(k:String) -> void:
	var n := oturum
	var ok := await f.arkadas(k,true)
	if n==oturum:
		menu("Arkadaş eklendi." if ok else f.hata)

func kaldir(t:String,k:String) -> void:
	var n := oturum
	if t=="links":
		await f.cikar(k)
	else:
		await f.sil(t+"/"+f.uid+"/"+k)
	if n==oturum:
		liste(t,0)

func davet_al(k:String,kod:String) -> void:
	f.sil("invites/"+f.uid+"/"+k)
	katil(kod,k)

func kur(kim:String,herkes:=false) -> void:
	if l.bolum>Ayar.acik_bolum or Satin.kilitli(l.bolum):
		l.bilgi.text = "Önce bölümü aç."
		return
	iptal()
	var n := oturum
	ekran("ODA OLUŞTURULUYOR")
	var kod := await f.oda()
	if oturum!=n:
		if kod!="":
			f.sil("rooms/"+kod)
		return
	if kod=="":
		menu(f.hata)
		return
	ev = true
	oda = kod
	beklenen = kim
	if herkes:
		var yayinda := await f.yaz("public/"+kod,{"at":{".sv":"timestamp"},"name":f.ad,"level":l.bolum})
		if n!=oturum:
			return
		if not yayinda:
			menu(f.hata)
			return
	ekran(("AÇIK ODA" if herkes else "ÖZEL ODA")+"    /    BÖLÜM %d"%l.bolum)
	l._yazi(kod,Rect2(26,125,410,85),50,l.ALTIN)
	l._dugme("KODU KOPYALA",Rect2(440,138,390,59),func(): DisplayServer.clipboard_set(kod))
	l._dugme("DAVET BAĞLANTISI",Rect2(440,207,390,47),func():
		DisplayServer.clipboard_set(DAVET+kod)
		l.bilgi.text = "Davet bağlantısı kopyalandı.")
	l.bilgi.text = "Konuk bekleniyor. Oda 5 dakika açık kalır."
	if kim!="":
		var ok := await f.yaz("invites/"+kim+"/"+f.uid,kod)
		if n!=oturum:
			return
		if not ok:
			menu(f.hata)
			return
		l.bilgi.text = "Davet gönderildi. Arkadaşın bekleniyor."
	bas = Time.get_ticks_msec()
	while n==oturum and Time.get_ticks_msec()-bas<290000:
		var veri = await f.oku("rooms/"+kod+"/guest")
		if n!=oturum:
			return
		if veri is String:
			rakip = veri
			if herkes:
				f.sil("public/"+kod)
			if kim!="" and veri!=kim:
				menu("Beklenmeyen katılım. Yeniden oda kur.")
				return
			if kim=="":
				var p = await f.oku("players/"+veri)
				if n!=oturum:
					return
				var ad:String = SEMBOL[clampi(int(p.get("avatar",0)),0,5)]+" "+AdSuz.goster(p.name) if p is Dictionary else "Oyuncu"
				l._yazi(ad+" katılmak istiyor.",Rect2(26,230,406,46),20)
				l._dugme("KABUL ET",Rect2(26,296,390,55),func(): kabul = true,true)
				l._dugme("REDDET",Rect2(440,296,390,55),menu)
				l.bilgi.text = "Doğrudan bağlantıda eşler birbirinin IP adresini görebilir."
				while not kabul and n==oturum and Time.get_ticks_msec()-bas<290000:
					await get_tree().process_frame
			if n==oturum and (kabul or kim!=""):
				bagla(n)
				return
			break
		await get_tree().create_timer(1.5).timeout
	if n==oturum:
		menu("Oda süresi doldu.")

func katil(kod:String,kim:="") -> void:
	if not RegEx.create_from_string("^[0-9]{6}$").search(kod):
		l.bilgi.text = "6 haneli oda kodu gir."
		return
	iptal()
	var n := oturum
	ekran("KATIL    /    "+kod)
	oda = kod
	var ok := await f.yaz("rooms/"+kod+"/guest",f.uid)
	if n!=oturum:
		return
	if not ok:
		menu("Oda bulunamadı, dolu veya süresi dolmuş.")
		return
	var sahip = await f.oku("rooms/"+kod+"/host")
	if oturum!=n:
		return
	if not sahip is String or (kim!="" and sahip!=kim):
		menu("Davet artık geçerli değil.")
		return
	rakip = sahip
	l.bilgi.text = "Oda sahibinin onayı bekleniyor…"
	bagla(n)

const SEMBOL := ["★","◆","▲","☀","✚","●"]
const Aktar = preload("res://game/aktar840.gd")
const DAVET := "https://ates-hatti.ateshatti-58578.workers.dev/join/"
var rakip := ""
var yeni_davet := 0
var bak := 0
var son_link := 0
var bekleyen_link := ""
var zorluk := 1
var ekip := false
var hazirim := false
var diger_hazir := false
var diger_kisi := 0
var diger_ad := ""
var son_girdi := 0
var son_bildirim := 0
var tur := 0
var kazanildi := false
var aktarim := false
var otomatik := false
var hazir_etiket:Label
var bilgi_etiket:Label

static func link_kodu(veri:String) -> String:
	for kok in [DAVET,"ateshatti://join/",""]:
		if veri.begins_with(kok):
			var k := veri.trim_prefix(kok)
			if RegEx.create_from_string("^[0-9]{6}$").search(k) and k.length()==6:
				return k
	return ""

func baglanti_kontrol(an:int) -> void:
	if an<son_link:
		return
	son_link = an+850
	if FileAccess.file_exists("user://invite840.txt"):
		bekleyen_link = link_kodu(FileAccess.get_file_as_string("user://invite840.txt").strip_edges())
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://invite840.txt"))
	if bekleyen_link!="" and not is_instance_valid(l.ana.dunya) and is_instance_valid(l.ana.screen) and not l.acik:
		l.ac()
		ac()
	elif bekleyen_link!="" and l.durum=="liste":
		ac()
	elif bekleyen_link!="" and sayfa.begins_with("ÇEVRİMİÇİ"):
		alan.text = bekleyen_link
		bekleyen_link = ""
		l.bilgi.text = "Davet kodu alındı. Katılmak için KOD İLE KATIL'a dokun."

func bildirim(n:int) -> void:
	var d = await f.oku("invites/"+f.uid)
	if n==oturum and d is Dictionary and not d.is_empty() and not ekip and oda=="":
		if yeni_davet!=hash(d):
			yeni_davet = hash(d)
			l.bilgi.text = "● Yeni oyun davetin var! Davetlerim ekranını aç."
			if OS.has_feature("mobile"):
				Input.vibrate_handheld(75)
	elif n==oturum:
		yeni_davet = 0

func profil() -> void:
	oturum += 1
	ekran("PROFİL    /    "+f.kodum)
	alan = l._alan("Oyuncu adı",Rect2(26,120,490,52),16)
	alan.text = f.ad
	l._dugme("KAYDET",Rect2(540,120,290,52),kaydet,true)
	for i in SEMBOL.size():
		l._dugme(SEMBOL[i],Rect2(26+135*i,190,124,55),avatar_sec.bind(i),i==f.avatar)
	l._dugme("SON OYNANANLAR",Rect2(26,270,390,52),liste.bind("son",0))
	l._dugme("ENGELLENENLER",Rect2(435,270,395,52),liste.bind("blocks",0))
	l._dugme("MENÜ",Rect2(26,335,390,46),menu)
	l._dugme("HESABI SİL",Rect2(435,335,395,46),sil_onay)
	l.bilgi.text = "Adın öteki oyunculara görünür. Hakaret ve uygunsuz ad yasaktır."

func sil_onay() -> void:
	ekran("ÇEVRİMİÇİ HESABI SİL")
	l._yazi("Profil, arkadaş kodu, ilişkiler ve odalar silinecek.",Rect2(26,123,800,42),19)
	l._yazi("Bu işlem geri alınamaz. Yerel ilerlemen korunur.",Rect2(26,174,800,42),19)
	l._dugme("VAZGEÇ",Rect2(26,274,380,54),profil,true)
	l._dugme("KALICI OLARAK SİL",Rect2(425,274,405,54),sil_baslat)
	l.bilgi.text="Yeniden çevrimiçi olursan yeni bir kimlik oluşturulur."

func sil_baslat() -> void:
	oturum+=1
	var n:=oturum
	ekran("HESAP SİLİNİYOR")
	l.bilgi.text="Lütfen bekle…"
	var ok:=await f.hesap_sil()
	if n!=oturum:
		return
	if ok:
		l.geri()
		l.bilgi.text="Çevrimiçi hesabın silindi."
	else:
		sil_onay()
		l.bilgi.text="Silme tamamlanamadı. Bağlantını kontrol edip tekrar dene."

func avatar_sec(i:int) -> void:
	var ad := alan.text
	f.avatar = i
	profil()
	alan.text = ad

func kaydet() -> void:
	var ad := alan.text.strip_edges()
	if ad.length()<2:
		l.bilgi.text = "En az iki karakter gir."
		return
	if not AdSuz.temiz(ad):
		l.bilgi.text = "Bu ad kullanılamaz. Başka bir ad seç."
		return
	f.ad = ad
	f.sakla()
	var n := oturum
	var ok := await f.nabiz()
	if n==oturum:
		menu("Profilin kaydedildi." if ok else f.hata)

func engel_sor(t:String,k:String,ad:String) -> void:
	oturum += 1
	ekran("OYUNCUYU ENGELLE")
	l._yazi(ad,Rect2(26,123,800,42),21)
	l._yazi("Seni bir daha bulamaz, istek ve davet gönderemez.",Rect2(26,174,800,42),19)
	l._dugme("VAZGEÇ",Rect2(26,274,255,54),liste.bind(t,0),true)
	l._dugme("ENGELLE",Rect2(300,274,255,54),engel.bind(k,true))
	l._dugme("BİLDİR VE ENGELLE",Rect2(574,274,257,54),func():
		AdSuz.bildir(k,ad)
		engel(k,true))
	l.bilgi.text = "Bildirim: "+AdSuz.DESTEK

func engel(k:String,acik:bool) -> void:
	var n := oturum
	var yol := "blocks/"+f.uid+"/"+k
	if acik:
		if await f.yaz(yol,true):
			await f.cikar(k)
			f.son_esler.erase(k)
			f.sakla()
	else:
		await f.sil(yol)
	if n==oturum:
		liste("blocks",0)

func genel(s:=0) -> void:
	oturum += 1
	var n := oturum
	ekran("AÇIK ODALAR")
	l._dugme("ODA YAYINLA",Rect2(430,60,230,46),kur.bind("",true),true)
	l._dugme("MENÜ",Rect2(670,60,160,46),menu)
	var d = await f.oku("public")
	if n!=oturum:
		return
	var a := []
	if d is Dictionary:
		for k in d:
			if float(d[k].at)>Time.get_unix_time_from_system()*1000-290000:
				a.append(k)
	var i := 0
	for k in a.slice(s,s+4):
		l._dugme("%s   •   BÖLÜM %d   ›   KATIL"%[AdSuz.goster(d[k].name),d[k].level],Rect2(26,120+53*i,805,46),katil.bind(k,""))
		i += 1
	if s>0:
		l._dugme("‹ ÖNCEKİ",Rect2(26,338,245,44),genel.bind(s-4))
	l._dugme("YENİLE",Rect2(305,338,245,44),genel)
	if a.size()>s+4:
		l._dugme("SONRAKİ ›",Rect2(580,338,250,44),genel.bind(s+4))
	l.bilgi.text = "Açık oda yok." if a.is_empty() else "Katılınca karşı oyuncu IP adresini görebilir."

func davet_yapistir() -> void:
	var k := link_kodu(DisplayServer.clipboard_get().strip_edges())
	if k!="":
		alan.text = k
	else:
		l.bilgi.text = "Geçerli bir bağlantı veya oda kodu kopyala."

func oda_kapat(k:String) -> void:
	await f.sil("public/"+k)
	await f.sil("rooms/"+k)
func bagla(n:int) -> void:
	var yol := "rooms/"+oda+"/"
	var son := Time.get_ticks_msec()+60000
	var sir := ""
	if ev:
		sir = Crypto.new().generate_random_bytes(32).hex_encode()
		var ok := await f.yaz(yol+"ticket",sir)
		if n!=oturum:
			return
		if not ok:
			menu(f.hata)
			return
	else:
		while n==oturum and Time.get_ticks_msec()<son:
			var bilet := await f.istek(yol+"ticket")
			if n!=oturum:
				return
			if not bilet.ok:
				break
			if bilet.data is String:
				sir = bilet.data
				break
			await get_tree().create_timer(0.6).timeout
	if n!=oturum:
		return
	if sir=="":
		menu("Katılım onaylanmadı.")
		return
	l.bilgi.text = "İki cihaz doğrudan bağlanıyor…"
	var direk := false
	if not (OS.has_feature("editor") and OS.get_cmdline_user_args().has("--aktar-dene")):
		direk = await dogrudan(n,yol)
	if n!=oturum:
		return
	aktarim = not direk
	if aktarim:
		l.bilgi.text = "Doğrudan bağlantı kurulamadı. Cloudflare deneniyor…"
		if not await aktar(n,Time.get_ticks_msec()+18000):
			if n==oturum:
				menu("Aktarım kurulamadı. Ağı veya oda kodunu kontrol et.")
			return
	if n!=oturum:
		return
	l.sifre = sir
	l.uzak = true
	l.tunel = false
	tur = 0
	zorluk = Ayar.zorluk
	f.son_esler[rakip] = int(Time.get_unix_time_from_system())
	if f.son_esler.size()>12:
		var ilk:String = f.son_esler.keys()[0]
		for k in f.son_esler:
			if f.son_esler[k]<f.son_esler[ilk]:
				ilk = k
		f.son_esler.erase(ilk)
	f.sakla()
	hazirlik(false)

func dogrudan(n:int,yol:String) -> bool:
	if OS.has_feature("android") and not OS.has_feature("64"):
		return false
	var es := Es.new()
	kanal = es
	if not es.kur(ev,f.test):
		return false
	var son := Time.get_ticks_msec()+12000
	var yollandi := false
	var alindi := false
	while n==oturum and Time.get_ticks_msec()<son and not es.hata:
		if not yollandi and es.hazir():
			var ok := await f.yaz(yol+("offer" if ev else "answer"),es.tanim())
			if n!=oturum or not ok:
				return false
			yollandi = true
		if not alindi and (not ev or yollandi):
			var r := await f.istek(yol+("answer" if ev else "offer"))
			if n!=oturum or not r.ok:
				return false
			if r.data is String:
				if not es.al(r.data):
					return false
				alindi = true
			else:
				await get_tree().create_timer(0.5).timeout
				continue
		if alindi and yollandi and es.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			return true
		await get_tree().process_frame
	return false

# `cabuk`: sunucuya iki kez ulaşılamazsa bırakır (kurtarma başka yolu dener); eşi beklerken bırakmaz.
func aktar(n:int,son:int,cabuk:=false) -> bool:
	if f.test and not OS.get_cmdline_user_args().has("--sunucu-adres"):
		return false
	var red := 0
	while oturum==n and Time.get_ticks_msec()<son and not (cabuk and red>1):
		if kanal:
			kanal.close()
		if await f.oturum() and oturum==n:
			var w := Aktar.new()
			kanal = w
			red += 1
			if w.kur(ev,oda,f.token):
				while n==oturum and Time.get_ticks_msec()<son:
					w.poll()
					if w.hazir and not w.hata:
						return true
					if w.ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
						red = 0
					if w.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
						break
					await get_tree().process_frame
		elif oturum!=n or not cabuk:
			return false
		else:
			red += 1
		await get_tree().create_timer(1.0).timeout
	return false

func hazirlik(kazandi:bool) -> void:
	l.durum = "bulut"
	l.panel.show()
	l.ayril.hide()
	l.ekran.dokunmatik.hide()
	l.ana.process_mode = Node.PROCESS_MODE_DISABLED
	kazanildi = kazandi
	ekip = true
	if OS.has_feature("editor"):
		print("READY ROOM ",ev," relay ",aktarim)
	kanal.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	hazirim = false
	diger_hazir = false
	diger_ad = ""
	son_girdi = Time.get_ticks_msec()
	ekran("OPERASYON ODASI   /   "+oda+("   •   GÖREV TAMAM" if kazandi else ""))
	hazir_etiket = l._yazi("",Rect2(26,110,808,42),20)
	bilgi_etiket = l._yazi("",Rect2(26,159,808,42),18,l.ALTIN)
	l._dugme(l._ad(),Rect2(26,217,260,53),kisi).name = "Kisi"
	if ev:
		l._dugme("BÖLÜM ›",Rect2(298,217,248,53),bolum_sec)
		l._dugme("ZORLUK ›",Rect2(558,217,272,53),zor_sec)
		l._dugme("TEKRAR OYNA" if tur>0 else "GÖREVİ BAŞLAT",Rect2(295,294,255,58),baslat,true).name = "Basla"
		if kazandi and l.bolum<Hikaye.SON:
			l._dugme("SONRAKİ BÖLÜM",Rect2(561,294,268,58),ileri)
	l._dugme("HAZIRIM",Rect2(26,294,257,58),hazir_degistir,true).name = "Hazir"
	l.bilgi.text = ("Cloudflare • " if aktarim else "P2P • ")+"İki oyuncu da hazır olduğunda ev sahibi başlatır."
	otomatik = OS.has_feature("editor") and OS.get_cmdline_user_args().has("--lan-dene")
	if otomatik:
		hazirim = true
		var a := OS.get_cmdline_user_args()
		if ev:
			var yol := a[a.find("--lan-dene")+2]
			oda_cek(yol)
	duyur()

func ileri() -> void:
	if kazanildi and l.bolum<Hikaye.SON and not Satin.kilitli(l.bolum+1):
		l.bolum += 1
		kazanildi = false
		l.panel.get_node("Basla").text = "DEVAM ET"
		hazirim = false
		diger_hazir = false
		duyur()
	else:
		l.bilgi.text = "Sonraki bölüm kilitli."

func bolum_sec() -> void:
	var yeni:int = l.bolum+1
	l.bolum = yeni if yeni<=mini(Ayar.acik_bolum,Hikaye.SON) and not Satin.kilitli(yeni) else 1
	kazanildi = false
	hazirim = false
	diger_hazir = false
	duyur()

func zor_sec() -> void:
	zorluk = (zorluk+1)%3
	hazirim = false
	diger_hazir = false
	duyur()

func kisi() -> void:
	l._degistir()
	hazirim = false
	duyur()

func hazir_degistir() -> void:
	hazirim = not hazirim
	duyur()

func duyur() -> void:
	if not ekip or not kanal:
		return
	son_bildirim = Time.get_ticks_msec()
	kanal.put_packet(JSON.stringify([f.ad,l.secili,hazirim,l.bolum,zorluk]).to_utf8_buffer())
	goster()

func goster() -> void:
	hazir_etiket.text = f.ad+("   ✓" if hazirim else "   …")+"       /       "+diger_ad+("   ✓" if diger_hazir else "   …")
	bilgi_etiket.text = "BÖLÜM %d     •     %s     •     EŞ   %s"%[l.bolum,Ayar.ADLAR[zorluk],l.TIPLER[diger_kisi].to_upper()]
	l.panel.get_node("Hazir").text = "HAZIR  ✓" if hazirim else "HAZIRIM"

func ekip_adim(an:int) -> void:
	if an-son_girdi>12000 or kanal.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
		iptal()
		menu("Oda bağlantısı kesildi.")
		return
	if an-son_bildirim>900:
		duyur()
	for i in mini(40,kanal.get_available_packet_count()):
		var p:PackedByteArray = kanal.get_packet()
		if p.size()>180 or p.is_empty():
			continue
		if p[0]==66 and not ev and hazirim:
			oyuna()
			return
		if p[0]!=91:
			continue
		var j := JSON.new()
		if j.parse(p.get_string_from_utf8())!=OK or not j.data is Array or j.data.size()!=5:
			continue
		var d:Array = j.data
		if not d[0] is String or not d[1] is float or not d[2] is bool or not d[3] is float or not d[4] is float:
			continue
		son_girdi = an
		diger_ad = AdSuz.goster(d[0])
		diger_kisi = clampi(int(d[1]),0,2)
		var ayni:bool = l.bolum==int(d[3]) and zorluk==int(d[4])
		if not ev and not ayni:
			l.bolum = clampi(int(d[3]),1,Hikaye.SON)
			zorluk = clampi(int(d[4]),0,2)
			hazirim = otomatik
			duyur()
		diger_hazir = d[2] and (ayni or not ev)
		goster()
	if otomatik and ev and hazirim and diger_hazir:
		baslat()

func baslat() -> void:
	if not hazirim or not diger_hazir:
		l.bilgi.text = "İki oyuncunun da HAZIRIM düğmesine dokunması gerekiyor."
		return
	kanal.put_packet("B".to_ascii_buffer())
	oyuna()

func oyuna() -> void:
	if OS.has_feature("editor"):
		print("START ",ev)
	tur += 1
	ekip = false
	l.ag = kanal
	kanal = null
	l.durum = "bekle" if ev else "baglan"
	l.istem = Crypto.new().generate_random_bytes(16).hex_encode()
	l.sure = Time.get_ticks_msec()+10000
	if ev:
		l._baglandi(2)

# Kopan oyunu sürdürür. İki taraf aktarma sunucusunda bir iki saniyede buluşur; sunucuya ulaşılamıyorsa doğrudan bağlantı
# yeni tanımlarla (rooms/<oda>/yeni) baştan kurulur. Oyuncu çıkana ya da tek başına sürene kadar denenir.
func kurtar(n:int) -> void:
	while n==oturum and l.donuyor:
		aktarim = await aktar(n,Time.get_ticks_msec()+60000,true)
		if n!=oturum:
			return
		if not aktarim and not await yeniden(n):
			continue
		if n!=oturum:
			return
		l.ag = kanal
		kanal = null
		l.devam_et()
		return

var yeni_no := 0.0

func yeniden(n:int) -> bool:
	if OS.has_feature("android") and not OS.has_feature("64"):
		await get_tree().create_timer(1.0).timeout
		return false
	var es := Es.new()
	var son := Time.get_ticks_msec()+20000
	var bakis := 0
	var yol := "rooms/"+oda+"/yeni"
	if not es.kur(ev,f.test):
		await get_tree().create_timer(1.0).timeout
		return false
	kanal = es
	var no := float(Crypto.new().generate_random_bytes(4).decode_u32(0)) if ev else 0.0
	var yollandi := false
	var alindi := false
	while n==oturum and Time.get_ticks_msec()<son and not es.hata:
		if not yollandi and es.hazir() and (ev or alindi):
			if not (await f.yaz(yol,{"no":no,"offer":es.tanim()}) if ev else await f.yaz(yol+"/answer",es.tanim())) or n!=oturum:
				break
			yollandi = true
			yeni_no = no
		if not alindi and (yollandi or not ev):
			var cevap := await f.istek(yol)
			if n!=oturum or not cevap.ok:      # internet yok: önce aktarma yeniden denensin
				break
			var v = cevap.data
			if v is Dictionary and (v.get("no")==no and v.has("answer") if ev else v.get("no",yeni_no)!=yeni_no and not v.has("answer")):
				no = v.no
				if not es.al(v.answer if ev else v.offer):
					break
				alindi = true
			else:
				await get_tree().create_timer(0.5).timeout
		if alindi and yollandi and es.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			return true
		if not ev and yollandi and Time.get_ticks_msec()>bakis:
			bakis = Time.get_ticks_msec()+1500
			if await f.oku(yol+"/no")!=no:       # ev sahibi yeni tanım yazdı, eskisini bekleme
				break
		es.poll()
		await get_tree().process_frame
	es.close()
	if n==oturum:
		await get_tree().create_timer(0.5).timeout
	return false

func oda_cek(yol:String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(yol.path_join("hazir.png"))
