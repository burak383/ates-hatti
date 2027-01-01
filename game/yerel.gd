extends CanvasLayer
# Yerel iki oyunculu tek görev. Ağdan nesne, kaynak veya RPC alınmaz.
const PORT := 38721
const BUL := 38722
const SURUM := "AH1285"
const TIPLER := ["komando","hayalet","muhendis","kizil"]
const BOY := Vector2(858,442)
const TURKUAZ := Color("5ce7ce")
const ALTIN := Color("ffca5e")
const SOLUK := Color("afc4df")
var ekran
var ana
var acik := false
var cevrimdisi := false      # çevrimiçi oturum açılamadı: ilk sayfa yerel ağ
var durum := "kapali"
var panel := Control.new()
var kok := Control.new()
var ayril:Button
var secili := 0
var bolum := 1
var isim:LineEdit
var parola:LineEdit
var adres:LineEdit
var bilgi:Label
var liste:VBoxContainer
var oda := ""
var sifre := ""
var kod := false
var ip := ""
var odalar := {}
var ag
var lobi = preload("res://game/lobi830.gd").new()
var duyuru:PacketPeerUDP
var son_ilan := 0
var sure := 0
var son := 0
var misafir := 0
var bekleyen := {}
var engel := {}
var meydan := ""
var istem := ""
var tuslar := 0
var nisan := Vector2.ZERO
var sanal := Girdi.new()
var eski := []
var uzak := false
var tunel := false
var anahtar := PackedByteArray()
var sira := 0
var kabul := 0
var hiz_sira := 0
var hiz_kabul := 0
var tampon := []
var donuyor := false
var yetis := false            # kopmadan sonra konuk geride kalan adımları bitirsin
var yalniz := -1              # eşi dönmeyince tek başına süren oyuncunun sırası
var lan_sonraki := 0
var kayit = preload("res://game/kayit_sayfasi.gd").new()      # 12.47: AYARLAR > KAYIT
var promo = preload("res://game/promo_sayfasi.gd").new()      # 12.82: ana menü > PROMO KOD
var kopma = preload("res://game/kopma.gd").new()
var mesaj                      # game/hazir_mesaj.gd, görev sürerken
var kapi:FizikKapisi
var son_ping := 0
var ping := 0
var sapma := 0
var kayip := 0
var olcumler := []
var beklenen_ping := 0
var kalite := Label.new()
var gecis := Vector2.ZERO
var gecis2 := Vector2.ZERO
var son_tahmin := 0
var son_komut := 0
var son_paket := 0
var onceki_ag := ""
var ag_kontrol := 0
var bitis_bekle := false
var ilk_dolum := true
var bir := 0
var kuyruk:Array[PackedByteArray] = []
var onay := -1
var eski_ayar := {}
var eski_magaza := false
var toplam_bayt := 0
var gecikme := 0
var beklet := []
var duzeltme := 0
const KURALLAR := ["zorluk","hedefleme","mermi_hizi","yardim","asagi_zipla_atil","otomatik_ates","donma","tek_vurus","isi_sistemi","seri_kosu","hedef_ates"]
var giden := 0
var gelen := 0
var no := 0

var son_girdi := -1
var son_gonder := 0
var son_hedef := Vector2.ZERO
var onceki_girdi := 0
var ayril_an := 0



func _ready() -> void:
	layer = 80
	add_child(lobi)
	add_child(kayit)
	add_child(promo)
	add_child(kok)
	kok.size = BOY
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.theme = Theme.new()
	kok.theme.default_font = Yazi.HD_FONT
	kok.add_child(panel)
	panel.size = BOY
	panel.hide()
	ayril = _dugme("AĞ   ×",Rect2(384,40,90,30),geri,false,kok)
	ayril.add_theme_font_size_override("font_size",15)
	ayril.hide()
	kok.add_child(kalite)
	kalite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kalite.position = Vector2(482,44)
	kalite.add_theme_font_size_override("font_size",14)
	kalite.add_theme_color_override("font_outline_color",Color.BLACK)
	kalite.add_theme_constant_override("outline_size",4)
	kalite.hide()
	kok.add_child(kopma)
	kopma.kur(self)
	process_physics_priority = -1000
	get_viewport().size_changed.connect(_olcek)
	_olcek()
	set_process(false)

func _olcek() -> void:
	var alan := Ekran.guvenli_alan(get_viewport().get_visible_rect().size)
	var k := minf(alan.size.x/BOY.x,alan.size.y/BOY.y)
	kok.scale = Vector2.ONE*k
	kok.position = alan.get_center()-BOY*k*0.5

func evde() -> bool:
	return durum=="ev"

func konuk() -> bool:
	return durum=="konuk"

# Bu cihazın oyuncusu 2. sırada mı (konuk ya da ev sahibi dönmeyince tek başına süren konuk).
func ikinci() -> bool:
	return konuk() or yalniz==1

func _benim_tuslar() -> int:
	return 0 if is_instance_valid(mesaj) and mesaj.acik else ana._oyuncu_tuslari(0)

