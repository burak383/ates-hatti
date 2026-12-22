## Patron Maratonu mevcut 21 patron arenasında ortak süreyle oynanır.
## Son Mevzi kendi dar alanında, oyunun fizik saatine bağlı sekiz dalgadan oluşur.
extends Node2D

const Harita := preload("res://oyun/dunya/yan_hat.gd")
const DALGA := [
	"AAAN", "ADANA", "NABAA", "DANADA",
	"NBAADNA", "DADABNAA", "NADABADNA", "DBANADBADN"
]
const TUR := {"A":"soldier","N":"sniper","B":"grenade_thrower","D":"drone"}
const TINT := {"A":Color("f6c467"),"N":Color("ff7969"),"B":Color("c0f468"),"D":Color("75dfff")}
const ARA := 150
const SAVAS := 18*60
const HABER := 45
var d
var dalga := 0
var sure := 0
var mola := 90
var sira := 0
var atim := 0
var isaret := 0
var dogus := Vector2.ZERO
var ekip: Array = []
var kutu


static func gorev(id:String) -> Dictionary:
	if id=="tur":
		return {"id":"tur","ad":"BOSS RUSH" if Dil.ingilizce() else "PATRON MARATONU",
			"bolum":1,"bas":"patron","hedef":"patron","silah":"Y","seviye":3,"adet":21,
			"sure":[480,840,2100]}
	return {"id":"savun","ad":"LAST STAND" if Dil.ingilizce() else "SON MEVZİ",
		"bolum":1,"bas":0,"hedef":"savun","silah":"Y","seviye":2,"sure":[102,132,200]}


static func bilgi(id:String) -> String:
	var g := gorev(id)
	if id=="tur" and Ayar.acik_bolum<21:
		return "21 bosses in a row.\nReach stage 21 first." if Dil.ingilizce() else "21 patron arka arkaya.\nÖnce 21. bölüme ulaş."
	var yazi:String = g.ad
	if Ayar.madalyalar.has(id):
		yazi += "   "+Meydan.sure_yazi(Ayar.madalyalar[id].sure)
	if id=="tur":
		return yazi+"\n"+("21 bosses. New weapons, one clock." if Dil.ingilizce() else "21 patron, değişen silahlar, tek sayaç.")
	return yazi+"\n"+("Survive 8 waves. Clear early to heal." if Dil.ingilizce() else "8 dalgaya dayan. Erken temizle, can yenile.")


static func arena() -> Node2D:
	var b := Harita.zemin("neon","bolum4",gorev("savun").ad,27,[[4,9,5],[11,7,5],[18,9,5]],[],-1)
	# Burada bitiş çizgisi yok. Sağ kenara çıkmak kazanma koşulu olmasın.
	b.end_x = 0
	return b


func kur(dunya) -> void:
	d = dunya
	d.end_x = 0
	z_index = 1


func durum() -> String:
	var sayac := ceili((mola if mola>0 else maxi(0,SAVAS-sure))/60.)
	var etiket := "WAVE" if Dil.ingilizce() else "DALGA"
	if mola>0:
		etiket = "READY" if Dil.ingilizce() else "HAZIR"
	return "%s %d/8   %d" % [etiket,dalga+1,sayac]


# İlk işaret sırasında ve doğmadan hemen önce mesafe iki kez kontrol edilir.
# Tehdit işaretine girilirse bir sonraki adayda yeniden tam uyarı verilir.
func bos(p:Vector2) -> bool:
	for o in d.oyuncular:
		if o.canli() and p.distance_squared_to(o.global_position)<96*96:
			return false
	for e in ekip:
		if is_instance_valid(e) and not e.olu and e.global_position.distance_squared_to(p)<60*60:
			return false
	if is_instance_valid(kutu) and not kutu.olu and absf(p.x-kutu.global_position.x)<70:
		return false
	return true


func _hedef() -> void:
	var ucus:bool = DALGA[dalga][sira]=="D"
	var sol := (dalga+sira)%2==1
	for x in [400,26,327,99,213]:
		var p := Vector2(426-x if sol else x,64 if ucus else 183)
		if bos(p):
			dogus = p
			isaret = HABER
			queue_redraw()
			return
	atim = 12


func _dogur() -> void:
	if not bos(dogus):
		atim = 8
		return
	var kod:String = DALGA[dalga][sira]
	var n := 0
	match kod:
		"A":
			n = 130 if dogus.x>213 else 131
		"N","D":
			n = 1 if dalga>3 else 0
		"B":
			n = 4
	var e = d.dogur(TUR[kod],dogus,n)
	if e!=null:
		ekip.append(e)
		sira += 1
	atim = 51-dalga*5


func _ara(temiz:bool) -> void:
	for e in ekip:
		if is_instance_valid(e):
			e.queue_free()
	ekip.clear()
	if temiz:
		for o in d.oyuncular:
			if o.canli() and o.can.kalan<o.can.en_cok:
				o.can.kalan += 1
				d.yazi("+1",o.global_position-Vector2(0,45),Color("aceb87"))
	dalga += 1
	if dalga%2==0 and not is_instance_valid(kutu):
		kutu = d.dogur("flying_capsule",Vector2(213,70),[1,2,8][dalga/2-1])
	mola = ARA
	sure = 0
	isaret = 0
	sira = 0
	atim = 0
	queue_redraw()


func adim() -> bool:
	if mola>0:
		mola -= 1
		return false
	sure += 1
	for i in range(ekip.size()-1,-1,-1):
		var e = ekip[i]
		if not is_instance_valid(e) or e.olu or e.is_queued_for_deletion():
			ekip.remove_at(i)
	var temiz:bool = sira==DALGA[dalga].length() and ekip.is_empty()
	if sure>=SAVAS or temiz:
		if dalga==DALGA.size()-1:
			for o in d.oyuncular:
				if o.canli():
					d.meydan_bitir(true)
					return true
			return false
		_ara(temiz)
	elif isaret>0:
		isaret -= 1
		if isaret==0:
			_dogur()
		if isaret%2==0:
			queue_redraw()
	elif atim>0:
		atim -= 1
	elif sira<DALGA[dalga].length() and ekip.size()<4:
		_hedef()
	return false


func _draw() -> void:
	if isaret<=0 or sira>=DALGA[dalga].length():
		return
	var c:Color = TINT[DALGA[dalga][sira]]
	var r := 13. if Erisim.sakin() else 10.+isaret*0.32
	draw_circle(dogus,10,Color("24243e"))
	draw_arc(dogus,r,-PI/2,TAU*(HABER-isaret+1)/float(HABER)-PI/2,24,c,2)
	CizHD.blok(self,Rect2(dogus-Vector2(1,6),Vector2(3,7)),c)
	CizHD.blok(self,Rect2(dogus+Vector2(-1,3),Vector2(3,3)),c)
