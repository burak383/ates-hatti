## Hikâye kontrollerini devralır. Dokunmatikte satıra dokunmak seçer, ONAYLA düğmesi bitirir.
## Seçim sırasında giriş olaylarını ana ekrana geçirme.
extends HikayeEkrani

var secim := 0
var kopru := false
var satirlar: Array[Yazi] = []
var aciklama: Yazi
var sayac: Yazi
var vurgu: ColorRect

const ADLAR := [
	["KAPIYI MÜHÜRLE","SEAL THE GATE"],
	["TELSİZİ AÇIK BIRAK","LEAVE THE RADIO ON"],
	["ÜÇ HATTI BAĞLA","LINK THE THREE WORLDS"]
]
const NOTLAR := [
	["Son kişi geçince kapı sonsuza dek kapanacak.","The door closes forever after the last crossing."],
	["Kapı kapanacak. Bir kişi nöbette kalacak.","The gate closes. One of you stays on watch."],
	["Üç Dünya arasında bir kurtarma hattı kur.","Open a rescue channel between all three Earths."]
]

static func kilit_acik(d) -> bool:
	if Ayar.parcalar.size() >= Dunya.PARCA_BOLUM.size():
		return true
	var g = d.get("paylasim") if is_instance_valid(d) else null
	if g == null:
		return false
	return int(g.takas) > 0

static func son(i: int) -> Array:
	var s: Array = Hikaye.SAHNE["son2"].duplicate(true)
	if i == 0:
		return s
	var yazilar: Array
	if i == 1:
		yazilar = [
			["MAVİ",Dil.iki("Kapı kapandı. Telsiz hâlâ sıcak.", "Gate sealed. The radio is still warm.")],
			["KIZIL",Dil.iki("Sen git. Bu gece nöbet bende.", "Go on. I'll take the first watch.")],
			["",Dil.iki("Sabaha karşı iki kısa vuruş duyuldu.", "Just before dawn, two taps broke the silence.")],
			["MAVİ",Dil.iki("Kahveni nasıl alırsın?", "How do you take your coffee?")],
			["",Dil.iki("Mavi kapının önünden hiç ayrılmamıştı.", "Blue had never left the doorstep.")]
		]
	else:
		yazilar = [
			["ALBAY AKSOY",Dil.iki("Aynı çağrı, üç ayrı yıldan geliyor.", "Same distress call, three different years.")],
			["MAVİ",Dil.iki("Üçünü de bağla. Birbirlerini duysunlar.", "Patch them through. Let them hear each other.")],
			["KIZIL",Dil.iki("Ateş Hattı dinlemede. Kaç kişisiniz?", "Fireline here. How many of you are there?")],
			["",Dil.iki("Önce bir çocuk konuştu. Sonra yaşlı bir adam. İkisinin de adı aynıydı.", "A child spoke first. Then an old man. Both gave the same name.")],
			["",Dil.iki("O sabah karakol, üç dünyanın ilk ortak kurtarma istasyonu oldu.", "That morning the outpost became the first rescue station shared by three worlds.")]
		]
	s[1]["satirlar"] = yazilar
	s[1]["resim"] = "giris_gece" if i == 1 else "son2_safak"
	return s

func _satir(y: float, met: String, renk: Color) -> Yazi:
	var etiket := _yazi(Vector2(W / 2.0,y))
	etiket.hiza = Yazi.Hiza.ORTA
	etiket.text = met
	etiket.color = renk
	return etiket

func _ready() -> void:
	var fon := ColorRect.new()
	fon.color = Color("090e20")
	fon.size = Vector2(426,240)
	add_child(fon)
	var res := _kare_sprite()
	res.texture = preload("res://game/sahne/portre13.gd").panel_doku("res://assets/hikaye/k_son2_safak.png")
	res.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if res.texture is ImageTexture else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	res.region_rect = Rect2(0,35,406,50)
	res.modulate = Color(0.54,0.48,0.64)
	_satir(26,Dil.iki("SON FREKANS", "LAST FREQUENCY"),Color("ffda76")).boyut = Yazi.BUYUK
	vurgu = ColorRect.new()
	vurgu.size = Vector2(314,25)
	vurgu.color = Color("204261")
	add_child(vurgu)
	for i in 3:
		var yaz := str(Dil.iki(ADLAR[i][0], ADLAR[i][1]))
		if i == 2 and not kopru:
			yaz = Dil.iki("KİLİTLİ  /  ÜÇÜNCÜ HAT", "LOCKED  /  THIRD CHANNEL")
		elif (Ayar.finaller & (1 << i)) != 0:
			yaz += Dil.iki("  + İZLENDİ", "  + SEEN")
		satirlar.append(_satir(74 + i * 30,yaz,Color.WHITE))
	aciklama = _satir(165,"",Color("94dfee"))
	if not kopru:
		_satir(183,Dil.iki("Paylaşım yap veya 5 zihin parçası topla.", "Share a life or weapon, or find 5 mind fragments."),Color("af97c5"))
	sayac = _satir(212,Dil.iki("YÖN: SEÇ   START: ONAYLA", "MOVE: SELECT   START: CONFIRM"),Color("ffc067"))
	_yenile()
	var satir_alan := range(3 if kopru else 2).map(func(i: int) -> Array: return [Rect2(56, 66 + i * 30, 314, 25), "", i, false])
	if get_parent() is DokunKatman and get_parent().kur(self, satir_alan + [[Rect2(148, 203, 130, 28), "ONAYLA", -1, true]]):
		sayac.hide()
		get_parent().basildi.connect(_dokun)


func _dokun(i: int) -> void:
	if _bitti or _t < 15:
		return
	if i < 0:
		_bitir()
	else:
		secim = i
		_yenile()

func _yenile() -> void:
	vurgu.position = Vector2(56,66 + secim * 30)
	for i in 3:
		satirlar[i].color = Color("ffe58b") if secim == i else (Color("706a86") if i == 2 and not kopru else Color("c6d4ef"))
	aciklama.text = Dil.iki(NOTLAR[secim][0], NOTLAR[secim][1])

func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var yeni_tus := inp & ~_onceki
	_onceki = inp
	if _t < 15:
		return
	if yeni_tus & Girdi.START:
		Ses.play("start")
		_bitir()
		return
	if yeni_tus & (Girdi.YUKARI | Girdi.ASAGI | Girdi.SOL | Girdi.SAG | Girdi.ATES | Girdi.ZIPLA):
		var adim := -1 if yeni_tus & (Girdi.YUKARI | Girdi.SOL) else 1
		secim = wrapi(secim + adim,0,3 if kopru else 2)
		Ses.play("menu")
		_yenile()