func _stil(renk:Color,hat:Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = renk
	s.border_color = hat
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	return s

func _yer(c:Control,r:Rect2,ust=null) -> void:
	(ust if ust else panel).add_child(c)
	c.position = r.position
	c.size = r.size

func _yazi(txt:String,r:Rect2,boy:=19,c:=Color.WHITE,ust=null) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size",boy)
	l.add_theme_color_override("font_color",c)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	_yer(l,r,ust)
	return l

func _dugme(txt:String,r:Rect2,fn:Callable,vurgu:=false,ust=null) -> Button:
	var b := Button.new()
	b.text = txt
	b.clip_text = true
	b.custom_minimum_size.y = r.size.y
	b.add_theme_font_size_override("font_size",19)
	var levha := "secili" if vurgu else "yarim"
	b.add_theme_stylebox_override("normal",LevhaStil.yap(levha))
	for stil in ["hover","pressed"]:
		b.add_theme_stylebox_override(stil,LevhaStil.yap(levha,Color(1.45,1.4,1.3)))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	b.add_theme_color_override("font_color",Color("fff1cf") if vurgu else Color("dfe6f2"))
	b.add_theme_color_override("font_outline_color",Color("0a0f1acc"))
	b.add_theme_constant_override("outline_size",3)
	b.pressed.connect(fn)
	_yer(b,r,ust)
	return b

func _alan(ipucu:String,r:Rect2,sinir:int) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = ipucu
	l.max_length = sinir
	l.add_theme_font_size_override("font_size",18)
	l.add_theme_stylebox_override("normal",_stil(Color("091322"),Color("47617e")))
	l.add_theme_stylebox_override("focus",_stil(Color("101d30"),TURKUAZ))
	_yer(l,r)
	return l

func _temizle(baslik:="ATEŞ HATTI    /    AĞ OYUNU") -> void:
	Dil.denetimler()
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	var taban := Panel.new()
	taban.add_theme_stylebox_override("panel",_stil(Color("060c17"),Color("060c17")))
	_yer(taban,Rect2(Vector2.ZERO,BOY))
	var cerceve := Panel.new()
	cerceve.add_theme_stylebox_override("panel",LevhaStil.yap("kutu"))
	_yer(cerceve,Rect2(8,50,BOY.x-16,338))
	_yazi(baslik,Rect2(26,10,600,40),24,ALTIN)
	_dugme("GERİ",Rect2(720,10,112,42),geri)
	bilgi = _yazi("",Rect2(25,390,810,43),16,SOLUK)

func _sayfa(notum:="") -> void:
	durum = "liste"
	uzak = false
	tunel = false
	_temizle()
	if cevrimdisi:
		_dugme("ÇEVRİMİÇİ",Rect2(488,8,210,44),lobi.ac,true)
	_yazi("01   ODA KUR",Rect2(26,60,325,32),19,TURKUAZ)
	isim = _alan("Oda adı",Rect2(26,100,345,46),18)
	isim.text = "Tim "+str(_kod()).right(3)
	parola = _alan("Boş bırak → otomatik kod",Rect2(26,155,345,46),32)
	parola.secret = true
	_dugme("BÖLÜM  %d  ›"%bolum,Rect2(26,213,161,50),_sonraki).name = "Bolum"
	_dugme("ODA AÇ",Rect2(197,213,174,50),_kur,true)
	_yazi("KARAKTERİN",Rect2(26,275,335,30),15,SOLUK)
	_dugme(_ad(),Rect2(26,311,345,47),_degistir).name = "Kisi"
	_yazi("02   ODALAR",Rect2(402,60,360,32),19,TURKUAZ)
	var kay := ScrollContainer.new()
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_yer(kay,Rect2(402,100,430,104))
	liste = VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kay.add_child(liste)
	adres = _alan("Oda seç veya özel ağ IP’si gir",Rect2(402,213,430,49),64)
	_dugme("DAVET YAPIŞTIR",Rect2(402,273,211,49),_yapistir)
	_dugme("KATIL   ›",Rect2(623,273,209,49),_sec,true)
	_dugme("DOĞRUDAN IP",Rect2(402,330,211,45),_internet)
	_dugme("VPN İLE ODA",Rect2(623,330,209,45),_vpn,true)
	bilgi.text = notum if notum!="" else "Aynı WI-FI'daki odalar burada görünür."
	odalar.clear()
	_listele()
	duyuru = PacketPeerUDP.new()
	if duyuru.bind(BUL,"0.0.0.0")!=OK:
		bilgi.text = "Otomatik arama kapalı. IP veya davet kullan."
		duyuru = null

func _sonraki() -> void:
	var n := bolum+1
	if n>mini(Hikaye.SON,Ayar.acik_bolum) or Satin.kilitli(n):
		n = 1
	bolum = n
	panel.get_node("Bolum").text = "BÖLÜM  %d  ›"%bolum
	bilgi.text = "Hikâyede açtığın bölümleri burada seçebilirsin."

func _ad() -> String:
	return "‹    "+Dil.cevir(str(Gorunum.bul(TIPLER[secili]).ad))+"    ›"

func _degistir() -> void:
	secili = (secili+1)%TIPLER.size()
	while not Gorunum.acik_mi(TIPLER[secili]):
		secili = (secili+1)%TIPLER.size()
	panel.get_node("Kisi").text = _ad()

func _kod() -> String:
	return "%06d"%(Crypto.new().generate_random_bytes(4).decode_u32(0)%1000000)

func ac(arkadaslar:=false) -> void:
	lobi.lobide = not arkadaslar
	if acik:
		return
	acik = true
	set_process(true)
	ana.process_mode = Node.PROCESS_MODE_DISABLED
	ekran.dokunmatik._hepsini_birak()
	ekran.dokunmatik.hide()
	panel.show()
	secili = maxi(0,TIPLER.find(Gorunum.secili(1)))
	_olcek()
	lobi.ac()

## Çevrimiçi ana sayfadan AYNI WI-FI; internet yoksa ilk sayfa budur.
func yerel_ag() -> void:
	_kapat()
	_sayfa()

static func ozel(a:String) -> bool:
	if not a.is_valid_ip_address() or a.contains(":"):
		return false
	var p := a.split(".")
	return p.size()==4 and (p[0]=="10" or (p[0]=="192" and p[1]=="168") or (p[0]=="172" and int(p[1]) in range(16,32)) or (p[0]=="100" and int(p[1]) in range(64,128)) or (a=="127.0.0.1" and OS.has_feature("editor")))

func _adresler() -> Array:
	var ipler := []
	for a in IP.get_local_addresses():
		if ozel(a) and a!="127.0.0.1":
			ipler.append(a)
	if OS.has_feature("editor"):
		ipler.append("127.0.0.1")
	return ipler

static func genel(a:String) -> bool:
	if not a.is_valid_ip_address() or a.contains(":") or ozel(a):
		return false
	var u := a.split(".")
	if u.size()!=4:
		return false
	for v in u:
		if str(int(v))!=v:
			return false
	return int(u[0]) in range(1,224) and u[0]!="127" and not a.begins_with("169.254.") and not a.begins_with("198.18.") and not a.begins_with("198.19.")

func _vpn() -> void:
	var ad := isim.text.strip_edges()
	if ad.replace("|","").strip_edges()=="":
		bilgi.text = "Oda adı gir."
		return
	var adaylar := _adresler()
	adaylar.erase("127.0.0.1")
	var oneri := ""
	for ag_bilgi in IP.get_local_interfaces():
		var etiket := (str(ag_bilgi.name)+" "+str(ag_bilgi.friendly)).to_lower()
		if not ("tailscale" in etiket or "wireguard" in etiket or etiket.begins_with("tun") or etiket.begins_with("utun") or etiket.begins_with("wg")):
			continue
		for a in ag_bilgi.addresses:
			if adaylar.has(a):
				oneri = a
				break
		if oneri!="":
			break
	_kapat()
	durum = "vpn"
	_temizle()
	_yazi("ŞEHİRLER ARASI   /   VPN",Rect2(40,65,780,44),23,TURKUAZ)
	_yazi("Önce iki cihazı aynı özel ağa bağlayın. Örn. Tailscale veya WireGuard.",Rect2(40,116,780,35),17)
	_yazi("VPN uygulamasındaki kendi IPv4 adresini kontrol et.",Rect2(40,154,780,35),17)
	adres = _alan("VPN adresin",Rect2(40,202,440,52),15)
	adres.text = oneri
	var sec := OptionButton.new()
	sec.add_theme_font_size_override("font_size",18)
	sec.add_item("Cihaz adresleri")
	for a in adaylar:
		sec.add_item(a)
	sec.item_selected.connect(func(i):
		if i>0:
			adres.text = adaylar[i-1])
	_yer(sec,Rect2(490,202,320,52))
	_dugme("VPN DAVETİ OLUŞTUR",Rect2(40,272,770,54),func():
		if not ozel(adres.text.strip_edges()):
			bilgi.text = "VPN uygulamasındaki özel IPv4 adresini kullan."
			return
		tunel = true
		uzak = true
		_kur(ad),true)
	bilgi.text = "Davet adresi ve anahtarı içerir. VPN bağlantısını oyun kurmaz."

func _internet() -> void:
	var ad := isim.text.strip_edges()
	if ad.replace("|","").strip_edges()=="":
		bilgi.text = "Oda adı gir."
		return
	_kapat()
	durum = "uzak"
	_temizle()
	_yazi("ŞEHİRLER ARASI   /   DOĞRUDAN",Rect2(40,65,780,44),23,TURKUAZ)
	_yazi("Ev sahibinin modeminde UDP 38721 bu cihaza yönlendirilmiş olmalı.",Rect2(40,112,780,36),17)
	_yazi("CGNAT varsa erişilebilir arkadaşın oda açsın veya özel VPN kullanın.",Rect2(40,149,780,36),17)
	adres = _alan("Modemin genel IPv4 adresi",Rect2(40,202,770,48),15)
	_dugme("ÖZEL DAVET OLUŞTUR",Rect2(40,271,770,55),func():
		if not genel(adres.text.strip_edges()):
			bilgi.text = "Geçerli bir genel IPv4 adresi gir."
			return
		uzak = true
		_kur(ad),true)
	bilgi.text = "Sadece güvendiğin kişiye gönder. Oyun verisi imzalıdır, şifrelenmez."

func _kur(ad:="") -> void:
	if bolum>Ayar.acik_bolum or Satin.kilitli(bolum):
		bilgi.text = "Önce bu bölümü açmalısın."
		return
	oda = (ad if uzak else isim.text).strip_edges().replace("|","").strip_edges()
	sifre = "" if uzak else parola.text.strip_edges()
	kod = sifre==""
	if oda=="" or (not kod and sifre.length()<6):
		bilgi.text = "Oda adı gerekli. Şifre en az 6 karakter olmalı veya boş bırakılmalı."
		return
	if kod:
		sifre = Crypto.new().generate_random_bytes(16).hex_encode() if uzak else _kod()
	var ipler := [adres.text.strip_edges()] if uzak else _adresler()
	if ipler.is_empty():
		bilgi.text = "Yerel IPv4 bulunamadı. Wi-Fi bağlantını kontrol et."
		return
	ip = ipler[0]
	_kapat()
	ag = ENetMultiplayerPeer.new()
	ag.set_bind_ip("0.0.0.0")
	if ag.create_server(PORT,8,3)!=OK:
		ag = null
		_sayfa("Oda açılamadı. Ağ iznini ve bağlantıyı kontrol et.")
		return
	ag.peer_connected.connect(_baglandi)
	ag.peer_disconnected.connect(_koptu)
	durum = "bekle"
	if not uzak:
		duyuru = PacketPeerUDP.new()
		duyuru.set_broadcast_enabled(true)
		duyuru.set_dest_address("255.255.255.255",BUL)
	_temizle()
	_yazi(oda+"    •    1 / 2",Rect2(30,62,770,45),26,TURKUAZ)
	_yazi("ÖZEL DAVET" if uzak else "ODA KODU" if kod else "ÖZEL ŞİFRE",Rect2(30,116,390,30),18,SOLUK)
	_yazi(sifre if kod and not uzak else "••••••",Rect2(30,148,410,73),46,ALTIN)
	_yazi("BAĞLANTI ADRESİ",Rect2(440,116,370,30),18,SOLUK)
	var sec := OptionButton.new()
	sec.add_theme_font_size_override("font_size",21)
	for a in ipler:
		sec.add_item(a)
	sec.item_selected.connect(func(i): ip = ipler[i])
	_yer(sec,Rect2(440,158,380,51))
	_dugme("DAVET KOPYALA",Rect2(30,241,790,56),_kopyala,true)
	_yazi("2. oyuncu doğrulanınca görev başlar.   •   "+_ad(),Rect2(30,318,790,38),18)
	bilgi.text = "Kod davete eklenir. Yalnızca arkadaşınla paylaş." if kod else "Şifre davete eklenmez. Arkadaşına ayrı ilet."

func davet() -> String:
	return SURUM+("V" if tunel else "")+"|"+ip+"|"+(sifre if kod else "")

func _kopyala() -> void:
	DisplayServer.clipboard_set(davet())
	bilgi.text = "Davet kopyalandı. Arkadaşına mesajla gönderebilirsin."

func _yapistir() -> void:
	davet_oku(DisplayServer.clipboard_get())

func davet_oku(txt:String) -> void:
	var veri := txt.strip_edges().split("|")
	if veri.size()!=3 or veri[0] not in [SURUM,SURUM+"V"]:
		bilgi.text = "Davet geçersiz. Oda sahibinden yeni bir davet iste."
		return
	var vpn := veri[0]==SURUM+"V"
	var ozel_davet := vpn or genel(veri[1])
	if ozel_davet:
		if (vpn and not ozel(veri[1])) or veri[2].length()!=32 or not veri[2].is_valid_hex_number():
			bilgi.text = "Özel davet geçersiz."
			return
	elif not ozel(veri[1]) or (veri[2]!="" and (veri[2].length()!=6 or not veri[2].is_valid_int())):
		bilgi.text = "Davet geçersiz. Oda sahibinden yeni bir davet iste."
		return
	tunel = vpn
	uzak = ozel_davet
	adres.text = veri[1]
	_sec()
	if durum=="sor":
		parola.text = veri[2]

func _sec() -> void:
	ip = adres.text.strip_edges()
	if not (genel(ip) if uzak and not tunel else ozel(ip)):
		bilgi.text = "Listeden oda seç veya özel IPv4 adresini gir."
		return
	_kapat()
	durum = "sor"
	_temizle()
	_yazi("KATIL    /    "+ip,Rect2(55,86,740,45),24,TURKUAZ)
	parola = _alan("Oda kodu veya şifre",Rect2(55,161,740,55),32)
	parola.secret = true
	_dugme("GÖREVE KATIL",Rect2(55,239,740,57),_baglan,true)
	bilgi.text = "Davetle gelen kod otomatik doldurulur."

func _baglan() -> void:
	if durum!="sor":
		return
	sifre = parola.text.strip_edges()
	if sifre.length()<6 or (uzak and sifre.length()!=32):
		bilgi.text = "Kod veya şifre en az 6 karakter olmalı."
		return
	ag = ENetMultiplayerPeer.new()
	if ag.create_client(ip,PORT,3)!=OK:
		ag = null
		bilgi.text = "Bağlantı açılamadı."
		return
	durum = "baglan"
	istem = Crypto.new().generate_random_bytes(16).hex_encode()
	sure = Time.get_ticks_msec()+9000
	bilgi.text = "Oda doğrulanıyor…"

func _listele() -> void:
	for c in liste.get_children():
		liste.remove_child(c)
		c.queue_free()
	if odalar.is_empty():
		var l := Label.new()
		l.text = "Wi-Fi odaları aranıyor…"
		l.add_theme_color_override("font_color",SOLUK)
		liste.add_child(l)
	for a in odalar:
		var metin := str(odalar[a][0])+"   •   "+str(odalar[a][1])+"/2   "+str(a)
		var b := _dugme(metin,Rect2(0,0,410,46),_oda_sec.bind(a),false,liste)
		b.add_theme_font_size_override("font_size",16)
		b.disabled = odalar[a][1]=="2"

func _oda_sec(a:String) -> void:
	adres.text = a
	_sec()

func _bul(an:int) -> void:
	if not duyuru:
		return
	if durum=="liste":
		var fark := false
		for i in mini(24,duyuru.get_available_packet_count()):
			var veri := duyuru.get_packet()
			var a := duyuru.get_packet_ip()
			if not ozel(a) or veri.size()>120 or (not odalar.has(a) and odalar.size()>=32):
				continue
			var x := veri.get_string_from_utf8().split("|")
			if x.size()==3 and x[0]==SURUM and x[1].length()<=18 and x[2] in ["1","2"]:
				if not odalar.has(a) or odalar[a][0]!=x[1] or odalar[a][1]!=x[2]:
					fark = true
				odalar[a] = [x[1],x[2],an]
		for a in odalar.keys():
			if an-odalar[a][2]>3600:
				odalar.erase(a)
				fark = true
		if fark:
			_listele()
	elif an-son_ilan>950:
		son_ilan = an
		duyuru.put_packet((SURUM+"|"+oda+"|"+("2" if evde() else "1")).to_utf8_buffer())
func _yolla(id:int, veri:PackedByteArray, hizli:=false) -> void:
	if not ag or ag.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if not anahtar.is_empty():
		if hizli:
			hiz_sira += 1
		else:
			sira += 1
		var bas := PackedByteArray()
		bas.resize(5)
		bas[0] = (1 if evde() else 2)+(2 if hizli else 0)
		bas.encode_u32(1,hiz_sira if hizli else sira)
		veri = bas + veri
		veri.append_array(Crypto.new().hmac_digest(HashingContext.HASH_SHA256,anahtar,veri).slice(0,16))
		toplam_bayt += veri.size()
	ag.set_target_peer(id)
	ag.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE if hizli else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	ag.put_packet(veri)

func _baglandi(id:int) -> void:
	if not ag:
		return
	if evde() and donuyor:          # yerel ağda kopan konuk dönüyor olabilir: ilk paketinin imzası denetlenir
		bekleyen[id] = ["",Time.get_ticks_msec()+4000,""]
		return
	var a:String = ag.get_peer(id).get_remote_address().trim_prefix("::ffff:") if ag is ENetMultiplayerPeer else "rtc"
	var an := Time.get_ticks_msec()
	if durum!="bekle" or ((not uzak or tunel) and not ozel(a)) or engel.get(a,0)>an:
		ag.disconnect_peer(id)
		return
	var tek := Crypto.new().generate_random_bytes(16).hex_encode()
	bekleyen[id] = [tek,an+6000,a]
	_yolla(id,("S|"+SURUM+"|"+tek).to_utf8_buffer())

func _koptu(id:int) -> void:
	bekleyen.erase(id)
	if evde() and id==misafir:
		ag_koptu()

func _imza(etiket:String,tek:String,ikinci:String,kisi:int) -> String:
	var metin := SURUM+"|"+etiket+"|"+tek+"|"+ikinci+"|"+str(kisi)
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256,sifre.to_utf8_buffer(),metin.to_utf8_buffer()).hex_encode()

