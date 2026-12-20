## SELECT + ATIL ile mevcut salvoya eşlik eder. Zaman ve kaynaklar oyuncuda
## saklanır. Kamera, FPS ve yerel saat sonuçları etkilemez.
extends RefCounted

# Menü özeti TR / EN, kısa savaş repliği TR / EN.
const TAKIM := {
	"komando": ["Lazer • 3 izli fişek","Laser • 3 tracers","Beni takip et!","Follow me!"],
	"hayalet": ["Güdümlü • Atılma yenile","Homing • Dash reset","İzimi kaybettirdim.","They lost me."],
	"muhendis": ["Roket • Ekip soğutma","Rockets • Team cooling","Devreler temiz.","All clear."],
	"mavi": ["Lazer • 1 sn kalkan","Laser • 1s shield","Kalkan bende!","Covering you!"],
	"kamuflaj": ["Güdümlü • 1 sn koruma","Homing • 1s cover","Beni görmedin.","Never saw me."],
	"mor": ["Şimşek • Ekip kalkanı","Arc • Team shield","Arkamda kal.","Stay behind me."],
	"oncu07": ["Roket • Çift atılma","Rockets • Double dash","Yol açıyorum.","Clearing a path."],
	"kizil": ["Alev • 2 sn aşırı güç","Flame • 2s power","Sıra bende!","My turn!"]
}

static func tanim(id: String) -> String:
	var d: Array = TAKIM.get(id,TAKIM["mavi"])
	return str(d[1 if Dil.ingilizce() else 0])

static func uygula(o, id: String) -> void:
	match id:
		"komando":
			o.izli_fisek = maxi(o.izli_fisek,3)
		"hayalet":
			o.atil_bekleme = 0.0
			o.havada_atildi = false
		"muhendis":
			for dost in o.dunya.oyuncular:
				if dost.canli():
					dost.tabanca.isi = maxf(0.0,dost.tabanca.isi - 50.0)
					dost.tabanca.kilit = 0.0
		"kamuflaj":
			o.koruma = maxf(o.koruma,1.0)
		"mor":
			for dost in o.dunya.oyuncular:
				if dost.canli():
					dost.kalkan = maxf(dost.kalkan,0.85)
		"oncu07":
			o.ikinci_atil = true
			o.havada_atildi = false
			o.atil_bekleme = 0.0
		"kizil":
			o.tabanca.asiri_guc(2.0)
		_:
			o.kalkan = maxf(o.kalkan,1.0)
	var d: Array = TAKIM.get(id,TAKIM["mavi"])
	var metin := str(d[3 if Dil.ingilizce() else 2])
	o.dunya.yazi(metin,o.global_position - Vector2(0,40),Gorunum.isik_rengi(o.no))
	o.queue_redraw()
