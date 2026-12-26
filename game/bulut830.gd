extends Node
# Firebase Auth ve RTDB REST. Yerel emülatör yalnız editörün test sahnesinde açılır.
var test := false
var uid := ""
var ad := ""
var avatar := 0
var kodum := ""
var oyunda := false
var son_esler := {}
var yenileme := ""
var token := ""
var bitis := 0
var anahtar := ""
var taban := ""
var hata := ""
var dosya := "user://ag830.json"
var auth := "https://identitytoolkit.googleapis.com/v1/accounts:signUp"
var yenile := "https://securetoken.googleapis.com/v1/token"

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if OS.has_feature("editor") and a.has("--firebase-test") and a.has("--lan-dene"):
		test = true
		anahtar = "demo"
		taban = "http://127.0.0.1:19000"
		auth = "http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1/accounts:signUp"
		yenile = "http://127.0.0.1:19099/securetoken.googleapis.com/v1/token"
		dosya = ""
	elif FileAccess.file_exists("res://firebase830.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://firebase830.json"))
		if j is Dictionary:
			anahtar = j.get("apiKey","")
			taban = j.get("databaseURL","").trim_suffix("/")
			if not taban.begins_with("https://") or not (taban.ends_with(".firebasedatabase.app") or taban.ends_with(".firebaseio.com")):
				taban = ""

func _http(url:String, metot:int, govde:String, form:=false) -> Dictionary:
	var r := HTTPRequest.new()
	r.timeout = 10
	r.max_redirects = 0
	r.body_size_limit = 512000
	add_child(r)
	var bas := PackedStringArray(["Content-Type: application/x-www-form-urlencoded" if form else "Content-Type: application/json"])
	if r.request(url,bas,metot,govde)!=OK:
		r.queue_free()
		return {"ok":false,"data":null,"code":0}
	var cevap:Array = await r.request_completed
	r.queue_free()
	var j := JSON.new()
	var veri = null
	if cevap[0]==HTTPRequest.RESULT_SUCCESS and j.parse(cevap[3].get_string_from_utf8())==OK:
		veri = j.data
	return {"ok":cevap[0]==HTTPRequest.RESULT_SUCCESS and cevap[1]==200,"data":veri,"code":cevap[1]}

func oturum() -> bool:
	if taban=="" or anahtar=="":
		hata = "Firebase yapılandırması bulunamadı. Yerel ağ kullanılabilir."
		return false
	if token!="" and Time.get_ticks_msec()<bitis:
		return true
	var eski := ""
	if dosya!="" and FileAccess.file_exists(dosya):
		var j = JSON.parse_string(FileAccess.get_file_as_string(dosya))
		if j is Dictionary:
			eski = j.get("refresh","")
			ad = j.get("ad","")
			avatar = clampi(int(j.get("avatar",0)),0,5)
			kodum = j.get("kodum","")
			son_esler = j.get("son",{})
	var yanit:Dictionary
	if eski=="":
		yanit = await _http(auth+"?key="+anahtar,HTTPClient.METHOD_POST,'{"returnSecureToken":true}')
	else:
		yanit = await _http(yenile+"?key="+anahtar,HTTPClient.METHOD_POST,"grant_type=refresh_token&refresh_token="+eski.uri_encode(),true)
	if not yanit.ok or not yanit.data is Dictionary:
		hata = "Firebase oturumu açılamadı. Ağını kontrol et. (%d)"%yanit.code
		return false
	var d:Dictionary = yanit.data
	token = d.get("idToken",d.get("id_token",""))
	uid = d.get("localId",d.get("user_id",""))
	var refresh:String = d.get("refreshToken",d.get("refresh_token",""))
	if uid=="" or token=="" or refresh=="":
		hata = "Geçersiz oturum."
		return false
	if ad=="":
		ad = "Tim "+uid.left(5)
	yenileme = refresh
	if dosya!="":
		var f := FileAccess.open(dosya,FileAccess.WRITE)
		if not f:
			hata = "Oturum kaydedilemedi."
			return false
		f.store_string(JSON.stringify(kayit()))
		f.close()
	bitis = Time.get_ticks_msec()+3300000
	return true