# Oturum anahtarıyla imzalı paketin içeriği; yönü, imzası ya da sırası tutmazsa boş.
func _dogrula(p:PackedByteArray) -> PackedByteArray:
	if p.size()<22 or p.size()>1400 or p[0] not in ([1,3] if konuk() else [2,4]):
		return PackedByteArray()
	var ham := p.slice(0,p.size()-16)
	var crypto := Crypto.new()
	if not crypto.constant_time_compare(p.slice(p.size()-16),crypto.hmac_digest(HashingContext.HASH_SHA256,anahtar,ham).slice(0,16)):
		return PackedByteArray()
	if p[0]>2:
		if p.decode_u32(1)<=hiz_kabul:
			return PackedByteArray()
		hiz_kabul = p.decode_u32(1)
	else:
		if p.decode_u32(1)<=kabul:
			return PackedByteArray()
		kabul = p.decode_u32(1)
	return ham.slice(5)

func _paket(id:int,p:PackedByteArray,an:int) -> void:
	if p.is_empty():
		return
	if evde() or konuk():
		p = _dogrula(p) if id==(1 if konuk() else misafir) else PackedByteArray()
		if p.is_empty():
			return
		if p.size()==2 and p[0]==77:
			if is_instance_valid(mesaj):
				mesaj.goster(0 if konuk() else 1,p[1])
			return
		if p[0]==79 and p.size()<=32:
			Gorunum.ag_al(0 if konuk() else 1,p.slice(1))
			return
		if p.size()==5 and p[0]==80:
			p[0] = 81
			_yolla(id,p,true)
			return
		if p.size()==5 and p[0]==81:
			if beklenen_ping==p.decode_u32(1):
				var dt := clampi(an-beklenen_ping,1,3000)
				sapma = roundi(lerpf(sapma,abs(dt-ping),0.25)) if ping>0 else 0
				ping = roundi(lerpf(ping,dt,0.35)) if ping>0 else dt
				beklenen_ping = 0
			return
		if evde() and id==misafir and p.size()==2 and p[0]==86:
			if is_instance_valid(ana.dunya) and ana.dunya.girdiler.size()==2:
				ana.dunya.girdiler[1].dokunus |= 1024
			return
		if evde() and p.size()==5 and p[0]==82:
			_eksik_yolla(p.decode_u32(1))
			return
		if konuk() and p.size()==2 and p[0]==90 and lobi.oda!="":
			sonuc_oda(p[1]==1)
			return
		if konuk() and p[0]==70:
			if p.size()>=21 and (p.size()-21)%12==0 and p.decode_u32(1)==no+1 and kuyruk.size()<90:
				no += 1
				kuyruk.append(p)
				son = an
			return
	if evde() and id==misafir and p.size()==19 and p[0]==73:
		if p.decode_u32(15)<=son_paket:
			return
		son_paket = p.decode_u32(15)
		son = an
		onay = mini(giden,p.decode_u32(11))
		tuslar = p.decode_u16(1)&1023
		nisan = Vector2(p.decode_s16(3),p.decode_s16(5))/32000.0
		nisan = nisan.limit_length()
		var s := p.decode_u32(7)
		if s!=onceki_girdi and ana.dunya and ana.dunya.girdiler.size()>1:
			ana.dunya.girdiler[1].dokunus |= tuslar & 1008
		onceki_girdi = s
		return
	if p.size()>180:
		return
	var x := p.get_string_from_ascii().split("|")
	if durum=="baglan" and id==1:
		if x.size()==3 and x[0]=="S" and x[1]==SURUM and x[2].length()==32:
			meydan = x[2]
			_yolla(1,("G|"+istem+"|"+str(secili)+"|"+_imza("G",meydan,istem,secili)).to_ascii_buffer())
		elif x.size()==5 and x[0]=="K" and meydan!="":
			var ayar := x[2]+"|"+x[3]+"|"+x[4]
			if x[1]!=_imza("K"+ayar,meydan,istem,secili) or int(x[2]) not in range(1,ana.levels.size()+1) or int(x[3]) not in range(TIPLER.size()) or x[4].length()!=KURALLAR.size():
				return
			bolum = int(x[2])
			anahtar = _imza("A",meydan,istem,secili).hex_decode()
			_basla(false,secili,int(x[3]),x[4])
		elif x[0]=="H":
			_hata("Kod veya şifre hatalı. Tekrar dene.")
	elif durum=="bekle" and bekleyen.has(id) and x.size()==4 and x[0]=="G":
		var kayit:Array = bekleyen[id]
		bekleyen.erase(id)
		if kayit[0]=="":
			ag.disconnect_peer(id)
			return
		var kisi := int(x[2])
		if x[1].length()!=32 or kisi<0 or kisi>=TIPLER.size() or x[3]!=_imza("G",kayit[0],x[1],kisi):
			if engel.size()<128:
				engel[kayit[2]] = an+1800
			_yolla(id,"H".to_ascii_buffer())
			_bosalt()
			bekleyen[id] = ["",an+500,kayit[2]]
			return
		misafir = id
		var kural := ""
		for k in KURALLAR:
			kural += str(int(lobi.zorluk if k=="zorluk" and lobi.oda!="" else Ayar.get(k)))
		var veri := str(bolum)+"|"+str(secili)+"|"+kural
		_yolla(id,("K|"+_imza("K"+veri,kayit[0],x[1],kisi)+"|"+veri).to_ascii_buffer())
		anahtar = _imza("A",kayit[0],x[1],kisi).hex_decode()
		ag.refuse_new_connections = true
		_basla(true,kisi,secili,kural)
	elif x[0]=="X" and ((konuk() and id==1) or (evde() and id==misafir)):
		bitir("Görev sona erdi.",false)

