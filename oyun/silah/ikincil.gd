## İkincil silahlar aktif silahın seviyesini alır. Kapsül tablolarına
## ve kayıt dosyasındaki silah kimliklerine ekleme yapmazlar.
extends RefCounted

const ARA := 180
static var hazir := {}

static func veri(plazma: bool, seviye: int) -> SilahVerisi:
	var s := clampi(seviye,1,3)
	var kod := s + (10 if plazma else 0)
	if hazir.has(kod):
		return hazir[kod]
	var v := SilahVerisi.new()
	v.seviye = s
	v.tur = "duz"
	v.kimlik = "plazma" if plazma else "keskin"
	v.delici = not plazma
	v.renk = Color("7dffdd") if plazma else Color("ffda7e")
	v.parlak = "oyuncu_gudumlu" if plazma else "oyuncu_lazer"
	v.hiz = 195.0 if plazma else 472.0
	v.olcek = 1.3 + s * 0.16 if plazma else 1.0
	v.alan = 20.0 + 6.0 * s if plazma else 0.0
	v.hasar = 2 + int(s == 3) if plazma else 2 + s
	v.ses = "fire_7" if plazma else "fire_0"
	hazir[kod] = v
	return v

static func at(o, plazma: bool) -> bool:
	if not o.canli() or o.dm.ad != "oyun" or o.dalgin() or o.dunya.tamam or o.dunya.duraklatildi:
		return false
	var bas: Vector2 = o.global_position - Vector2(0,8 if o.yatiyor() else 18)
	var kalan: int = ARA - (o.dunya.frame - o.ikincil_son)
	if kalan > 0:
		o.dunya.yazi("%d s" % ceili(kalan / 60.0),bas + Vector2.UP * 22.0,Color("ffbd6e"))
		return false
	o.ikincil_son = o.dunya.frame
	var v := veri(plazma,o.silah_seviye)
	# Yukarı/aşağı ateş türünü seçer. Nişan kolu serbestse yatay atış.
	var yon := Vector2.LEFT if o.sola else Vector2.RIGHT
	if o.girdi.hedef.length_squared() > 0.01:
		yon = o.girdi.hedef.normalized()
	var m := Mermi.new()
	m.position = bas + yon * 5.0
	m.kur(o.dunya,o,v,yon,false)
	o.dunya.aktorler.add_child(m)
	o.dunya.atis += 1
	o.dunya.oyuncu_say(o.no,"atis")
	o.tabanca.geri_tepme = 0.14
	o.tabanca.tepme_px = 2 if plazma else 3
	o.tabanca.tepme_kare = 3
	o.gorunum.silah_parla(v.renk)
	var namlu := bas + yon * 14.0
	NamluAlevi.ver(o.dunya,namlu,yon.angle(),Silahlar.al(Silahlar.SIMSEK if plazma else Silahlar.NORMAL))
	GeriBildirim.ates_titresim(o,"simsek" if plazma else "yayilim")
	Ses.play(v.ses,0.74 if plazma else 0.81)
	o.queue_redraw()
	return true