# Taşıma koduyla gelen kimlik (Yedek.kod_kullan). Oturum açılamazsa eski kimlik yerinde kalır.
func kimlik_al(d:Dictionary) -> bool:
	var eski := FileAccess.get_file_as_string(dosya) if FileAccess.file_exists(dosya) else ""
	var yeni := {"refresh":str(d.refresh),"ad":str(d.get("ad","")).left(16),"avatar":d.get("avatar",0),"kodum":str(d.get("kodum","")),
		"son":d.son if d.get("son") is Dictionary else {}}
	if not _oturum_yaz(JSON.stringify(yeni)):
		return false
	token = ""
	if await oturum():
		return true
	if eski=="":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dosya))
	else:
		_oturum_yaz(eski)
	return false

func _oturum_yaz(metin:String) -> bool:
	var k := FileAccess.open(dosya,FileAccess.WRITE)
	return k!=null and k.store_string(metin)

func kayit() -> Dictionary:
	return {"refresh":yenileme,"ad":ad,"avatar":avatar,"kodum":kodum,"son":son_esler}

func sakla() -> void:
	if dosya!="" and yenileme!="":
		var f := FileAccess.open(dosya,FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(kayit()))

# Hesap başına tek arkadaş kodu: kod ile profil birlikte yazılır. Kurallar henüz dağıtılmadıysa eski yol çalışır.
func kisa_kod() -> void:
	if kodum!="":
		return
	var p = await oku("players/"+uid)
	if p is Dictionary and p.has("code"):
		kodum = p.code
	else:
		for i in 4:
			var k := Crypto.new().generate_random_bytes(4).hex_encode().to_upper()
			if await toplu({"codes/"+k:uid,"players/"+uid:profil(k)}) or await yaz("codes/"+k,uid):
				kodum = k
				break
	sakla()

func profil(kod:String) -> Dictionary:
	var p := {"name":ad,"avatar":avatar,"game":oyunda,"at":{".sv":"timestamp"}}
	if kod!="":
		p.code = kod
	return p

func istek(yol:String,metot:=HTTPClient.METHOD_GET,veri=null) -> Dictionary:
	if not await oturum():
		return {"ok":false,"data":null,"code":0}
	var url := taban+"/"+yol+".json?"+("ns=demo-ates830-default-rtdb&" if test else "")+"auth="+token.uri_encode()
	if metot==HTTPClient.METHOD_GET and yol in ["public","lobi"]:
		url += "&orderBy=%22at%22&limitToLast=30"
	var r := await _http(url,metot,JSON.stringify(veri) if veri!=null else "")
	if not r.ok:
		hata = "İşlem başarısız. Bağlantıyı ve kodu kontrol et. (%d)"%r.code
	return r

func yaz(yol:String,v) -> bool:
	var r := await istek(yol,HTTPClient.METHOD_PUT,v)
	return r.ok

# Birden çok yolu tek işlemde yazar (null siler).
func toplu(v:Dictionary) -> bool:
	return (await istek("",HTTPClient.METHOD_PATCH,v)).ok

func sil(yol:String) -> bool:
	var r := await istek(yol,HTTPClient.METHOD_DELETE)
	return r.ok

func oku(yol:String):
	var r := await istek(yol)
	return r.data if r.ok else null

var siliniyor := false

func hesap_sil() -> bool:
	if siliniyor or uid=="" or not await oturum():
		return false
	siliniyor=true
	var ok := await _hesabi_kaldir()
	siliniyor=false
	return ok