# Konuğun son aldığı adımdan sonrakiler.
func _eksik_yolla(basla:int) -> void:
	if basla<=giden and giden-basla<=tampon.size():
		for kare in tampon:
			if kare.decode_u32(1)>basla:
				_yolla(misafir,kare)

func _basla(ev:bool,kisi:int,baskan:int,kural:String) -> void:
	durum = "ev" if ev else "konuk"
	if lobi.oda!="":
		lobi.f.oyunda = true
		lobi.f.nabiz()
	kalite.show()
	kalite.text = "Bağlandı"
	ilk_dolum = true
	tampon.clear()
	son_paket = 0
	son_komut = 0
	olcumler.clear()
	ping = 0
	sapma = 0
	beklenen_ping = 0
	son_ping = 0
	donuyor = false
	yetis = false
	yalniz = -1
	bitis_bekle = false
	onceki_ag = ag_adi()
	gecis = Vector2.ZERO
	gecis2 = Vector2.ZERO
	son = Time.get_ticks_msec()
	onay = -1
	bir = 0
	toplam_bayt = 0
	duzeltme = 0
	son_girdi = -1
	son_gonder = 0
	onceki_girdi = 0
	giden = 0
	gelen = 0
	no = 0
	sanal = Girdi.new()
	panel.hide()
	ayril.show()
	ayril.text = "AĞ   ×"
	ayril_an = 0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	if get_viewport().gui_get_focus_owner():
		get_viewport().gui_release_focus()
	Ses.stop_song()
	ekran.dokunmatik._hepsini_birak()
	ekran.dokunmatik.show()
	eski = Ayar.gorunum.duplicate()
	var kozmetik := Gorunum.ag_paketi()
	Kayit.ag_aktif = true
	Gorunum.ag_al(0 if ev else 1,kozmetik)
	_yolla(misafir if ev else 1,PackedByteArray([79])+kozmetik)
	eski_magaza = Magaza.etkin
	for k in ["ekstra_can_ayar","parcalar","kredi","kredi_islemleri","egitim_bitti"]:
		eski_ayar[k] = Ayar.get(k)
	Ayar.ekstra_can_ayar = 0
	Ayar.parcalar = []
	Ayar.kredi_islemleri = Ayar.kredi_islemleri.duplicate(true)
	for i in KURALLAR.size():
		var k:String = KURALLAR[i]
		eski_ayar[k] = Ayar.get(k)
		if i<4:
			Ayar.set(k,clampi(int(kural[i]),0,2))
		else:
			Ayar.set(k,kural[i]=="1")
	Ayar.gorunum = [TIPLER[baskan],TIPLER[kisi]]
	ana.process_mode = Node.PROCESS_MODE_INHERIT
	ana.oyun_modu = "hikaye"
	ana.carry = {}
	ana.resume = {}
	ana.level_i = bolum-1
	ekran._yerlestir()
	# Dünya fizik adımında kurulur: boşta kurulunca ilk yer, o cihazın kare süresine göre kayıyordu.
	kapi = FizikKapisi.new(ana,_karar)
	add_child(kapi)
	for i in 2:
		await get_tree().physics_frame
	if not evde() and not konuk():
		return
	seed(820+bolum)
	DusenEsya._rng.seed = 820+bolum
	ana._start_level()
	kapi.uygula(false)            # dünya ilk ortak adımla başlar
	son = Time.get_ticks_msec()
	mesaj = preload("res://game/hazir_mesaj.gd").new()
	mesaj.kur(self,ana.dunya)

func _komut(an:int) -> void:
	var b:int = _benim_tuslar() | sanal.dokunus
	var yeni := sanal.dokunus!=0
	sanal.dokunus = 0
	var fark := b!=son_girdi or yeni
	if not fark and an-son_gonder<16:
		return
	if not fark and an-son_gonder<50 and sanal.hedef==son_hedef:
		return
	son_gonder = an
	son_girdi = b
	son_hedef = sanal.hedef
	if yeni:
		onceki_girdi += 1
	var p := PackedByteArray()
	p.resize(19)
	son_komut += 1
	p.encode_u32(15,son_komut)
	p[0] = 73
	p.encode_u16(1,b)
	p.encode_s16(3,roundi(son_hedef.x*32000))
	p.encode_s16(5,roundi(son_hedef.y*32000))
	p.encode_u32(7,onceki_girdi)
	p.encode_u32(11,gelen)
	_yolla(1,p,yeni==false and not fark)

# Her paket tek fizik adımıdır. Her iki uçta aynı giriş, tohum ve kurallar.
# 10 Hz kontrol noktaları oyuncu, düşman ve mermilerin konumunu karşılaştırır.
func _aktorler(d) -> Array:
	var a:Array = d.oyuncular.duplicate()
	for grup in ["dusman","dusman_mermisi","oyuncu_mermisi_1","oyuncu_mermisi_2"]:
		a.append_array(get_tree().get_nodes_in_group(grup))
	return a