func _hesabi_kaldir() -> bool:
	var kim := uid
	await sil("lobi/"+kim)
	# Dünya sıralamasındaki koşular ve bulut yedeği de silinir; uç hiç kurulmadıysa (404, 503) silinecek kayıt yoktur.
	for uc in ["/kosu/sil","/yedek/sil"]:
		if (not test or OS.get_cmdline_user_args().has("--sunucu-adres")) and not int((await Sunucu.istek(uc)).kod) in [200,404,503]:
			return false
	var silinecek := {"players/"+kim:null}
	var esler := {}
	var kok := ".json?"+("ns=demo-ates830-default-rtdb&" if test else "")+"auth="+token.uri_encode()
	for dal in ["links","requests","invites","blocks"]:
		var sonuc := await istek(dal+"/"+kim)
		if not sonuc.ok:
			return false
		if sonuc.data is Dictionary:
			for es in sonuc.data:
				silinecek[dal+"/"+kim+"/"+es]=null
				esler[es]=true
	for es in esler:
		for dal in ["links","requests","invites"]:
			silinecek[dal+"/"+es+"/"+kim]=null
	for alan in ["host","guest",".value"]:
		var yol := "codes" if alan==".value" else "rooms"
		var sorgu := "&orderBy="+JSON.stringify("$value" if alan==".value" else alan).uri_encode()+"&equalTo="+JSON.stringify(kim).uri_encode()
		var cevap := await _http(taban+"/"+yol+kok+sorgu,HTTPClient.METHOD_GET,"")
		if not cevap.ok:
			return false
		if cevap.data is Dictionary:
			for kod in cevap.data:
				silinecek[yol+"/"+kod]=null
				if yol=="rooms":
					silinecek["public/"+kod]=null
	if await oku("owner/"+kim) is String:
		silinecek["owner/"+kim]=null
	if not await toplu(silinecek):
		return false
	kodum=""
	son_esler.clear()
	sakla()
	var hesap := await _http(auth.replace(":signUp",":delete")+"?key="+anahtar,HTTPClient.METHOD_POST,JSON.stringify({"idToken":token}))
	# Sunucu, girişi eski olan kimliği silmeyi 400 ile reddedebilir; anonim oyuncu yeniden giriş yapamaz.
	# Kayıtların hepsi yukarıda silindi: boş kimlik unutulur, oyuncu silme ekranında takılıp kalmaz.
	if not hesap.ok and hesap.code!=400:
		return false
	if dosya!="" and FileAccess.file_exists(dosya):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dosya))
	uid=""
	ad=""
	avatar=0
	token=""
	yenileme=""
	bitis=0
	return dosya=="" or not FileAccess.file_exists(dosya)

func nabiz() -> bool:
	if siliniyor:
		return false
	if not await oturum():
		return false
	await kisa_kod()
	if siliniyor or uid=="":
		return false
	return await yaz("players/"+uid,profil(kodum))

func arkadas(kim:String,kabul:=false) -> bool:
	if RegEx.create_from_string("^[A-Fa-f0-9]{8}$").search(kim):
		var id = await oku("codes/"+kim.to_upper())
		kim = id if id is String else ""
	var re := RegEx.create_from_string("^[A-Za-z0-9_-]{12,64}$")
	if not re.search(kim) or kim==uid:
		hata = "Geçerli bir arkadaş kimliği gir."
		return false
	if kabul and await oku("links/"+kim+"/"+uid)!=true:
		hata = "İstek artık geçerli değil."
		return false
	if not await yaz("links/"+uid+"/"+kim,true):
		return false
	if kabul:
		return await sil("requests/"+uid+"/"+kim)
	return await yaz("requests/"+kim+"/"+uid,{".sv":"timestamp"})

func cikar(kim:String) -> void:
	await sil("links/"+uid+"/"+kim)
	await sil("links/"+kim+"/"+uid)
	await sil("requests/"+uid+"/"+kim)
	await sil("invites/"+uid+"/"+kim)

# Hesap başına tek oda: açık kalmış eski oda yenisiyle aynı işlemde silinir.
func oda() -> String:
	var eski = await oku("owner/"+uid)
	var bos := {}
	if eski is String and await oku("rooms/"+eski+"/host")==uid:
		bos = {"rooms/"+eski:null,"public/"+eski:null}
	for i in 3:
		var kod := str(100000+Crypto.new().generate_random_bytes(4).decode_u32(0)%900000)
		var v := {"host":uid,"at":{".sv":"timestamp"}}
		if await toplu(bos.merged({"owner/"+uid:kod,"rooms/"+kod:v},true)) or await yaz("rooms/"+kod,v):
			return kod
	return ""