func _kimlik(o) -> int:
	var tur:String = o.get_script().resource_path if o.get_script() else o.get_class()
	if o is Dusman:
		tur += o.tur
	return tur.hash() & 65535

func _durum(p:PackedByteArray,d,yaz:bool) -> void:
	var a := _aktorler(d)
	if yaz:
		p.resize(21+12*mini(100,a.size()))
		p.encode_u32(17,d.puan)
	else:
		d.puan = mini(99999999,p.decode_u32(17))
	for i in mini(a.size(),int((p.size()-21)/12.0)):
		var o = a[i]
		if not is_instance_valid(o) or not o is Node2D:
			continue
		var j := 21+i*12
		if yaz:
			p.encode_u16(j,_kimlik(o))
			p.encode_float(j+2,o.global_position.x)
			p.encode_float(j+6,o.global_position.y)
			if i<2 or o is Dusman:
				p[j+10] = clampi(o.can.kalan,0,255)
			if i<2:
				p[j+11] = clampi(o.canlar,0,255)
		elif _kimlik(o)==p.decode_u16(j):
			var v := Vector2(p.decode_float(j+2),p.decode_float(j+6))
			if v.is_finite() and v.abs().x<100000 and v.abs().y<100000 and o.global_position.distance_to(v)>0.25:
				duzeltme += 1
				if i==0:
					gecis = (gecis+o.global_position-v).limit_length(8.0)
				elif i==1:
					gecis2 = (gecis2+o.global_position-v).limit_length(8.0)
				o.global_position = v
			if (i<2 or o is Dusman) and o.can.kalan>0 and p[j+10]>0:
				o.can.kalan = p[j+10]
			if i<2:
				o.canlar = mini(p[j+11],99)

# Ağdan ve yerelden aynı sayı çıksın: nişan iki tarafta da yuvarlanmış hâliyle kullanılır.
func _nisan_coz(p:PackedByteArray,j:int) -> Vector2:
	return (Vector2(p.decode_s16(j),p.decode_s16(j+2))/32000.0).limit_length()

# Bu adım işlenecek mi (FizikKapisi, adım başlamadan sorar): ev sahibi konuğu en çok 24 adım geçer, konuk sırası gelen adımı bekler.
func _karar() -> bool:
	if not (evde() or konuk()) or not is_instance_valid(ana.dunya) or donuyor or bitis_bekle or (not ag and yalniz<0):
		return false
	if yalniz>=0 or ana.dunya.tamam:
		return true
	if evde():
		if not misafir or onay<0 or giden-onay>=(4 if yetis else 24):
			return false
		yetis = false
		return true
	if kuyruk.is_empty():
		ilk_dolum = true
	if ilk_dolum and kuyruk.size()<clampi(1+int(sapma/18.0),1,4):
		return false
	ilk_dolum = false
	return true

func _physics_process(_dt:float) -> void:
	if not (evde() or konuk()) or not is_instance_valid(ana.dunya) or not is_instance_valid(kapi):
		return
	ana.process_mode = Node.PROCESS_MODE_INHERIT if kapi.acik else Node.PROCESS_MODE_DISABLED
	var d = ana.dunya
	if not kapi.acik or d.tamam or d.girdiler.size()!=2:
		return
	var g:Girdi = d.girdiler[0]
	var h:Girdi = d.girdiler[1]
	if yalniz>=0:
		var ben:int = ana._oyuncu_tuslari(0)
		bir = ben if yalniz==0 else 0
		tuslar = ben if yalniz==1 else 0
		if yalniz==1:
			h.dokunus |= sanal.dokunus
			sanal.dokunus = 0
			nisan = sanal.hedef
		giden += 1
	elif evde():
		var veri := PackedByteArray()
		veri.resize(21)
		giden += 1
		veri[0] = 70
		veri.encode_u32(1,giden)
		bir = _benim_tuslar() | g.dokunus
		veri.encode_u16(5,(bir & 1023) | ((g.dokunus & 1008)<<6))
		veri.encode_u16(7,tuslar | ((h.dokunus & 1008)<<6))
		veri.encode_s16(9,roundi(g.hedef.x*32000))
		veri.encode_s16(11,roundi(g.hedef.y*32000))
		veri.encode_s16(13,roundi(nisan.x*32000))
		veri.encode_s16(15,roundi(nisan.y*32000))
		bir = veri.decode_u16(5)&1023
		g.hedef = _nisan_coz(veri,9)
		nisan = _nisan_coz(veri,13)
		if giden%6==1:
			_durum(veri,d,true)
		# Skor 27 bit. İki üst bit eşli oyun paylaşım eylemlerini taşır.
		veri[20] |= (64 if g.dokunus & 1024 else 0) | (128 if h.dokunus & 1024 else 0)
		tampon.append(veri)
		if tampon.size()>96:
			tampon.pop_front()
		_yolla(misafir,veri)
	else:
		var p:PackedByteArray = kuyruk.pop_front()
		gelen += 1
		if p[20]&64:
			g.dokunus |= 1024
		if p[20]&128:
			h.dokunus |= 1024
		p[20] &= 63
		if p.size()>21:
			_durum(p,d,false)
		bir = p.decode_u16(5)&1023
		tuslar = p.decode_u16(7)&1023
		g.dokunus |= (p.decode_u16(5)>>6)&1008
		h.dokunus |= (p.decode_u16(7)>>6)&1008
		g.hedef = _nisan_coz(p,9)
		nisan = _nisan_coz(p,13)
	seed(820000+giden+gelen)

func _process(_dt:float) -> void:
	var an := Time.get_ticks_msec()
	_bul(an)
	if not ag:
		return
	if ag.get_connection_status()!=MultiplayerPeer.CONNECTION_DISCONNECTED:
		ag.poll()
	if donuyor:
		_lan_adim(an)
		return
	if (ag.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED and ag.get_available_packet_count()==0 and beklet.is_empty()) or (durum=="baglan" and an>sure):
		if konuk() or evde():
			ag_koptu()
		else:
			_hata("Bağlanılamadı. IP, şifre ve oda durumunu kontrol et.")
		return
	for i in mini(300,ag.get_available_packet_count()):
		var id:int = ag.get_packet_peer()
		var p:PackedByteArray = ag.get_packet()
		if gecikme>0:
			beklet.append([an+gecikme,id,p])
		else:
			_paket(id,p,an)
		if not ag:
			return
	while not beklet.is_empty() and beklet[0][0]<=an:
		var siradaki:Array = beklet.pop_front()
		_paket(siradaki[1],siradaki[2],an)
		if not ag:
			return
	for a in engel.keys():
		if an>=engel[a]:
			engel.erase(a)
	_bekleyeni_ayikla(an)
	if evde() or konuk():
		if bitis_bekle:
			if an-son>10000:
				bitir("Görev sona erdi.",false)
			return
		# Karşı cihaz bölümü daha açıyor olabilir: ilk pakete kadar uzun bekle.
		if an-son>(20000 if (onay<0 if evde() else no==0) and not yetis else 3300 if lobi.oda!="" else 5000):
			ag_koptu()
			return
		ag_olc(an)
		if donuyor:
			return
		if ayril_an>0 and an>ayril_an:
			ayril.text = "AĞ   ×"
			ayril_an = 0
		if evde():
			if an-son>420:
				tuslar = 0
				nisan = Vector2.ZERO
		else:
			_komut(an)

func _bekleyeni_ayikla(an:int) -> void:
	for id in bekleyen.keys():
		if an>bekleyen[id][1]:
			bekleyen.erase(id)
			ag.disconnect_peer(id)

func _bosalt() -> void:
	if ag is ENetMultiplayerPeer:
		ag.host.flush()
	elif ag:
		ag.poll()

func _kapat() -> void:
	if lobi.f.oyunda:
		lobi.f.oyunda = false
		lobi.f.nabiz()
	lobi.iptal()
	donuyor = false
	kopma.bit()
	kalite.hide()
	if duyuru:
		duyuru.close()
		duyuru = null
	if ag:
		if ag is ENetMultiplayerPeer:
			ag.close()
		else:
			get_tree().create_timer(0.4).timeout.connect(ag.close)
		ag = null
	bekleyen.clear()
	kuyruk.clear()
	beklet.clear()
	anahtar.clear()
	sira = 0
	kabul = 0
	hiz_kabul = 0
	hiz_sira = 0
	meydan = ""
	misafir = 0
	tuslar = 0
	nisan = Vector2.ZERO

func _hata(metin:String) -> void:
	if OS.has_feature("editor"):
		print("NETWORK ",metin)
	var bulutta:bool = lobi.oda!="" and lobi.f.uid!=""
	_kapat()
	if bulutta:
		durum = "bulut"
		lobi.menu(metin)
	else:
		_sayfa(metin)

func bitir(metin:String, bildir:=true,odada:=false) -> void:
	if not evde() and not konuk():
		return
	if bildir and ag and (konuk() or misafir>0):
		_yolla(misafir if evde() else 1,"X".to_ascii_buffer())
		_bosalt()
	ekran.dokunmatik._hepsini_birak()
	yalniz = -1
	var bulutta:bool = lobi.oda!=""
	if odada:
		kalite.hide()
		lobi.kanal = ag
		ag = null
		kuyruk.clear()
		beklet.clear()
		bekleyen.clear()
		anahtar.clear()
		sira = 0
		kabul = 0
		hiz_sira = 0
		hiz_kabul = 0
		misafir = 0
		tuslar = 0
		nisan = Vector2.ZERO
		meydan = ""
		lobi.f.oyunda = false
		lobi.f.nabiz()
	else:
		_kapat()
	durum = "liste"
	ayril.hide()
	Ayar.gorunum = eski
	for k in eski_ayar:
		Ayar.set(k,eski_ayar[k])
	eski_ayar.clear()
	if is_instance_valid(kapi):
		kapi.queue_free()
	ana.process_mode = Node.PROCESS_MODE_INHERIT
	ana._show_title("ana")
	Magaza.etkin = eski_magaza
	Kayit.ag_aktif = false
	Gorunum.ag = [{},{}]
	ekran._yerlestir()
	ana.process_mode = Node.PROCESS_MODE_DISABLED
	ekran.dokunmatik.hide()
	panel.show()
	if odada:
		lobi.hazirlik(metin=="clear")
	elif bulutta:
		durum = "bulut"
		lobi.menu(metin)
	else:
		_sayfa(metin)

func geri() -> void:
	if evde() or konuk():
		if Time.get_ticks_msec()<ayril_an:
			bitir("Odadan ayrıldın.")
		else:
			ayril.text = "ÇIK?"
			ayril_an = Time.get_ticks_msec()+2200
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	var once := durum
	var ilk:bool = lobi.kokte() or lobi.sayfa=="giris"
	_kapat()
	if once=="bulut" and not ilk:
		durum = "bulut"
		lobi.menu()
		return
	if once=="liste" and not cevrimdisi:
		lobi.ac()
		return
	if once not in ["liste","kayit","promo","bulut"]:
		_sayfa()
		return
	panel.hide()
	acik = false
	set_process(false)
	durum = "kapali"
	ana.process_mode = Node.PROCESS_MODE_INHERIT
	ekran.dokunmatik.show()
	ekran.dokunmatik._hepsini_birak()

# Dokunmatikte liste kaydırma (fare öykünmesi kapalı olduğundan elle).
var _kay:ScrollContainer
var _kay_parmak := 0
var _kay_bas := Vector2.ZERO
var _kay_tasi := false

func _kaydirmada(b:Node) -> bool:
	while b!=panel:
		if b is ScrollContainer:
			return true
		b = b.get_parent()
	return false

func _bas_dugme(b:Button) -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	if b is OptionButton:
		b.show_popup()
	else:
		b.pressed.emit()

func girdi(e:InputEvent) -> bool:
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		geri()
		return true
	if e is InputEventScreenTouch and e.pressed:
		var p:Vector2 = e.position
		if ayril.visible and ayril.get_global_rect().has_point(p):
			geri()
			return true
		if kopma.tikla(p):
			return true
		if panel.visible:
			_kay = null
			for s in panel.find_children("*","ScrollContainer",true,false):
				if s.get_global_rect().has_point(p):
					_kay = s
					_kay_parmak = e.index
					_kay_bas = p
			for b in panel.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(p):
					if _kay and _kay.is_ancestor_of(b):      # listede: parmak kalkınca, kaydırmadıysa
						return true
					if _kay==null and _kaydirmada(b):
						continue
					_bas_dugme(b)
					return true
			if _kay:
				return true
			for l in panel.find_children("*","LineEdit",true,false):
				if l.get_global_rect().has_point(p):
					l.grab_focus()
					l.caret_column = l.text.length()
					if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):      # imleç sonda açılmazsa iPhone'da silme tuşu işlemez
						DisplayServer.virtual_keyboard_show(l.text,l.get_global_rect(),DisplayServer.KEYBOARD_TYPE_PASSWORD if l.secret else l.virtual_keyboard_type as DisplayServer.VirtualKeyboardType,l.max_length,l.text.length())
					return true
	if panel.visible and is_instance_valid(_kay) and "index" in e and e.index==_kay_parmak:
		if e is InputEventScreenDrag:
			var y:float = _kay_bas.y-e.position.y
			if _kay_tasi or absf(y)>12.0:
				_kay_tasi = true
				_kay.scroll_vertical += roundi(-e.relative.y/kok.scale.y)
			return true
		if e is InputEventScreenTouch and not e.pressed:
			var s:ScrollContainer = _kay
			_kay = null
			if not _kay_tasi:
				for b in s.find_children("*","Button",true,false):
					if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(_kay_bas):
						_bas_dugme(b)
						break
			_kay_tasi = false
			return true
	if panel.visible:
		return false
	if konuk():
		return ekran.dokunmatik.girdi(e)
	return false


func sonuc(result:String) -> void:
	if not evde() and not konuk():
		return
	if yalniz>=0 or lobi.oda=="":
		bitir("GÖREV TAMAM" if result=="clear" else "ODA KAPANDI")
	elif evde():
		_yolla(misafir,PackedByteArray([90,int(result=="clear")]))
		sonuc_oda(result=="clear")
	else:
		bitis_bekle = true

func sonuc_oda(ok:bool) -> void:
	bitir("clear" if ok else "end",false,true)

func ag_adi() -> String:
	if lobi.oda=="":
		return ""
	var a := IP.get_local_addresses()
	a.sort()
	return ",".join(a)

# Bağlantı koptu: iki tarafta da oyun durur, 30 saniye boyunca kendiliğinden yeniden bağlanılır.
# Çevrimiçinde Lobi830.kurtar, yerel ağda _lan_adim çalışır. Konuk son aldığı adımı söyler, eksikler tampondan gider.
func ag_koptu() -> void:
	if donuyor or yalniz>=0 or not (evde() or konuk()):
		return
	donuyor = true
	kapi.uygula(false)
	ana.process_mode = Node.PROCESS_MODE_DISABLED
	if OS.has_feature("editor"):
		print("KOPTU ",durum," ",giden+gelen)
	ekran.dokunmatik._hepsini_birak()
	beklet.clear()
	tuslar = 0
	kopma.basla()
	if lobi.oda!="":
		ag.close()
		ag = null
		lobi.kurtar(lobi.oturum)
	elif evde():
		misafir = 0
		ag.refuse_new_connections = false      # sunucu açık kalır, konuk geri gelir
	else:
		lan_sonraki = 0

func _lan_adim(an:int) -> void:
	if konuk():
		if ag.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			devam_et()
		elif an>lan_sonraki:
			lan_sonraki = an+2500
			ag.close()
			ag = ENetMultiplayerPeer.new()
			ag.create_client(ip,PORT,3)
		return
	_bekleyeni_ayikla(an)
	for i in mini(40,ag.get_available_packet_count()):
		var id:int = ag.get_packet_peer()
		var p := _dogrula(ag.get_packet())
		if p.size()==5 and p[0]==82:
			bekleyen.erase(id)
			misafir = id
			ag.refuse_new_connections = true
			devam_et()
			_eksik_yolla(p.decode_u32(1))
			return

func devam_et() -> void:
	donuyor = false
	kopma.bit()
	son = Time.get_ticks_msec()
	onceki_ag = ag_adi()
	son_girdi = -1
	beklenen_ping = 0
	yetis = true
	if konuk():
		var v := PackedByteArray()
		v.resize(5)
		v[0] = 82
		v.encode_u32(1,no)
		_yolla(1,v)
	else:
		onay = -1
	kalite.text = "Bağlandı"
	if OS.has_feature("editor"):
		print("DEVAM ",durum," ",giden+gelen)

# Eş 30 saniyede dönmedi: oda kapanır, kalan oyuncu aynı görevi tek başına bitirir.
func yalniz_sur() -> void:
	if not donuyor or not is_instance_valid(ana.dunya):
		return
	var ben := 1 if konuk() else 0
	_kapat()
	kalite.hide()
	durum = "ev"
	yalniz = ben
	sanal = Girdi.new()
	var o = ana.dunya.oyuncular[1-ben]
	o.canlar = 0
	o.hide()
	o.dm.gec("bitti")
	if not ana.dunya.oyuncular[ben].oyunda():
		ana.dunya.oyuncu_bitti(o)

func ag_olc(an:int) -> void:
	if an>ag_kontrol and lobi.oda!="":
		ag_kontrol = an+2500
		var yeni := ag_adi()
		if onceki_ag!=yeni and an-son>400:
			ag_koptu()
			return
		onceki_ag = yeni
	if an-son_ping>=750:
		if son_ping!=0:
			olcumler.append(int(beklenen_ping!=0))
			if olcumler.size()>20:
				olcumler.pop_front()
			kayip = roundi(100.0*olcumler.count(1)/olcumler.size())
		son_ping = an
		beklenen_ping = an
		var v := PackedByteArray()
		v.resize(5)
		v[0] = 80
		v.encode_u32(1,an)
		_yolla(misafir if evde() else 1,v,true)
		var yol := "IP" if lobi.oda=="" else ("CF" if lobi.aktarim else "P2P")
		kalite.text = "%s  %d ms  •  %%%d"%( [yol,ping,kayip] )
		kalite.modulate = Color("ff6565") if ping>180 or kayip>15 else (ALTIN if ping>95 or kayip>4 else TURKUAZ)
	if konuk() and is_instance_valid(ana.dunya) and ana.dunya.oyuncular.size()==2:
		var d = ana.dunya
		var dt := clampf((an-son_tahmin)/1000.0,0,0.05)
		son_tahmin = an
		var yon := float(int(bool(son_girdi&Girdi.SAG))-int(bool(son_girdi&Girdi.SOL)))
		var hedef := Vector2.ZERO
		if son_girdi>=0 and not d.duraklatildi and d.oyuncular[1].canli():
			hedef.x = yon*clampf((ping+16.7*kuyruk.size())*0.08,0,8)
		gecis = gecis.move_toward(Vector2.ZERO,dt*80)
		gecis2 = gecis2.lerp(hedef,minf(1,dt*22))
		for i in 2:
			if is_instance_valid(d.oyuncular[i].gorunum):
				d.oyuncular[i].gorunum.position = (gecis if i==0 else gecis2).round()
